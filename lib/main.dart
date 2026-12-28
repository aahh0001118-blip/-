import 'dart:async';
import 'package:flutter/material.dart';
import 'services/api_service.dart';

void main() {
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    ErrorWidget.builder = (details) => Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'تعذر تشغيل واجهة التطبيق: ${details.exception}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
    runApp(const QitaaApp());
  }, (error, stack) {
    debugPrint('QITAA startup error: $error');
    debugPrintStack(stackTrace: stack);
  });
}

class QitaaApp extends StatelessWidget {
  const QitaaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'قِطعة | QITAA',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1757B8)),
      scaffoldBackgroundColor: const Color(0xFFF5F7FB),
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final search = TextEditingController();
  String city = 'كل المدن';
  String category = 'الكل';
  bool loading = false;
  String status = 'اختر مدينة أو ابحث في جميع مدن المملكة';
  List<dynamic> yards = [];
  List<dynamic> offers = [];

  static const cities = [
    'كل المدن','الرياض','الخرج','الدوادمي','مكة المكرمة','جدة','الطائف',
    'المدينة المنورة','ينبع','الدمام','الخبر','الظهران','الأحساء','الجبيل',
    'حفر الباطن','بريدة','عنيزة','الرس','أبها','خميس مشيط','بيشة','محايل عسير',
    'تبوك','حائل','عرعر','سكاكا','القريات','جازان','صبيا','أبو عريش','نجران',
    'الباحة','بلجرشي'
  ];

  Future<void> searchMarket() async {
    setState(() { loading = true; status = 'جاري البحث...'; });
    try {
      final data = await ApiService.searchOffers(
        search: search.text,
        city: city,
      ) as Map<String, dynamic>;
      setState(() {
        offers = (data['items'] as List<dynamic>? ?? []);
        status = offers.isEmpty ? 'لا توجد عروض مطابقة حاليًا' : 'نتائج متاحة: ${offers.length}';
      });
    } catch (error) {
      setState(() {
        status = 'تعذر الاتصال بالخادم: $error';
        offers = [];
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadYards() async {
    setState(() { loading = true; status = 'جاري تحميل التشاليح...'; });
    try {
      final data = await ApiService.salvageYards(city: city)
          as Map<String, dynamic>;
      setState(() {
        yards = data['items'] as List<dynamic>? ?? [];
        status = yards.isEmpty ? 'لا توجد تشاليح موثقة مسجلة في هذا النطاق بعد' : 'تشاليح موثقة: ${yards.length}';
      });
    } catch (error) {
      setState(() {
        status = 'تعذر الاتصال بالخادم: $error';
        yards = [];
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('قِطعة', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Color(0xFF102A56))),
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none))],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFF102A56), Color(0xFF2672D8)]),
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('سوق قطع الغيار السعودي', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
            SizedBox(height: 7),
            Text('ابحث في التشاليح والمتاجر حسب المدينة', style: TextStyle(color: Colors.white70)),
            SizedBox(height: 12),
            Row(children: [Icon(Icons.local_shipping_outlined, color: Colors.white), SizedBox(width: 7),
              Text('عروض بمدة توصيل لا تتجاوز 14 يومًا', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))])
          ]),
        ),
        const SizedBox(height: 18),
        const Text('حدد المدينة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: city,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true, fillColor: Colors.white,
            prefixIcon: const Icon(Icons.location_city),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
          items: cities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) { if (v != null) setState(() => city = v); },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: search,
          decoration: InputDecoration(
            hintText: 'اسم القطعة أو رقمها OEM',
            filled: true, fillColor: Colors.white,
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
          onSubmitted: (_) => searchMarket(),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: FilledButton.icon(onPressed: loading ? null : searchMarket,
            icon: const Icon(Icons.search), label: const Text('ابحث عن قطعة'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: loading ? null : loadYards,
            icon: const Icon(Icons.store), label: const Text('اعرض التشاليح'))),
        ]),
        Card(
          elevation: 0,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.add_business)),
            title: const Text(
              'سجّل تشليحك في قِطعة',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('افتح حسابًا لتسجيل منشأتك وطلب توثيقها'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SalvageRegistrationPage(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('دليل التشاليح', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          Text(city, style: const TextStyle(color: Color(0xFF1757B8), fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator())),
        if (!loading) Text(status, style: const TextStyle(color: Colors.black54)),
        ...yards.map((y) => Card(
          elevation: 0, color: Colors.white,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.car_repair)),
            title: Text(y['store_name']?.toString() ?? 'تشليح'),
            subtitle: Text([y['city'], y['district'], y['address_text']].where((e) => e != null && e.toString().isNotEmpty).join(' · ')),
            trailing: const Icon(Icons.verified, color: Colors.green),
          ),
        )),
        Card(
          elevation: 0,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.chat_bubble_outline)),
            title: const Text('مراسلاتك مع البائعين', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('استفسر عن توفر القطعة والسعر والضمان والتوصيل'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MessagesInfoPage())),
          ),
        ),
        if (offers.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text('نتائج القطع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ...offers.map((o) => Card(
            elevation: 0, color: Colors.white,
            child: ListTile(
              title: Text(o['name']?.toString() ?? 'قطعة غيار'),
              subtitle: Text('${o['store_name'] ?? 'بائع'} · ${o['city'] ?? ''} · ${o['delivery_days'] ?? '?'} يوم'),
              trailing: Text('${o['price_sar'] ?? '--'} ر.س', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ))
        ],
        const SizedBox(height: 22),
        const Text('ملاحظة: لا تظهر إلا التشاليح الموثقة والعروض التي تتوفر لها مدة توصيل مسجلة. قاعدة المدن قابلة للتوسع، وتسجيل التشاليح يتطلب إدخال بياناتها والتحقق منها.', style: TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
    ),
  );
}

