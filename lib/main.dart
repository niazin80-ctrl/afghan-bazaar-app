
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const AfghanBazaarApp());
}

class AfghanBazaarApp extends StatelessWidget {
  const AfghanBazaarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Afghan Bazaar',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087A3D),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F9F7),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1.5,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF087A3D),
          foregroundColor: Colors.white,
          centerTitle: false,
          elevation: 0,
        ),
        useMaterial3: true,
      ),
      home: const BazaarHome(),
    );
  }
}

class AdItem {
  final int id;
  final String title;
  final String price;
  final String category;
  final String province;
  final String district;
  final List<String> photoPaths;

  AdItem({
    required this.id,
    required this.title,
    required this.price,
    required this.category,
    required this.province,
    required this.district,
    this.photoPaths = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'price': price, 'category': category,
    'province': province, 'district': district, 'photoPaths': photoPaths,
  };

  factory AdItem.fromJson(Map<String, dynamic> json) => AdItem(
    id: json['id'] as int,
    title: json['title'] as String,
    price: json['price'] as String,
    category: json['category'] as String,
    province: json['province'] as String,
    district: json['district'] as String,
    photoPaths: (json['photoPaths'] as List?)?.map((e) => e.toString()).toList() ?? const [],
  );
}

class BazaarHome extends StatefulWidget {
  const BazaarHome({super.key});

  @override
  State<BazaarHome> createState() => _BazaarHomeState();
}

class _BazaarHomeState extends State<BazaarHome> {
  String language = 'ps';
  int page = 0;
  String search = '';
  String selectedCategory = 'ټول';
  bool loadingLocations = true;
  String locationError = '';
  User? currentUser;
  String? verificationId;
  bool sendingCode = false;

  List<Map<String, dynamic>> provinces = [];
  List<AdItem> ads = [
    AdItem(
      id: 1,
      title: 'ښکلی موټر د خرڅلاو لپاره',
      price: '650000',
      category: 'موټر',
      province: 'کابل',
      district: 'کابل',
    ),
    AdItem(
      id: 2,
      title: 'د کور ښکلی فرنیچر',
      price: '28000',
      category: 'فرنیچر',
      province: 'خوست',
      district: 'متون',
    ),
    AdItem(
      id: 3,
      title: 'موبایل د خرڅلاو لپاره',
      price: '12000',
      category: 'موبایل',
      province: 'کندهار',
      district: 'کندهار',
    ),
  ];

  final Set<int> favorites = {};
  final List<String> categories = [
    'ټول',
    'موټر',
    'کورونه',
    'موبایل',
    'برېښنايي وسایل',
    'فرنیچر',
    'څاروي',
    'کرنه',
    'جامې',
    'دندې',
    'موټرسایکل',
    'خدمات',
    'نور',
  ];

  String tr(String ps, String dr, String en) {
    if (language == 'dr') return dr;
    if (language == 'en') return en;
    return ps;
  }

  @override
  void initState() {
    super.initState();
    currentUser = FirebaseAuth.instance.currentUser;
    restoreLocalData();
    loadLocations();
  }

  Future<void> restoreLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedAds = prefs.getString('bazaar_ads_v1');
    final savedFavorites = prefs.getStringList('bazaar_favorites_v1') ?? [];
    if (!mounted) return;
    setState(() {
      if (savedAds != null) {
        try {
          final decoded = jsonDecode(savedAds) as List;
          ads = decoded.map((item) => AdItem.fromJson(
            Map<String, dynamic>.from(item as Map),
          )).toList();
        } catch (_) {
          // Keep the built-in sample listings if stored data is invalid.
        }
      }
      favorites
        ..clear()
        ..addAll(savedFavorites.map((value) => int.tryParse(value))
          .whereType<int>());
      language = prefs.getString('bazaar_language_v1') ?? language;
    });
  }

