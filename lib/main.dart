
}
import 'package:flutter/material.dart';

void main() {
  runApp(const AfghanBazaar());
}

class AfghanBazaar extends StatelessWidget {
  const AfghanBazaar({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BazaarHome(),
    );
  }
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

  final List<Map<String, dynamic>> ads = [
    {'title': 'موټر خرڅلاو', 'price': '650,000 افغانۍ', 'city': 'کابل', 'icon': Icons.directions_car},
    {'title': 'د کور فرنیچر', 'price': '28,000 افغانۍ', 'city': 'خوست', 'icon': Icons.chair},
    {'title': 'موبایل خرڅلاو', 'price': '12,000 افغانۍ', 'city': 'کندهار', 'icon': Icons.phone_android},
  ];

  final List<Map<String, dynamic>> categories = [
    {'ps': 'موټر', 'dr': 'موتر', 'en': 'Vehicles', 'icon': Icons.directions_car},
    {'ps': 'کور او ځمکه', 'dr': 'خانه و زمین', 'en': 'Property', 'icon': Icons.home},
    {'ps': 'موبایل او برېښنايي وسایل', 'dr': 'موبایل و الکترونیک', 'en': 'Electronics', 'icon': Icons.phone_android},
    {'ps': 'فرنیچر', 'dr': 'اثاثیه', 'en': 'Furniture', 'icon': Icons.chair},
    {'ps': 'څاروي', 'dr': 'حیوانات', 'en': 'Livestock', 'icon': Icons.pets},
    {'ps': 'کرنه', 'dr': 'زراعت', 'en': 'Agriculture', 'icon': Icons.agriculture},
    {'ps': 'دندې', 'dr': 'وظایف', 'en': 'Jobs', 'icon': Icons.work},
    {'ps': 'خدمات', 'dr': 'خدمات', 'en': 'Services', 'icon': Icons.handyman},
  ];

  final Set<int> favorites = {};

  String tr(String ps, String dr, String en) {
    if (language == 'dr') return dr;
    if (language == 'en') return en;
    return ps;
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void addAd() {
    final title = TextEditingController();
    final price = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('نوی اعلان', 'اعلان جدید', 'New listing')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: InputDecoration(
                labelText: tr('د اعلان نوم', 'عنوان اعلان', 'Listing title'),
              ),
            ),
            TextField(
              controller: price,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('قیمت', 'قیمت', 'Price'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('بندول', 'بستن', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              if (title.text.trim().isNotEmpty) {
                setState(() {
                  ads.insert(0, {
                    'title': title.text,
                    'price': price.text.isEmpty ? 'قیمت وټاکئ' : price.text,
                    'city': 'افغانستان',
                    'icon': Icons.sell,
                  });
                  page = 0;
                });
                Navigator.pop(context);
                message(tr('اعلان په ازمایښتي ډول اضافه شو', 'اعلان به شکل آزمایشی اضافه شد', 'Demo listing added'));
              }
            },
            child: Text(tr('ثبتول', 'ثبت', 'Add')),
          ),
        ],
      ),
    );
  }

  Widget homePage() {
    final shownAds = ads.asMap().entries.where((entry) {
      return entry.value['title'].toString().toLowerCase().contains(search.toLowerCase());
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          tr('اصلي کټګورۍ', 'دسته‌بندی‌های اصلی', 'Main categories'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            childAspectRatio: 0.85,
          ),
          itemBuilder: (context, index) {
            final c = categories[index];
            return InkWell(
              onTap: () => message('${c[language] ?? c['ps']}'),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: Colors.green.shade50,
                    child: Icon(c['icon'], color: Colors.green.shade800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    c[language],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            );
          },
        ),
        const Divider(),
        Text(
          tr('نوي اعلانونه', 'اعلان‌های تازه', 'Latest listings'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...shownAds.map((entry) {
          final index = entry.key;
          final ad = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ad['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 7),
                        Text(ad['price'], style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                        Text(ad['city']),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              if (favorites.contains(index)) {
                                favorites.remove(index);
                              } else {
                                favorites.add(index);
                              }
                            });
                          },
                          icon: Icon(
                            favorites.contains(index) ? Icons.favorite : Icons.favorite_border,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 105,
                    height: 95,
                    color: Colors.green.shade50,
                    child: Icon(ad['icon'], size: 45, color: Colors.green),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget otherPage() {
    if (page == 1) {
      return ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.favorite, color: Colors.red),
            title: Text(tr('خوښ شوي اعلانونه', 'اعلان‌های مورد علاقه', 'Favorites')),
          ),
          ...favorites.map((i) => ListTile(
            title: Text(ads[i]['title']),
            subtitle: Text(ads[i]['price']),
          )),
        ],
      );
    }

    if (page == 2) {
      return Center(
        child: ElevatedButton.icon(
          onPressed: addAd,
          icon: const Icon(Icons.add),
          label: Text(tr('نوی اعلان ثبت کړه', 'ثبت اعلان جدید', 'Create listing')),
        ),
      );
    }

    if (page == 3) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble_outline, size: 55),
            Text(tr('تر اوسه پیغامونه نشته', 'هنوز پیامی نیست', 'No messages yet')),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(radius: 35, child: Icon(Icons.person, size: 40)),
          const SizedBox(height: 12),
          Text(tr('زما حساب', 'حساب من', 'My account'), style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 10),
          Text(tr('د حساب بشپړ سیستم به وروسته فعال شي', 'سیستم کامل حساب بعداً فعال می‌شود', 'Account registration will be added later')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: language == 'en' ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green.shade800,
          foregroundColor: Colors.white,
          title: Text(tr('افغان بازار', 'بازار افغان', 'Afghan Bazaar')),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.language),
              onSelected: (value) => setState(() => language = value),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'ps', child: Text('پښتو')),
                PopupMenuItem(value: 'dr', child: Text('دری')),
                PopupMenuItem(value: 'en', child: Text('English')),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.notifications_none),
              onPressed: () => message(tr('خبرتیاوې نشته', 'اعلانی وجود ندارد', 'No notifications')),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: TextField(
                onChanged: (value) => setState(() => search = value),
                decoration: InputDecoration(
                  hintText: tr('دلته لټون وکړئ...', 'اینجا جستجو کنید...', 'Search here...'),
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            Expanded(child: page == 0 ? homePage() : otherPage()),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: page,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: Colors.green.shade800,
          onTap: (index) {
            if (index == 2) {
              addAd();
            } else {
              setState(() => page = index);
            }
          },
          items: [
            BottomNavigationBarItem(icon: const Icon(Icons.home), label: tr('کور', 'خانه', 'Home')),
            BottomNavigationBarItem(icon: const Icon(Icons.favorite), label: tr('خوښ شوي', 'علاقه‌مندی‌ها', 'Saved')),
            BottomNavigationBarItem(icon: const Icon(Icons.add_circle), label: tr('اعلان', 'اعلان', 'Post')),
            BottomNavigationBarItem(icon: const Icon(Icons.message), label: tr('پیغامونه', 'پیام‌ها', 'Messages')),
            BottomNavigationBarItem(icon: const Icon(Icons.person), label: tr('حساب', 'حساب', 'Account')),
          ],
        ),
      ),
    );
  }
}