class SalvageRegistrationPage extends StatefulWidget {
  const SalvageRegistrationPage({super.key});

  @override
  State<SalvageRegistrationPage> createState() =>
      _SalvageRegistrationPageState();
}

class _SalvageRegistrationPageState extends State<SalvageRegistrationPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final store = TextEditingController();
  final contact = TextEditingController();
  final district = TextEditingController();
  final address = TextEditingController();
  final cr = TextEditingController();

  String city = 'جدة';
  bool sending = false;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    password.dispose();
    store.dispose();
    contact.dispose();
    district.dispose();
    address.dispose();
    cr.dispose();
    super.dispose();
  }

  Widget field(
    String label,
    TextEditingController controller, {
    bool secret = false,
    TextInputType? keyboard,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: secret,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
        ),
        validator: required
            ? (value) => (value == null || value.trim().isEmpty)
                ? 'هذا الحقل مطلوب'
                : null
            : null,
      ),
    );
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    if (password.text.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('كلمة المرور يجب أن تكون 10 خانات على الأقل'),
        ),
      );
      return;
    }

    setState(() => sending = true);
    try {
      await ApiService.registerSalvageYard(
        fullName: name.text,
        phone: phone.text,
        password: password.text,
        storeName: store.text,
        city: city,
        contactPhone: contact.text,
        district: district.text,
        address: address.text,
        commercialRegistration: cr.text,
      );

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('تم استلام طلبك'),
          content: const Text(
            'تم تسجيل حساب التشليح. سيظهر في دليل قِطعة بعد مراجعة البيانات وتوثيق المنشأة.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('حسنًا'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر التسجيل: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const cities = [
      'جدة',
      'مكة المكرمة',
      'الرياض',
      'المدينة المنورة',
      'الدمام',
      'الطائف',
      'أبها',
      'تبوك',
      'بريدة',
      'حائل',
      'جازان',
      'نجران',
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تسجيل تشليح جديد')),
        body: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'بيانات المسؤول',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              field('اسم المسؤول', name),
              field(
                'رقم الجوال مع مفتاح الدولة مثل +9665xxxxxxxx',
                phone,
                keyboard: TextInputType.phone,
              ),
              field(
                'كلمة المرور (10 خانات على الأقل)',
                password,
                secret: true,
              ),
              const SizedBox(height: 8),
              const Text(
                'بيانات التشليح',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              field('اسم التشليح', store),
              DropdownButtonFormField<String>(
                value: city,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'المدينة',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: cities
                    .map((value) =>
                        DropdownMenuItem(value: value, child: Text(value)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => city = value);
                },
              ),
              const SizedBox(height: 12),
              field(
                'رقم التواصل مع التشليح',
                contact,
                keyboard: TextInputType.phone,
              ),
              field('الحي', district, required: false),
              field('العنوان بالتفصيل', address, required: false),
              field(
                'رقم السجل التجاري (اختياري)',
                cr,
                required: false,
              ),
              const SizedBox(height: 8),
              const Text(
                'سيكون حسابك قيد المراجعة، ولن يظهر التشليح للعملاء قبل التوثيق.',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: sending ? null : submit,
                icon: sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.how_to_reg),
                label: Text(
                  sending ? 'جارٍ إرسال الطلب...' : 'إرسال طلب التسجيل',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class MessagesInfoPage extends StatelessWidget {
  const MessagesInfoPage({super.key});
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('مراسلات قِطعة')),
      body: ListView(padding: const EdgeInsets.all(20), children: const [
        Icon(Icons.forum_outlined, size: 64, color: Color(0xFF1757B8)),
        SizedBox(height: 16),
        Text('تواصل مباشرة مع البائع', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        SizedBox(height: 10),
        Text('بعد تسجيل الدخول، تقدر تبدأ محادثة مرتبطة بالقطعة وتسأل عن حالتها وصورها والضمان وموعد التوصيل. المحادثات خاصة بين أطرافها.',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
        SizedBox(height: 20),
        Card(child: ListTile(leading: Icon(Icons.lock_outline), title: Text('محادثات خاصة'), subtitle: Text('لا يستطيع الاطلاع عليها إلا المشاركون.'))),
        Card(child: ListTile(leading: Icon(Icons.photo_camera_outlined), title: Text('المرحلة التالية'), subtitle: Text('إضافة إرسال الصور والإشعارات الفورية بعد تجهيز خدمة الملفات والإشعارات.'))),
      ]),
    ),
  );
}
