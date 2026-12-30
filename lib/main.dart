import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_picker/image_picker.dart';
import 'firebase_options.dart';
import 'services/salvage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? firebaseSetupError;
  if (!DefaultFirebaseOptions.isConfigured) {
    firebaseSetupError = 'إعداد Firebase غير مكتمل لهذا التطبيق.';
  } else {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (error) {
      debugPrint('Firebase initialization failed: $error');
      firebaseSetupError = 'تعذر الاتصال بإعداد Firebase لهذا التطبيق.';
    }
  }
  runApp(QitaaApp(firebaseSetupError: firebaseSetupError));
}

class QitaaApp extends StatelessWidget {
  const QitaaApp({super.key, this.firebaseSetupError});

  final String? firebaseSetupError;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'قِطعة | QITAA',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1757B8)),
      scaffoldBackgroundColor: const Color(0xFFF5F7FB),
    ),
    home: firebaseSetupError == null
        ? const HomePage()
        : FirebaseSetupPage(message: firebaseSetupError!),
  );
}

class FirebaseSetupPage extends StatelessWidget {
  const FirebaseSetupPage({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                '$message\n\nأكمل إعداد مشروع Firebase ثم أنشئ نسخة التطبيق من جديد.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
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
  bool loading = false;
  String status = 'اختر مدينة أو ابحث في جميع مدن المملكة';
  List<dynamic> yards = [];
  List<dynamic> parts = [];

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
      final snapshot = await SalvageService.getParts().first;
      final query = search.text.trim().toLowerCase();
      final results = snapshot.docs
          .map((doc) => doc.data())
          .where((part) {
            final matchesQuery = query.isEmpty ||
                (part['name']?.toString().toLowerCase().contains(query) ??
                    false) ||
                (part['car']?.toString().toLowerCase().contains(query) ??
                    false);
            final matchesCity = city == 'كل المدن' || part['city'] == city;
            return matchesQuery && matchesCity;
          })
          .toList();
      if (!mounted) return;
      setState(() {
        parts = results;
        status = parts.isEmpty
            ? 'لا توجد قطع معتمدة مطابقة حاليًا'
            : 'قطع متاحة: ${parts.length}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        status = 'تعذر تحميل القطع: $error';
        parts = [];
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadYards() async {
    setState(() { loading = true; status = 'جاري تحميل التشاليح...'; });
    try {
      final snapshot = await SalvageService.getYards().first;
      final results = snapshot.docs
          .map((doc) => doc.data())
          .where((yard) => city == 'كل المدن' || yard['city'] == city)
          .toList();
      if (!mounted) return;
      setState(() {
        yards = results;
        status = yards.isEmpty ? 'لا توجد تشاليح موثقة مسجلة في هذا النطاق بعد' : 'تشاليح موثقة: ${yards.length}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        status = 'تعذر تحميل التشاليح: $error';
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
            Text('ابحث في التشاليح والقطع المعتمدة حسب المدينة', style: TextStyle(color: Colors.white70)),
            SizedBox(height: 12),
            Row(children: [Icon(Icons.local_shipping_outlined, color: Colors.white), SizedBox(width: 7),
              Text('قطع معتمدة من منشآت موثقة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))])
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
            hintText: 'اسم القطعة أو السيارة',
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
        Card(
          elevation: 0,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.add_box_outlined)),
            title: const Text(
              'أضف قطعة إلى مخزونك',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('يتطلب تسجيل الدخول بحساب تشليح'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddPartPage()),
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
            title: Text(y['name']?.toString() ?? 'تشليح'),
            subtitle: Text([y['city'], y['address'], y['phone']].where((e) => e != null && e.toString().isNotEmpty).join(' · ')),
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
        if (parts.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text('نتائج القطع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ...parts.map((o) => Card(
            elevation: 0, color: Colors.white,
            child: ListTile(
              leading: o['imageUrl'] is String && (o['imageUrl'] as String).isNotEmpty
                  ? Image.network(
                      o['imageUrl'] as String,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.image_not_supported_outlined),
                    )
                  : const CircleAvatar(child: Icon(Icons.build_outlined)),
              title: Text(o['name']?.toString() ?? 'قطعة غيار'),
              subtitle: Text('${o['yardName'] ?? 'تشليح'} · ${o['city'] ?? ''} · ${o['car'] ?? ''}'),
              trailing: Text('${o['price'] ?? '--'} ر.س', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ))
        ],
        const SizedBox(height: 22),
        const Text('لا تظهر إلا التشاليح والقطع التي اعتمدها المسؤول. طلبات التسجيل والقطع الجديدة تبقى قيد المراجعة حتى اعتمادها.', style: TextStyle(fontSize: 12, color: Colors.black54)),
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
  final email = TextEditingController();
  final password = TextEditingController();
  final store = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();

  String city = 'جدة';
  bool sending = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
    store.dispose();
    address.dispose();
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
      await SalvageService.registerYard(
        ownerName: name.text,
        name: store.text,
        city: city,
        phone: phone.text,
        address: address.text,
        email: email.text,
        password: password.text,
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
                'البريد الإلكتروني',
                email,
                keyboard: TextInputType.emailAddress,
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
                phone,
                keyboard: TextInputType.phone,
              ),
              field('العنوان بالتفصيل', address),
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

class AddPartPage extends StatefulWidget {
  const AddPartPage({super.key});

  @override
  State<AddPartPage> createState() => _AddPartPageState();
}

class _AddPartPageState extends State<AddPartPage> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final car = TextEditingController();
  final price = TextEditingController();
  XFile? image;
  bool sending = false;

  bool get signedIn => SalvageService.auth.currentUser != null;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    car.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    final selected = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (selected != null && mounted) setState(() => image = selected);
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => sending = true);
    try {
      if (!signedIn) {
        await SalvageService.signInYard(
          email: email.text,
          password: password.text,
        );
        if (mounted) setState(() {});
        return;
      }

      await SalvageService.addPart(
        name: name.text,
        car: car.text,
        price: price.text,
        imageBytes: image == null ? null : await image!.readAsBytes(),
        imageContentType: image?.mimeType,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أُرسلت القطعة للمراجعة قبل نشرها.')),
      );
      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إكمال الطلب: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: Text(signedIn ? 'إضافة قطعة' : 'دخول أصحاب التشاليح'),
          ),
          body: Form(
            key: formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (!signedIn) ...[
                  _partField('البريد الإلكتروني', email,
                      keyboard: TextInputType.emailAddress),
                  _partField('كلمة المرور', password, secret: true),
                ] else ...[
                  _partField('اسم القطعة', name),
                  _partField('السيارة المناسبة', car),
                  _partField('السعر بالريال', price,
                      keyboard: TextInputType.number),
                  OutlinedButton.icon(
                    onPressed: sending ? null : pickImage,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(image == null ? 'اختر صورة للقطعة (اختياري)' : 'تم اختيار الصورة'),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: sending ? null : submit,
                  child: Text(
                    sending
                        ? 'جارٍ الإرسال...'
                        : signedIn
                            ? 'إرسال القطعة للمراجعة'
                            : 'تسجيل الدخول',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

Widget _partField(
  String label,
  TextEditingController controller, {
  bool secret = false,
  TextInputType? keyboard,
}) =>
    Padding(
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
        validator: (value) =>
            (value == null || value.trim().isEmpty) ? 'هذا الحقل مطلوب' : null,
      ),
    );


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