  Future<void> saveAds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bazaar_ads_v1',
      jsonEncode(ads.map((ad) => ad.toJson()).toList()));
  }

  Future<void> saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('bazaar_favorites_v1',
      favorites.map((id) => id.toString()).toList());
  }

  Future<void> saveLanguage(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bazaar_language_v1', value);
  }

  Future<void> loadLocations() async {
    try {
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse(
        'https://raw.githubusercontent.com/open-admin-data/afghanistan-administrative-divisions/main/data/hierarchy.json',
      ));
      request.headers.set('User-Agent', 'AfghanBazaarApp');
      final response = await request.close();
      if (response.statusCode != 200) {
        throw Exception('Location data unavailable');
      }
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final list = decoded['data'] as List;
      if (!mounted) return;
      setState(() {
        provinces = list.cast<Map<String, dynamic>>();
        loadingLocations = false;
      });
      client.close();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loadingLocations = false;
        locationError = 'د ولایتونو معلوماتو ته انټرنېټي اړیکه نشته';
      });
    }
  }

  List<AdItem> get visibleAds {
    return ads.where((ad) {
      final matchesSearch = ad.title.toLowerCase().contains(search.toLowerCase()) ||
          ad.province.toLowerCase().contains(search.toLowerCase());
      final matchesCategory =
          selectedCategory == 'ټول' || ad.category == selectedCategory;
      final matchesFavorite = page != 1 || favorites.contains(ad.id);
      return matchesSearch && matchesCategory && matchesFavorite;
    }).toList();
  }

  void addNewAd() {
    final titleController = TextEditingController();
    final priceController = TextEditingController();
    final picker = ImagePicker();
    final selectedPhotos = <XFile>[];
    String category = categories[1];
    String? province;
    String? district;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) {
          final selectedProvince = provinces.cast<Map<String, dynamic>?>()
              .firstWhere((p) => p?['name']?['local'] == province,
                  orElse: () => null);
          final districtList = (selectedProvince?['district'] as List?) ?? [];
          final isEnglish = language == 'en';

          Widget formFields() => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: tr('د اعلان نوم', 'عنوان اعلان', 'Listing title'),
                  prefixIcon: const Icon(Icons.title),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr('بیه په افغانی', 'قیمت به افغانی', 'Price (AFN)'),
                  prefixIcon: const Icon(Icons.payments_outlined),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: category,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('کټګوري', 'دسته‌بندی', 'Category'),
                  border: const OutlineInputBorder(),
                ),
                items: categories.skip(1).map((c) =>
                  DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) { if (v != null) refreshDialog(() => category = v); },
              ),
              const SizedBox(height: 10),
              if (loadingLocations)
                const LinearProgressIndicator()
              else
                DropdownButtonFormField<String>(
                  value: province,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr('ولایت', 'ولایت', 'Province'),
                    border: const OutlineInputBorder(),
                  ),
                  items: provinces.map((p) => DropdownMenuItem<String>(
                    value: p['name']['local'].toString(),
                    child: Text(p['name']['local'].toString()),
                  )).toList(),
                  onChanged: (v) => refreshDialog(() { province = v; district = null; }),
                ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: district,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('ولسوالي', 'ولسوالی', 'District'),
                  border: const OutlineInputBorder(),
                ),
                items: districtList.map<DropdownMenuItem<String>>((d) =>
                  DropdownMenuItem(
                    value: d['name']['local'].toString(),
                    child: Text(d['name']['local'].toString()),
                  )).toList(),
                onChanged: province == null ? null :
                  (v) => refreshDialog(() => district = v),
              ),
            ],
          );

          Widget photoPanel() => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('انځورونه', 'تصاویر', 'Photos'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                tr('تر ۲۰ انځورونو پورې', 'تا ۲۰ تصویر', 'Up to 20 photos'),
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: selectedPhotos.length >= 20 ? null : () async {
                  final files = await picker.pickMultiImage(imageQuality: 82);
                  if (files.isEmpty) return;
                  refreshDialog(() {
                    for (final file in files) {
                      if (selectedPhotos.length >= 20) break;
                      if (!selectedPhotos.any((x) => x.path == file.path)) {
                        selectedPhotos.add(file);
                      }
                    }
                  });
                },
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(tr('عکسونه زیات کړئ', 'افزودن عکس', 'Add photos')),
              ),
              if (selectedPhotos.isEmpty)
                Container(
                  height: 116,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F7F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade100),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_library_outlined, size: 34, color: Colors.green.shade700),
                      const SizedBox(height: 5),
                      Text(tr('انځورونه دلته', 'عکس‌ها اینجا', 'Your photos here'),
                        textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: selectedPhotos.map((photo) => Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(File(photo.path), width: 66, height: 66, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: 0, right: 0,
                        child: InkWell(
                          onTap: () => refreshDialog(() => selectedPhotos.remove(photo)),
                          child: Container(
                            decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close, size: 18, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  )).toList(),
                ),
            ],
          );

          final formPanel = Expanded(
            flex: 3,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(right: 6, left: 6, top: 4),
                child: formFields(),
              ),
            ),
          );
          final photosPanel = Expanded(
            flex: 2,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(left: 6, right: 6, top: 4),
                child: photoPanel(),
              ),
            ),
          );

          return AlertDialog(
            title: Text(tr('نوی اعلان خپور کړئ', 'ثبت آگهی جدید', 'Create a listing')),
            content: SizedBox(
              width: 760,
              height: 440,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                textDirection: isEnglish ? TextDirection.ltr : TextDirection.rtl,
                children: isEnglish
                    ? [photosPanel, formPanel]
                    : [formPanel, photosPanel],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(tr('بېرته', 'بازگشت', 'Cancel')),
              ),
              FilledButton.icon(
                onPressed: () {
                  if (titleController.text.trim().isEmpty ||
                      priceController.text.trim().isEmpty ||
                      province == null || district == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(tr('ټول اړین ځایونه ډک کړئ', 'لطفاً همه موارد لازم را تکمیل کنید', 'Complete all required fields'))),
                    );
                    return;
                  }
                  setState(() {
                    ads.insert(0, AdItem(
                      id: DateTime.now().millisecondsSinceEpoch,
                      title: titleController.text.trim(),
                      price: priceController.text.trim(),
                      category: category,
                      province: province!,
                      district: district!,
                      photoPaths: selectedPhotos.map((x) => x.path).toList(),
                    ));
                    page = 0;
                  });
                  saveAds();
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(content: Text(tr(
                      'اعلان په همدې موبایل کې خوندي شو؛ د ټولو کاروونکو لپاره آنلاین خپرول لا نه دي نښلول شوي',
                      'آگهی در همین موبایل ذخیره شد؛ نشر آنلاین برای همه کاربران هنوز وصل نیست',
                      'Listing saved on this phone; publishing to all users is not connected yet',
                    ))),
                  );
                },
                icon: const Icon(Icons.publish),
                label: Text(tr('اعلان خپور کړئ', 'ثبت آگهی', 'Post listing')),
              ),
            ],
          );
        },
      ),
    );
  }

  void showAdDetails(AdItem ad) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ad.title, style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text('${ad.price} AFN',
                style: const TextStyle(fontSize: 20, color: Colors.green)),
            const SizedBox(height: 8),
            Text('${ad.category} • ${ad.province} • ${ad.district}'),
            const SizedBox(height: 18),
            const Text(
              'دا ازمایښتي اعلان دی. د تلیفون، WhatsApp او آنلاین اړیکو سیستم لا نه دی نښلول شوی.',
            ),
          ],
        ),
      ),
    );
  }

  Widget buildWelcomeBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF087A3D), Color(0xFF20A45A)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('افغان بازار ته ښه راغلاست!', 'به افغان بازار خوش آمدید!', 'Welcome to Afghan Bazaar!'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  tr('پېرل او پلورل اوس اسانه دي', 'خرید و فروش حالا آسان است', 'Buying and selling made easy'),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    tr('خپل اعلان وړیا خپور کړئ', 'آگهی خود را رایگان نشر کنید', 'Post an ad for free'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.storefront_rounded, color: Colors.white, size: 66),
        ],
      ),
    );
  }

  Widget buildSectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded, size: 15, color: Colors.grey.shade500),
        ],
      ),
    );
  }

  Widget buildHome() {
    return Column(
      children: [
        buildWelcomeBanner(),
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (v) => setState(() => search = v),
            decoration: InputDecoration(
              hintText: tr('اعلان ولټوئ...', 'جستجوی اعلان...', 'Search listings...'),
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        buildSectionTitle(
          tr('مشهورې کټګورۍ', 'دسته‌بندی‌های پرطرفدار', 'Popular categories'),
          tr('خپله خوښه برخه وټاکئ', 'دسته‌بندی مورد نظر را انتخاب کنید', 'Choose a category'),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: categories.map((c) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(c),
                  selected: selectedCategory == c,
                  onSelected: (_) => setState(() => selectedCategory = c),
                ),
              );
            }).toList(),
          ),
        ),
        if (loadingLocations)
          const LinearProgressIndicator()
        else if (locationError.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(locationError, style: const TextStyle(color: Colors.red)),
          ),
        buildSectionTitle(
          tr('وروستي اعلانونه', 'آگهی‌های تازه', 'Latest listings'),
          tr('نوي توکي چې خلک یې پلوري', 'اجناس تازه برای فروش', 'Recently posted items'),
        ),
        Expanded(
          child: visibleAds.isEmpty
              ? Center(child: Text(tr('اعلان نشته', 'اعلانی نیست', 'No listings')))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: visibleAds.length,
                  itemBuilder: (context, index) {
                    final ad = visibleAds[index];
                    final saved = favorites.contains(ad.id);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: ad.photoPaths.isNotEmpty && File(ad.photoPaths.first).existsSync()
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.file(File(ad.photoPaths.first), width: 58, height: 58, fit: BoxFit.cover),
                              )
                            : const CircleAvatar(
                                backgroundColor: Color(0xFFE2F2E5),
                                child: Icon(Icons.store, color: Colors.green),
                              ),
                        title: Text(ad.title,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${ad.price} AFN\n${ad.category} • ${ad.province} • ${ad.district}',
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: Icon(
                            saved ? Icons.favorite : Icons.favorite_border,
                            color: saved ? Colors.red : null,
                          ),
                          onPressed: () {
                            setState(() {
                              if (saved) {
                                favorites.remove(ad.id);
                              } else {
                                favorites.add(ad.id);
                              }
                            });
                            saveFavorites();
                          },
                        ),
                        onTap: () => showAdDetails(ad),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> showPhoneSignIn() async {
    final phoneController = TextEditingController();
    final codeController = TextEditingController();
    bool codeSent = false;
    bool busy = false;
    String message = '';
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(tr('د موبایل له لارې ننوتل', 'ورود با شماره موبایل', 'Sign in with phone')),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!codeSent)
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: tr('شمېره د هېواد له کوډ سره', 'شماره با کود کشور', 'Phone with country code'),
                      hintText: '+937XXXXXXXX',
                    ),
                  )
                else
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: tr('شپږ عددي SMS کوډ', 'کد شش رقمی پیامک', '6-digit SMS code'),
                    ),
                  ),
                if (message.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(message, style: const TextStyle(color: Colors.red)),
                  ),
                if (busy) const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: CircularProgressIndicator(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogContext),
              child: Text(tr('بندول', 'بستن', 'Close')),
            ),
            FilledButton(
              onPressed: busy ? null : () async {
                if (!codeSent) {
                  final phone = phoneController.text.trim();
                  if (!phone.startsWith('+') || phone.length < 9) {
                    refresh(() => message = tr('شمېره د هېواد له کوډ سره ولیکئ، لکه +93', 'شماره را با کود کشور بنویسید', 'Enter a valid number with country code'));
                    return;
                  }
                  refresh(() { busy = true; message = ''; });
                  try {
                    await FirebaseAuth.instance.verifyPhoneNumber(
                      phoneNumber: phone,
                      timeout: const Duration(seconds: 60),
                      verificationCompleted: (credential) async {
                        final result = await FirebaseAuth.instance.signInWithCredential(credential);
                        if (!mounted) return;
                        setState(() => currentUser = result.user);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      },
                      verificationFailed: (error) {
                        if (dialogContext.mounted) refresh(() { busy = false; message = error.message ?? error.code; });
                      },
                      codeSent: (id, token) {
                        verificationId = id;
                        if (dialogContext.mounted) refresh(() { busy = false; codeSent = true; message = tr('کوډ ولېږل شو', 'کد ارسال شد', 'Code sent'); });
                      },
                      codeAutoRetrievalTimeout: (id) { verificationId = id; },
                    );
                  } catch (error) {
                    refresh(() { busy = false; message = error.toString(); });
                  }
                } else {
                  final id = verificationId;
                  if (id == null || codeController.text.trim().length != 6) {
                    refresh(() => message = tr('سم شپږ عددي کوډ ولیکئ', 'کد شش رقمی درست را وارد کنید', 'Enter the 6-digit code'));
                    return;
                  }
                  refresh(() { busy = true; message = ''; });
                  try {
                    final credential = PhoneAuthProvider.credential(
                      verificationId: id,
                      smsCode: codeController.text.trim(),
                    );
                    final result = await FirebaseAuth.instance.signInWithCredential(credential);
                    if (!mounted) return;
                    setState(() => currentUser = result.user);
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  } on FirebaseAuthException catch (error) {
                    refresh(() { busy = false; message = error.message ?? error.code; });
                  }
                }
              },
              child: Text(codeSent ? tr('تایید', 'تأیید', 'Verify') : tr('کوډ ترلاسه کول', 'دریافت کد', 'Send code')),
            ),
          ],
        ),
      ),
    );
    phoneController.dispose();
    codeController.dispose();
  }

  Widget buildOtherPage() {
    if (page == 1) return buildHome();
    if (page == 2) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add_business, size: 65, color: Colors.green),
            const SizedBox(height: 12),
            Text(tr('خپل اعلان ثبت کړئ', 'اعلان خود را ثبت کنید', 'Post your listing')),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: addNewAd,
              icon: const Icon(Icons.add),
              label: Text(tr('نوی اعلان', 'اعلان جدید', 'New listing')),
            ),
          ],
        ),
      );
    }
    if (page == 3) {
      return Center(
        child: Text(tr(
          'پیغامونه به د آنلاین سیستم له نښلولو وروسته فعال شي',
          'پیام‌ها پس از اتصال سیستم آنلاین فعال می‌شوند',
          'Messages will work after the online system is connected',
        )),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(radius: 38, child: Icon(Icons.person, size: 42)),
          const SizedBox(height: 12),
          Text(tr('زما حساب', 'حساب من', 'My Account'),
              style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 16),
          const Text('Afghan Bazaar'),
          const SizedBox(height: 16),
          Text(currentUser == null
            ? tr('حساب ته د ننوتلو لپاره خپل موبایل تایید کړئ', 'برای ورود شماره موبایل خود را تأیید کنید', 'Verify your phone to sign in')
            : (currentUser!.phoneNumber ?? 'Afghan Bazaar')),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: currentUser == null ? showPhoneSignIn : () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) setState(() => currentUser = null);
            },
            icon: Icon(currentUser == null ? Icons.phone_android : Icons.logout),
            label: Text(currentUser == null
              ? tr('د موبایل تایید', 'تأیید موبایل', 'Verify phone')
              : tr('وتل', 'خروج', 'Sign out')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = language == 'en';
    return Directionality(
      textDirection: isEnglish ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          title: const Text('افغان بازار'),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.language),
              onSelected: (v) {
                setState(() => language = v);
                saveLanguage(v);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'ps', child: Text('پښتو')),
                PopupMenuItem(value: 'dr', child: Text('دری')),
                PopupMenuItem(value: 'en', child: Text('English')),
              ],
            ),
          ],
        ),
        body: page == 0 ? buildHome() : buildOtherPage(),
        bottomNavigationBar: NavigationBar(
          selectedIndex: page,
          onDestinationSelected: (v) {
            setState(() {
              page = v;
              if (v == 1) selectedCategory = 'ټول';
            });
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home),
              label: tr('کور', 'خانه', 'Home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.favorite),
              label: tr('خوښې', 'علاقه‌مندی‌ها', 'Saved'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.add_box),
              label: tr('اعلان', 'اعلان', 'Post'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.chat),
              label: tr('پیغامونه', 'پیام‌ها', 'Messages'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person),
              label: tr('حساب', 'حساب', 'Account'),
            ),
          ],
        ),
      ),
    );
  }
}
