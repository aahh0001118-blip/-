import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import pg from 'pg';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';

const app = express();
app.disable('x-powered-by');
app.use(cors());
app.use(express.json({ limit: '1mb' }));
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });
const JWT_SECRET = process.env.JWT_SECRET;
if (!JWT_SECRET) console.warn('WARNING: JWT_SECRET is not configured; auth endpoints will not be safe for production.');

app.get('/health', (_req, res) => {
  res.json({
    ok: true,
    service: 'QITAA',
    status: 'running',
    time: new Date().toISOString(),
  });
});

app.get('/health/ready', async (_req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ ok: true, database: 'connected' });
  } catch (error) {
    console.error('Database readiness check failed:', error.message);
    res.status(503).json({ ok: false, database: 'disconnected' });
  }
});

function requireAuth(req, res, next) {
  const token = (req.headers.authorization || '').replace(/^Bearer\s+/i, '');
  if (!token || !JWT_SECRET) return res.status(401).json({ error: 'AUTH_REQUIRED' });
  try {
    req.user = jwt.verify(token, JWT_SECRET);
    next();
  } catch {
    return res.status(401).json({ error: 'INVALID_TOKEN' });
  }
}

app.post('/api/v1/salvage-yards/register', async (req, res) => {
  let client;
  let transactionStarted = false;
  try {
    const {
      full_name,
      phone_e164,
      password,
      store_name,
      city,
      district,
      address_text,
      contact_phone,
      commercial_registration,
    } = req.body || {};
    const required = [full_name, phone_e164, password, store_name, city, contact_phone];
    if (required.some((value) => !String(value || '').trim()) || String(password).length < 10) {
      return res.status(400).json({
        error: 'INVALID_SALVAGE_REGISTRATION',
        message: 'أكمل البيانات المطلوبة وكلمة مرور لا تقل عن 10 خانات',
      });
    }

    const normalizedPhone = String(phone_e164).replace(/[\s-]/g, '');
    if (!/^\+?[0-9]{9,15}$/.test(normalizedPhone)) {
      return res.status(400).json({ error: 'INVALID_PHONE' });
    }
    if (!JWT_SECRET) return res.status(503).json({ error: 'AUTH_NOT_CONFIGURED' });

    client = await pool.connect();
    await client.query('BEGIN');
    transactionStarted = true;
    const hash = await bcrypt.hash(String(password), 12);
    const userResult = await client.query(
      `INSERT INTO app_users(full_name, phone_e164, password_hash, role)
       VALUES($1,$2,$3,'seller') RETURNING id, full_name, role`,
      [String(full_name).trim(), normalizedPhone, hash]
    );
    const user = userResult.rows[0];

    const yardResult = await client.query(
      `INSERT INTO sellers(owner_user_id, store_name, seller_type, country_code, city,
         district, address_text, commercial_registration, status, contact_phone)
       VALUES($1,$2,'salvage_yard','SA',$3,$4,$5,$6,'pending',$7)
       RETURNING id, store_name, city, status`,
      [
        user.id,
        String(store_name).trim(),
        String(city).trim(),
        String(district || '').trim() || null,
        String(address_text || '').trim() || null,
        String(commercial_registration || '').trim() || null,
        String(contact_phone).trim(),
      ]
    );

    await client.query('COMMIT');
    transactionStarted = false;
    const token = jwt.sign({ sub: user.id, role: user.role }, JWT_SECRET, { expiresIn: '7d' });
    return res.status(201).json({
      message: 'تم استلام طلب التسجيل، وسيظهر التشليح بعد التحقق من بياناته',
      token,
      user,
      salvage_yard: yardResult.rows[0],
    });
  } catch (error) {
    if (client && transactionStarted) {
      try {
        await client.query('ROLLBACK');
      } catch (rollbackError) {
        console.error('Salvage registration rollback failed:', rollbackError);
      }
    }
    if (error.code === '23505') {
      return res.status(409).json({
        error: 'PHONE_ALREADY_REGISTERED',
        message: 'رقم الجوال مسجل مسبقًا',
      });
    }
    console.error(error);
    return res.status(500).json({ error: 'SALVAGE_REGISTRATION_FAILED' });
  } finally {
    client?.release();
  }
});


