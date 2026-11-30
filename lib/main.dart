import 'package:flutter/material.dart';

void main() => runApp(const AfghanBazaarApp());

class AfghanBazaarApp extends StatelessWidget {
  const AfghanBazaarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'افغان بازار',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16834A)),
        fontFamily: 'Roboto',
      ),
      home: const BazaarHome(),
    );
  }
}

class BazaarHome extends StatefulWidget {
  const BazaarHome({super.key});

  @override
  State<BazaarHome> createState() => _BazaarHomeState();
}

class _BazaarHomeState extends State<BazaarHome> {
  int selectedTab = 0;
  final searchController = TextEditingController();

  final categories = const [
    ('🚗', 'موټرونه'), ('🏠', 'کورونه'), ('📱', 'موبایلونه'),
    ('🛋️', 'فرنیچر'), ('🐄', 'څاروي'), ('🌾', 'کرنه'),
    ('🏍️', 'موټرسایکل'), ('🧰', 'خدمات'), ('👔', 'دندې'),
    ('🧱', 'ساختمان'), ('👕', 'کالي'), ('📦', 'نور توکي'),
  ];

  final listings = const [
    ('🚙', 'کرولا موټر، ښه حالت', 'کابل', '650,000'),
    ('🛋️', 'د کور ښکلی فرنیچر', 'خوست', '28,000'),
    ('📱', 'سامسونګ موبایل، ۲۵۶GB', 'هرات', '18,500'),
    ('🐑', 'اصلي پسونه د خرڅلاو لپاره', 'کندهار', '12,000'),
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7F5),
        appBar: AppBar(
          backgroundColor: const Color(0xFF16834A),
          foregroundColor: Colors.white,
          title: const Text('افغان بازار', style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              tooltip: 'ژبه',
              onPressed: () => showModalBottomSheet(
                context: context,
                builder: (_) => SafeArea(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ListTile(title: const Text('پښتو'), onTap: () => Navigator.pop(context)),
                    ListTile(title: const Text('دري'), onTap: () => Navigator.pop(context)),
                    ListTile(title: const Text('English'), onTap: () => Navigator.pop(context)),
                  ]),
                ),
              ),
              icon: const Icon(Icons.language),
            ),
            IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none)),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'په افغان بازار کې لټون...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 18),
            const Text('اصلي کټګورۍ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4, mainAxisSpacing: 9, crossAxisSpacing: 9, childAspectRatio: .95,
              ),
              itemBuilder: (context, i) => Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(categories[i].$1, style: const TextStyle(fontSize: 27)),
                  const SizedBox(height: 5),
                  Text(categories[i].$2, style: const TextStyle(fontSize: 11), textAlign: TextAlign.center),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            const Text('نوي اعلانونه', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...listings.map((item) => Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
              child: SizedBox(
                height: 112,
                child: Row(children: [
                  Container(
                    width: 112,
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: const Color(0xFFEAF3EC), borderRadius: BorderRadius.circular(10)),
                    child: Center(child: Text(item.$1, style: const TextStyle(fontSize: 43))),
                  ),
                  Expanded(child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(item.$2, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('📍 ${item.$3}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      Text('${item.$4} AFN', style: const TextStyle(color: Color(0xFF16834A), fontWeight: FontWeight.bold)),
                    ]),
                  )),
                  IconButton(onPressed: () {}, icon: const Icon(Icons.favorite_border, color: Colors.grey)),
                ]),
              ),
            )),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedTab,
          onDestinationSelected: (i) => setState(() => selectedTab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'کور'),
            NavigationDestination(icon: Icon(Icons.favorite_border), label: 'خوښي'),
            NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'اعلان'),
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'پیغامونه'),
            NavigationDestination(icon: Icon(Icons.person_outline), label: 'حساب'),
          ],
        ),
      ),
    );
  }
}
