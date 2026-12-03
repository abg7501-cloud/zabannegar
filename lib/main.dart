import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void main() => runApp(const ZabannegarApp());

class ZabannegarApp extends StatelessWidget {
  const ZabannegarApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF173B3A);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'زبان‌نگار',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: ink),
        scaffoldBackgroundColor: const Color(0xFFF5F7F5),
        fontFamily: 'Roboto',
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  File? latestImage;
  final picker = ImagePicker();

  Future<void> takePhoto() async {
    try {
      final photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (photo != null && mounted) {
        setState(() => latestImage = File(photo.path));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تصویر ثبت شد.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('دسترسی به دوربین ممکن نشد.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _dashboard(),
      _history(),
      _about(),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('زبان‌نگار', style: TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: false,
        ),
        body: SafeArea(child: pages[tab]),
        floatingActionButton: tab == 0
            ? FloatingActionButton.extended(
                onPressed: takePhoto,
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('ثبت تصویر'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (value) => setState(() => tab = value),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'خانه'),
            NavigationDestination(icon: Icon(Icons.photo_library_outlined), selectedIcon: Icon(Icons.photo_library), label: 'سوابق'),
            NavigationDestination(icon: Icon(Icons.info_outline), selectedIcon: Icon(Icons.info), label: 'درباره'),
          ],
        ),
      ),
    );
  }

  Widget _dashboard() => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFE4EFEB),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ثبت منظم تصاویر', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: Color(0xFF173B3A))),
                SizedBox(height: 8),
                Text('تصویر واضحی در نور مناسب ثبت کنید تا بتوانید تغییرات ظاهری را در گذر زمان مقایسه کنید.'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [Icon(Icons.camera_alt_outlined), SizedBox(width: 8), Text('آخرین تصویر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17))]),
                  const SizedBox(height: 12),
                  if (latestImage == null)
                    const SizedBox(
                      height: 110,
                      child: Center(child: Text('هنوز تصویری ثبت نشده است.')),
                    )
                  else
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(latestImage!, height: 220, width: double.infinity, fit: BoxFit.cover),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.lightbulb_outline),
              title: Text('راهنمای عکاسی'),
              subtitle: Text('نور یکنواخت، دوربین تمیز و فوکوس واضح به ثبت تصویر بهتر کمک می‌کند.'),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.health_and_safety_outlined),
              title: Text('یادآوری مهم'),
              subtitle: Text('این برنامه ابزار تشخیص پزشکی نیست. در صورت نگرانی درباره سلامت، با پزشک یا دندان‌پزشک مشورت کنید.'),
            ),
          ),
        ],
      );

  Widget _history() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.collections_outlined, size: 52, color: Colors.teal),
              const SizedBox(height: 12),
              const Text('سوابق تصاویر', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(latestImage == null ? 'پس از ثبت تصویر، آخرین تصویر در صفحه خانه نمایش داده می‌شود.' : 'آخرین تصویر در حال حاضر در صفحه خانه قابل مشاهده است.', textAlign: TextAlign.center),
            ],
          ),
        ),
      );

  Widget _about() => const Padding(
        padding: EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('درباره زبان‌نگار', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            Text('زبان‌نگار یک نمونه اولیه برای ثبت و مشاهده تصاویر زبان است. قابلیت‌های تحلیل تصویر، نقشه تعاملی و گزارش‌گیری در مراحل بعدی توسعه می‌یابند.'),
            SizedBox(height: 18),
            Text('حریم خصوصی', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('در این نسخه تصویر فقط در مسیر موقت دستگاه ثبت می‌شود و به سرور ارسال نمی‌شود. برای نگهداری بلندمدت باید فضای ذخیره‌سازی امن اضافه شود.'),
          ],
        ),
      );
}