// Basic phone/password auth scaffold. Production launch must add OTP phone verification,
// rate limiting, account recovery, abuse controls and privacy/consent flows.
app.post('/api/v1/auth/register', async (req, res) => {
  try {
    const { full_name, phone_e164, password } = req.body || {};
    if (!full_name || !phone_e164 || !password || String(password).length < 10)
      return res.status(400).json({ error: 'INVALID_REGISTRATION' });
    const hash = await bcrypt.hash(String(password), 12);
    const result = await pool.query(
      `INSERT INTO app_users(full_name, phone_e164, password_hash)
       VALUES($1,$2,$3) RETURNING id, full_name, role`,
      [full_name, phone_e164, hash]
    );
    res.status(201).json({ user: result.rows[0] });
  } catch (e) {
    if (e.code === '23505') return res.status(409).json({ error: 'PHONE_ALREADY_REGISTERED' });
    console.error(e); res.status(500).json({ error: 'REGISTER_FAILED' });
  }
});

app.post('/api/v1/auth/login', async (req, res) => {
  try {
    const { phone_e164, password } = req.body || {};
    const result = await pool.query(
      `SELECT id, full_name, role, password_hash FROM app_users
       WHERE phone_e164=$1 AND is_active=TRUE`,
      [phone_e164]
    );
    const user = result.rows[0];
    if (!user || !(await bcrypt.compare(String(password || ''), user.password_hash)))
      return res.status(401).json({ error: 'INVALID_CREDENTIALS' });
    if (!JWT_SECRET) return res.status(503).json({ error: 'AUTH_NOT_CONFIGURED' });
    const token = jwt.sign({ sub: user.id, role: user.role }, JWT_SECRET, { expiresIn: '7d' });
    res.json({ token, user: { id: user.id, full_name: user.full_name, role: user.role } });
  } catch (e) { console.error(e); res.status(500).json({ error: 'LOGIN_FAILED' }); }
});

// Start a conversation with another registered user.
app.post('/api/v1/conversations', requireAuth, async (req, res) => {
  let client;
  let transactionStarted = false;
  try {
    client = await pool.connect();
    const { recipient_user_id, subject, related_offer_id, first_message } = req.body || {};
    if (!recipient_user_id || !first_message || String(first_message).trim().length > 4000)
      return res.status(400).json({ error: 'INVALID_CONVERSATION' });
    if (recipient_user_id === req.user.sub)
      return res.status(400).json({ error: 'CANNOT_MESSAGE_SELF' });
    await client.query('BEGIN');
    transactionStarted = true;
    const recipient = await client.query('SELECT id FROM app_users WHERE id=$1 AND is_active=TRUE', [recipient_user_id]);
    if (!recipient.rowCount) {
      await client.query('ROLLBACK');
      transactionStarted = false;
      return res.status(404).json({ error: 'RECIPIENT_NOT_FOUND' });
    }
    const conv = await client.query(
      `INSERT INTO conversations(subject, related_offer_id) VALUES($1,$2) RETURNING id`,
      [subject || null, related_offer_id || null]
    );
    const conversationId = conv.rows[0].id;
    await client.query(
      `INSERT INTO conversation_participants(conversation_id,user_id) VALUES($1,$2),($1,$3)`,
      [conversationId, req.user.sub, recipient_user_id]
    );
    await client.query(
      `INSERT INTO messages(conversation_id,sender_id,body) VALUES($1,$2,$3)`,
      [conversationId, req.user.sub, String(first_message).trim()]
    );
    await client.query('COMMIT');
    transactionStarted = false;
    res.status(201).json({ conversation_id: conversationId });
  } catch (e) {
    if (client && transactionStarted) {
      try {
        await client.query('ROLLBACK');
      } catch (rollbackError) {
        console.error('Conversation rollback failed:', rollbackError);
      }
    }
    console.error(e);
    res.status(500).json({ error: 'CONVERSATION_CREATE_FAILED' });
  } finally {
    client?.release();
  }
});

