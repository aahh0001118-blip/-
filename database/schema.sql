CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE vehicles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  make TEXT NOT NULL,
  model TEXT NOT NULL,
  year SMALLINT NOT NULL CHECK (year BETWEEN 1950 AND 2100),
  generation TEXT,
  engine_code TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(make, model, year, engine_code)
);

CREATE TABLE saudi_cities (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  city_name_ar TEXT NOT NULL UNIQUE,
  region_name_ar TEXT NOT NULL
);

INSERT INTO saudi_cities(city_name_ar, region_name_ar) VALUES
('الرياض','منطقة الرياض'),('الخرج','منطقة الرياض'),('الدوادمي','منطقة الرياض'),
('مكة المكرمة','منطقة مكة المكرمة'),('جدة','منطقة مكة المكرمة'),('الطائف','منطقة مكة المكرمة'),
('المدينة المنورة','منطقة المدينة المنورة'),('ينبع','منطقة المدينة المنورة'),
('الدمام','المنطقة الشرقية'),('الخبر','المنطقة الشرقية'),('الظهران','المنطقة الشرقية'),
('الأحساء','المنطقة الشرقية'),('الجبيل','المنطقة الشرقية'),('حفر الباطن','المنطقة الشرقية'),
('بريدة','منطقة القصيم'),('عنيزة','منطقة القصيم'),('الرس','منطقة القصيم'),
('أبها','منطقة عسير'),('خميس مشيط','منطقة عسير'),('بيشة','منطقة عسير'),('محايل عسير','منطقة عسير'),
('تبوك','منطقة تبوك'),('حائل','منطقة حائل'),('عرعر','منطقة الحدود الشمالية'),
('سكاكا','منطقة الجوف'),('القريات','منطقة الجوف'),('جازان','منطقة جازان'),
('صبيا','منطقة جازان'),('أبو عريش','منطقة جازان'),('نجران','منطقة نجران'),
('الباحة','منطقة الباحة'),('بلجرشي','منطقة الباحة')
ON CONFLICT (city_name_ar) DO NOTHING;

CREATE TABLE sellers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_name TEXT NOT NULL,
  seller_type TEXT NOT NULL CHECK (seller_type IN ('salvage_yard','parts_store','distributor','international_supplier')),
  country_code CHAR(2) NOT NULL DEFAULT 'SA',
  city TEXT,
  district TEXT,
  address_text TEXT,
  latitude NUMERIC(10,7),
  longitude NUMERIC(10,7),
  city_id UUID REFERENCES saudi_cities(id),
  commercial_registration TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','verified','suspended')),
  contact_phone TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  oem_number TEXT,
  category TEXT NOT NULL,
  description TEXT,
  brand TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX products_oem_idx ON products(oem_number);
CREATE INDEX products_name_search_idx ON products USING gin (to_tsvector('simple', coalesce(name,'')));

CREATE TABLE offers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES products(id),
  seller_id UUID NOT NULL REFERENCES sellers(id),
  condition TEXT NOT NULL CHECK (condition IN ('new_genuine','new_aftermarket','used_genuine','refurbished')),
  price_sar NUMERIC(12,2) NOT NULL CHECK (price_sar >= 0),
  quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity >= 0),
  delivery_days SMALLINT CHECK (delivery_days BETWEEN 0 AND 365),
  delivery_estimate_at DATE,
  delivery_is_guaranteed BOOLEAN NOT NULL DEFAULT FALSE,
  warranty_days INTEGER NOT NULL DEFAULT 0,
  return_policy TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX offers_search_idx ON offers(is_active, delivery_days, price_sar);

CREATE TABLE offer_vehicle_fitment (
  offer_id UUID NOT NULL REFERENCES offers(id) ON DELETE CASCADE,
  vehicle_id UUID NOT NULL REFERENCES vehicles(id),
  fitment_source TEXT NOT NULL DEFAULT 'seller',
  verified BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY(offer_id, vehicle_id)
);

CREATE TABLE product_images (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  image_url TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  buyer_id UUID NOT NULL,
  offer_id UUID NOT NULL REFERENCES offers(id),
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  unit_price_sar NUMERIC(12,2) NOT NULL,
  shipping_sar NUMERIC(12,2) NOT NULL DEFAULT 0,
  tax_sar NUMERIC(12,2) NOT NULL DEFAULT 0,
  total_sar NUMERIC(12,2) NOT NULL,
  promised_delivery_date DATE,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (promised_delivery_date IS NULL OR promised_delivery_date <= CURRENT_DATE + INTERVAL '14 days')
);

CREATE TABLE supplier_integrations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id UUID NOT NULL REFERENCES sellers(id),
  integration_type TEXT NOT NULL CHECK (integration_type IN ('api','csv','manual')),
  endpoint_label TEXT,
  credential_secret_ref TEXT,
  sync_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  last_synced_at TIMESTAMPTZ
);

CREATE INDEX sellers_city_idx ON sellers(city);
CREATE INDEX sellers_type_city_idx ON sellers(seller_type, country_code, city);


-- In-app messaging: conversations are private to their participants.
CREATE TABLE app_users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name TEXT NOT NULL,
  phone_e164 TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'customer' CHECK (role IN ('customer','seller','admin')),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE conversations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  subject TEXT,
  related_offer_id UUID REFERENCES offers(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE conversation_participants (
  conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_read_at TIMESTAMPTZ,
  PRIMARY KEY (conversation_id, user_id)
);

CREATE TABLE messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES app_users(id),
  body TEXT NOT NULL CHECK (length(body) BETWEEN 1 AND 4000),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  read_at TIMESTAMPTZ
);
CREATE INDEX messages_conversation_created_idx ON messages(conversation_id, created_at);
