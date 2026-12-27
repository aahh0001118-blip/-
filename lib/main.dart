import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

void main() => runApp(const QitaaApp());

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
      final params = <String, String>{};
      if (city != 'كل المدن') params['city'] = city;
      if (search.text.trim().isNotEmpty) params['q'] = search.text.trim();
      final uri = Uri.parse('$apiBaseUrl/api/v1/offers').replace(queryParameters: params);
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw Exception('تعذر الاتصال بالخادم');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      setState(() {
        offers = (data['items'] as List<dynamic>? ?? []);
        status = offers.isEmpty ? 'لا توجد عروض مطابقة حاليًا' : 'نتائج متاحة: ${offers.length}';
      });
    } catch (_) {
      setState(() { status = 'تعذر الاتصال بالخادم. تأكد من تشغيل الخادم وضبط عنوانه.'; offers = []; });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadYards() async {
    setState(() { loading = true; status = 'جاري تحميل التشاليح...'; });
    try {
      final params = city == 'كل المدن' ? <String,String>{} : {'city': city};
      final uri = Uri.parse('$apiBaseUrl/api/v1/salvage-yards').replace(queryParameters: params);
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw Exception();
      final data = jsonDecode(response.body) as Map<String,dynamic>;
      setState(() {
        yards = data['items'] as List<dynamic>? ?? [];
        status = yards.isEmpty ? 'لا توجد تشاليح موثقة مسجلة في هذا النطاق بعد' : 'تشاليح موثقة: ${yards.length}';
      });
    } catch (_) {
      setState(() { status = 'تعذر الاتصال بالخادم'; yards = []; });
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