app.get('/api/v1/conversations', requireAuth, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT c.id, c.subject, c.updated_at,
              m.body AS last_message, m.created_at AS last_message_at
       FROM conversations c
       JOIN conversation_participants cp ON cp.conversation_id=c.id AND cp.user_id=$1
       LEFT JOIN LATERAL (
         SELECT body, created_at FROM messages
         WHERE conversation_id=c.id ORDER BY created_at DESC LIMIT 1
       ) m ON TRUE
       ORDER BY COALESCE(m.created_at,c.updated_at) DESC`,
      [req.user.sub]
    );
    res.json({ count: result.rowCount, items: result.rows });
  } catch (e) { console.error(e); res.status(500).json({error:'CONVERSATIONS_LOAD_FAILED'}); }
});

app.get('/api/v1/conversations/:id/messages', requireAuth, async (req, res) => {
  try {
    const member = await pool.query(
      `SELECT 1 FROM conversation_participants WHERE conversation_id=$1 AND user_id=$2`,
      [req.params.id, req.user.sub]
    );
    if (!member.rowCount) return res.status(403).json({error:'NOT_A_PARTICIPANT'});
    const result = await pool.query(
      `SELECT id, sender_id, body, created_at, read_at FROM messages
       WHERE conversation_id=$1 ORDER BY created_at ASC LIMIT 500`,
      [req.params.id]
    );
    await pool.query(
      `UPDATE conversation_participants SET last_read_at=now()
       WHERE conversation_id=$1 AND user_id=$2`,
      [req.params.id, req.user.sub]
    );
    res.json({ count: result.rowCount, items: result.rows });
  } catch (e) { console.error(e); res.status(500).json({error:'MESSAGES_LOAD_FAILED'}); }
});

app.post('/api/v1/conversations/:id/messages', requireAuth, async (req, res) => {
  try {
    const body = String(req.body?.body || '').trim();
    if (!body || body.length > 4000) return res.status(400).json({error:'INVALID_MESSAGE'});
    const member = await pool.query(
      `SELECT 1 FROM conversation_participants WHERE conversation_id=$1 AND user_id=$2`,
      [req.params.id, req.user.sub]
    );
    if (!member.rowCount) return res.status(403).json({error:'NOT_A_PARTICIPANT'});
    const result = await pool.query(
      `INSERT INTO messages(conversation_id,sender_id,body) VALUES($1,$2,$3)
       RETURNING id, sender_id, body, created_at`,
      [req.params.id, req.user.sub, body]
    );
    await pool.query(`UPDATE conversations SET updated_at=now() WHERE id=$1`, [req.params.id]);
    res.status(201).json(result.rows[0]);
  } catch (e) { console.error(e); res.status(500).json({error:'MESSAGE_SEND_FAILED'}); }
});

// Search only returns offers with a known ETA no greater than 14 days.
// ETA is a supplier estimate until supported by a contracted carrier SLA.

app.get('/api/v1/cities', async (_req, res) => {
  try {
    const result = await pool.query(
      `SELECT city_name_ar AS name, region_name_ar AS region
       FROM saudi_cities ORDER BY region_name_ar, city_name_ar`
    );
    res.json({ count: result.rowCount, items: [{name: 'كل المدن', region: 'السعودية'}, ...result.rows] });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'CITIES_LOAD_FAILED' });
  }
});

app.get('/api/v1/salvage-yards', async (req, res) => {
  try {
    const values = [];
    const where = ["seller_type = 'salvage_yard'", "status = 'verified'", "country_code = 'SA'"];
    if (req.query.city) {
      values.push(req.query.city);
      where.push(`city = $${values.length}`);
    }
    const result = await pool.query(
      `SELECT id, store_name, city, district, address_text, latitude, longitude,
              contact_phone
       FROM sellers WHERE ${where.join(' AND ')}
       ORDER BY city, store_name LIMIT 300`,
      values
    );
    res.json({ count: result.rowCount, items: result.rows });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'YARDS_LOAD_FAILED' });
  }
});

app.get('/api/v1/offers', async (req, res) => {
  try {
    const { q = '', make, model, year, category, condition, maxPrice, city } = req.query;
    const values = [];
    const where = ["o.is_active = TRUE", "o.delivery_days IS NOT NULL", "o.delivery_days BETWEEN 0 AND 14", "p.is_active = TRUE", "s.status = 'verified'", "s.country_code = 'SA'"];
    const add = (sql, value) => { values.push(value); where.push(sql.replace('?', `$${values.length}`)); };
    if (q.trim()) {
      values.push(q.trim(), q.trim());
      where.push(`(p.name ILIKE '%' || $${values.length - 1} || '%' OR p.oem_number ILIKE '%' || $${values.length} || '%')`);
    }
    // OEM exact search is also exposed separately below to avoid ambiguity.
    if (city && city !== 'كل المدن') add("s.city = ?", city);
    if (make) add("v.make = ?", make);
    if (model) add("v.model = ?", model);
    if (year) add("v.year = ?", Number(year));
    if (category) add("p.category = ?", category);
    if (condition) add("o.condition = ?", condition);
    if (maxPrice) add("o.price_sar <= ?", Number(maxPrice));

    const sql = `
      SELECT o.id AS offer_id, p.name, p.oem_number, p.category, o.condition,
             o.price_sar, o.delivery_days, o.delivery_estimate_at,
             s.store_name, s.city, s.country_code, s.seller_type
      FROM offers o
      JOIN products p ON p.id = o.product_id
      JOIN sellers s ON s.id = o.seller_id
      LEFT JOIN offer_vehicle_fitment f ON f.offer_id = o.id
      LEFT JOIN vehicles v ON v.id = f.vehicle_id
      WHERE ${where.join(' AND ')}
      ORDER BY o.price_sar ASC, o.delivery_days ASC
      LIMIT 100`;
    const result = await pool.query(sql, values);
    res.json({ count: result.rowCount, max_delivery_days: 14, items: result.rows });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: 'SEARCH_FAILED' });
  }
});

app.get('/api/v1/parts/oem/:number', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT p.id, p.name, p.oem_number, p.category FROM products p
       WHERE p.oem_number = $1 AND p.is_active = TRUE LIMIT 50`,
      [req.params.number]
    );
    res.json({ count: result.rowCount, items: result.rows });
  } catch {
    res.status(500).json({ error: 'OEM_LOOKUP_FAILED' });
  }
});

app.use((_req, res) => {
  res.status(404).json({
    error: 'NOT_FOUND',
    message: 'مسار API غير موجود',
  });
});

app.use((error, _req, res, next) => {
  if (res.headersSent) return next(error);

  const status = Number.isInteger(error.status) ? error.status : 500;
  const invalidJson = error.type === 'entity.parse.failed';
  if (status >= 500) console.error('Unhandled API error:', error);
  return res.status(status).json({
    error: invalidJson ? 'INVALID_JSON' : status === 404 ? 'NOT_FOUND' : 'REQUEST_FAILED',
    message: invalidJson
      ? 'صيغة JSON للطلب غير صالحة'
      : status === 404
          ? 'مسار API غير موجود'
          : status >= 500
              ? 'حدث خطأ في الخادم'
              : 'تعذر معالجة الطلب',
  });
});

app.listen(process.env.PORT || 3000, () => console.log(`QITAA API on ${process.env.PORT || 3000}`));
