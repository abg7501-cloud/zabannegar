import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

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
  final picker = ImagePicker();
  final List<File> images = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  Future<Directory> _imageDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final directory = Directory('${appDir.path}/tongue_photos');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<void> _loadImages() async {
    try {
      final directory = await _imageDirectory();
      final files = directory
          .listSync()
          .whereType<File>()
          .where((file) => file.path.toLowerCase().endsWith('.jpg'))
          .toList()
        ..sort((a, b) => b.path.compareTo(a.path));
      if (!mounted) return;
      setState(() {
        images
          ..clear()
          ..addAll(files);
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _takePhoto() => _capturePhoto(isFace: false);

  Future<void> _takeFacePhoto() => _capturePhoto(isFace: true);

  Future<void> _capturePhoto({required bool isFace}) async {
    try {
      final photo = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice:
            isFace ? CameraDevice.front : CameraDevice.rear,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (photo == null) return;

      final directory = await _imageDirectory();
      final prefix = isFace ? 'face' : 'tongue';
      final filename = '${prefix}_${DateTime.now().microsecondsSinceEpoch}.jpg';
      final saved = await File(photo.path).copy('${directory.path}/$filename');

      if (!mounted) return;
      setState(() {
        images.insert(0, saved);
        tab = 0;
      });
      // Open the explanation/review screen immediately after capture.
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => isFace
              ? FaceReviewPage(file: saved)
              : TongueReviewPage(file: saved),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isFace
            ? 'عکس چهره ذخیره شد؛ توضیحات آن از سوابق هم در دسترس است.'
            : 'عکس زبان ذخیره شد؛ توضیحات آن از سوابق هم در دسترس است.')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ثبت یا ذخیره تصویر انجام نشد.')),
        );
      }
    }
  }

  Future<void> _deleteImage(File file) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف تصویر؟'),
        content: const Text('این تصویر از حافظه برنامه پاک می‌شود.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await file.delete();
      await deleteReview(file);
      if (mounted) setState(() => images.remove(file));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حذف تصویر انجام نشد.')),
        );
      }
    }
  }

  Future<void> _deleteAllImages() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('پاک‌کردن همه تصاویر؟'),
        content: const Text('این کار همه تصاویر ذخیره‌شده در برنامه را حذف می‌کند و قابل بازگشت نیست.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('پاک‌کردن همه'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      for (final file in List<File>.from(images)) {
        if (await file.exists()) await file.delete();
        await deleteReview(file);
      }
      if (mounted) {
        setState(() => images.clear());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('همه تصاویر از دستگاه پاک شدند.')),
        );
      }
    } catch (_) {
      if (mounted) {
        await _loadImages();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('پاک‌کردن کامل تصاویر انجام نشد.')),
        );
      }
    }
  }

  void _openImage(File file) {
    final isFace = file.uri.pathSegments.last.startsWith('face_');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => isFace
            ? FaceReviewPage(file: file)
            : TongueReviewPage(file: file),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_dashboard(), _history(), _about()];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('زبان‌نگار',
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        body: SafeArea(child: pages[tab]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (value) => setState(() => tab = value),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'خانه',
            ),
            NavigationDestination(
              icon: Icon(Icons.photo_library_outlined),
              selectedIcon: Icon(Icons.photo_library),
              label: 'سوابق',
            ),
            NavigationDestination(
              icon: Icon(Icons.info_outline),
              selectedIcon: Icon(Icons.info),
              label: 'درباره',
            ),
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
                Text('ثبت منظم تصاویر',
                    style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF173B3A))),
                SizedBox(height: 8),
                Text(
                    'در نور یکنواخت عکس بگیرید تا بتوانید ظاهر تصاویر را در گذر زمان مقایسه کنید.'),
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
                  const Row(children: [
                    Icon(Icons.photo_camera_outlined),
                    SizedBox(width: 8),
                    Text('آخرین تصویر',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 17)),
                  ]),
                  const SizedBox(height: 12),
                  if (images.isEmpty)
                    const SizedBox(
                      height: 110,
                      child: Center(child: Text('هنوز تصویری ثبت نشده است.')),
                    )
                  else
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(images.first,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover),
                    ),
                  if (images.isNotEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: () => _openImage(images.first),
                          icon: const Icon(Icons.description_outlined),
                          label: const Text('توضیحات و تفسیر عکس'),
                        ),
                        TextButton(
                          onPressed: () => setState(() => tab = 1),
                          child: const Text('همه سوابق'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _takePhoto,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('عکس زبان'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _takeFacePhoto,
                  icon: const Icon(Icons.face_retouching_natural),
                  label: const Text('عکس چهره'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.lightbulb_outline),
              title: Text('راهنمای عکاسی'),
              subtitle: Text(
                  'نور یکنواخت، دوربین تمیز و فوکوس واضح به ثبت تصویر بهتر کمک می‌کند.'),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.health_and_safety_outlined),
              title: Text('یادآوری مهم'),
              subtitle: Text(
                  'این برنامه ابزار تشخیص پزشکی نیست. در صورت نگرانی درباره سلامت، با پزشک یا دندان‌پزشک مشورت کنید.'),
            ),
          ),
        ],
      );

  void _compareImages() {
    if (images.length < 2) return;
    int leftIndex = 0;
    int rightIndex = 1;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('مقایسه تصاویر'),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButton<int>(
                        isExpanded: true,
                        value: leftIndex,
                        items: List.generate(images.length, (i) =>
                          DropdownMenuItem(value: i, child: Text('تصویر ${i + 1}'))),
                        onChanged: (v) { if (v != null && v != rightIndex) refresh(() => leftIndex = v); },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<int>(
                        isExpanded: true,
                        value: rightIndex,
                        items: List.generate(images.length, (i) =>
                          DropdownMenuItem(value: i, child: Text('تصویر ${i + 1}'))),
                        onChanged: (v) { if (v != null && v != leftIndex) refresh(() => rightIndex = v); },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Image.file(images[leftIndex], height: 190, fit: BoxFit.contain)),
                    const SizedBox(width: 8),
                    Expanded(child: Image.file(images[rightIndex], height: 190, fit: BoxFit.contain)),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'این مقایسه فقط برای مشاهده تفاوت ظاهری تصاویر است و نتیجه پزشکی یا تشخیص بیماری ارائه نمی‌کند.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن')),
          ],
        ),
      ),
    );
  }

  Widget _history() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (images.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.collections_outlined, size: 52, color: Colors.teal),
              SizedBox(height: 12),
              Text('هنوز تصویری ثبت نشده است',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('تصاویر ثبت‌شده در این بخش نمایش داده می‌شوند.',
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              const Expanded(child: Text('گالری تصاویر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
              OutlinedButton.icon(
                onPressed: images.length < 2 ? null : _compareImages,
                icon: const Icon(Icons.compare_arrows),
                label: const Text('مقایسه دو عکس'),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'پاک‌کردن همه تصاویر',
                onPressed: _deleteAllImages,
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: images.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) {
        final file = images[index];
        return InkWell(
          onTap: () => _openImage(file),
          borderRadius: BorderRadius.circular(16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(file, fit: BoxFit.cover),
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _openImage(file),
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: const Text('توضیحات'),
                  ),
                ),
                Positioned(
                  left: 6,
                  top: 6,
                  child: IconButton.filledTonal(
                    tooltip: 'حذف',
                    onPressed: () => _deleteImage(file),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              ],
            ),
          ),
        );
      },
          ),
        ),
      ],
    );
  }

  Widget _about() => ListView(
        padding: EdgeInsets.all(22),
        children: [
          Text('درباره زبان‌نگار',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          Text(
              'زبان‌نگار نمونه‌ای برای ثبت، نگهداری و مشاهده تصاویر زبان است. قابلیت‌های تحلیل توصیفی تصویر و گزارش‌گیری در مراحل بعدی توسعه می‌یابند.'),
          SizedBox(height: 18),
          Text('حریم خصوصی',
              style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Text(
              'تصاویر در پوشه خصوصی برنامه روی همین دستگاه ذخیره می‌شوند و در این نسخه به سرور ارسال نمی‌شوند. با حذف برنامه ممکن است تصاویر نیز پاک شوند.'),
          SizedBox(height: 18),
          Text('محدودیت پزشکی',
              style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Text(
              'رنگ یا ظاهر زبان به‌تنهایی بیماری یا وضعیت اندام‌های داخلی را مشخص نمی‌کند. این برنامه تشخیص پزشکی ارائه نمی‌دهد.'),
        ],
      );
}




Future<Map<String, dynamic>?> loadReview(File image) async {
  final sidecar = File('${image.path}.review.json');
  if (!await sidecar.exists()) return null;
  try {
    final decoded = jsonDecode(await sidecar.readAsString());
    return decoded is Map<String, dynamic> ? decoded : null;
  } catch (_) {
    return null;
  }
}

Future<void> saveReview(File image, Map<String, dynamic> data) async {
  await File('${image.path}.review.json').writeAsString(jsonEncode(data), flush: true);
}

Future<void> deleteReview(File image) async {
  final sidecar = File('${image.path}.review.json');
  if (await sidecar.exists()) await sidecar.delete();
}

Future<String> analyzePhotoLighting(File file) async {
  final bytes = await file.readAsBytes();
  final codec = await ui.instantiateImageCodec(
    bytes,
    targetWidth: 96,
    targetHeight: 96,
  );
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (data == null) {
    image.dispose();
    codec.dispose();
    return 'امکان بررسی روشنایی این تصویر وجود ندارد.';
  }

  var total = 0.0;
  var dark = 0;
  var bright = 0;
  final count = data.lengthInBytes ~/ 4;
  for (var i = 0; i < data.lengthInBytes; i += 4) {
    final red = data.getUint8(i);
    final green = data.getUint8(i + 1);
    final blue = data.getUint8(i + 2);
    final luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue;
    total += luminance;
    if (luminance < 35) dark++;
    if (luminance > 225) bright++;
  }
  image.dispose();
  codec.dispose();

  final average = total / count;
  final darkPercent = dark * 100 / count;
  final brightPercent = bright * 100 / count;
  final notes = <String>[];
  if (average < 75 || darkPercent > 35) {
    notes.add('تصویر احتمالاً کم‌نور است؛ نور یکنواخت‌تری فراهم کنید.');
  } else if (average > 190 || brightPercent > 35) {
    notes.add('تصویر احتمالاً بیش‌ازحد روشن است؛ از نور مستقیم و شدید دوری کنید.');
  } else {
    notes.add('روشنایی کلی تصویر در محدوده میانه است.');
  }
  if (darkPercent > 25) notes.add('بخش قابل توجهی از تصویر تاریک است.');
  if (brightPercent > 25) notes.add('بخش قابل توجهی از تصویر بسیار روشن است.');
  notes.add('این سنجش فقط روشنایی کلی عکس را بررسی می‌کند، نه رنگ یا سلامت بافت.');
  return notes.join('\\n');
}

Widget photoLightingCard(File file) {
  return FutureBuilder<String>(
    future: analyzePhotoLighting(file),
    builder: (context, snapshot) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('بررسی خودکار نور عکس',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              if (snapshot.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator()
              else
                Text(snapshot.hasError
                    ? 'بررسی روشنایی انجام نشد.'
                    : snapshot.data ?? 'نتیجه‌ای در دسترس نیست.',
                    style: const TextStyle(height: 1.6)),
            ],
          ),
        ),
      );
    },
  );
}

class TongueReviewPage extends StatefulWidget {
  const TongueReviewPage({super.key, required this.file});
  final File file;

  @override
  State<TongueReviewPage> createState() => _TongueReviewPageState();
}

class _TongueReviewPageState extends State<TongueReviewPage> {
  String region = 'مرکز زبان';
  final Set<String> observations = {};
  bool reviewLoading = true;
  bool reviewSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSavedReview();
  }

  Future<void> _loadSavedReview() async {
    final saved = await loadReview(widget.file);
    if (!mounted) return;
    setState(() {
      final savedRegion = saved?['region'];
      if (savedRegion is String && regions.contains(savedRegion)) region = savedRegion;
      final values = saved?['observations'];
      if (values is List) observations.addAll(values.whereType<String>());
      reviewLoading = false;
    });
  }

  Future<void> _saveReview() async {
    setState(() => reviewSaving = true);
    try {
      await saveReview(widget.file, {
        'type': 'tongue',
        'savedAt': DateTime.now().toIso8601String(),
        'region': region,
        'observations': observations.toList(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('یادداشت بررسی این عکس ذخیره شد.')),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ذخیره یادداشت انجام نشد.')),
      );
    } finally {
      if (mounted) setState(() => reviewSaving = false);
    }
  }

  static const regions = [
    'نوک زبان',
    'سمت راست',
    'مرکز زبان',
    'سمت چپ',
    'عقب زبان',
    'زیر زبان',
  ];

  static const features = [
    'پوشش سفید قابل مشاهده',
    'قرمزی قابل مشاهده',
    'ترک یا شیار',
    'ناحیه صاف یا براق',
    'زخم یا لکه',
    'موردی مشاهده نمی‌کنم',
  ];

  String get regionNote {
    switch (region) {
      case 'نوک زبان':
        return 'این قسمت را از نظر رنگ، زخم یا تغییر ظاهری بررسی کنید.';
      case 'سمت راست':
      case 'سمت چپ':
        return 'دو طرف زبان را با نور یکسان و بدون فشار بررسی کنید.';
      case 'عقب زبان':
        return 'دیدن این ناحیه دشوار است؛ برای عکس واضح به زبان فشار نیاورید.';
      case 'زیر زبان':
        return 'این ناحیه را فقط در صورت مشاهده آسان و بدون ایجاد ناراحتی بررسی کنید.';
      default:
        return 'سطح مرکزی را از نظر پوشش، رنگ و بافت قابل مشاهده بررسی کنید.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('بررسی تصویر زبان')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.file(widget.file, height: 250, fit: BoxFit.contain),
            ),
            const SizedBox(height: 12),
            photoLightingCard(widget.file),
            if (reviewLoading) const LinearProgressIndicator(),
            const SizedBox(height: 18),
            const Text('۱. انتخاب ناحیه',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.65,
              children: regions.map((item) => ChoiceChip(
                label: Center(
                  child: Text(item, textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12)),
                ),
                selected: region == item,
                onSelected: (_) => setState(() => region = item),
              )).toList(),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(regionNote),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              color: const Color(0xFFEAF1EE),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.auto_awesome_outlined),
                      SizedBox(width: 8),
                      Text('توضیحات و تفسیر عکس',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ]),
                    const SizedBox(height: 8),
                    Text(observations.isEmpty
                        ? 'برای نمایش توضیح ثبت‌شده، ویژگی‌هایی را که واقعاً در عکس می‌بینید در بخش پایین انتخاب کنید. این برنامه در حال حاضر تشخیص خودکار بیماری یا بافت انجام نمی‌دهد.'
                        : 'در ناحیه «$region» این موارد را ثبت کرده‌اید: ${observations.join('، ')}. این‌ها توصیف‌های ظاهری انتخاب‌شده توسط شما هستند و به‌تنهایی نشانه قطعی بیماری نیستند.'),
                    const SizedBox(height: 12),
                    const Divider(),
                    const Text('درباره مزاج',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    const Text('مزاج شخصی از روی عکس زبان قابل تعیین یا تأیید علمی نیست. اگر مایل باشید، برنامه می‌تواند مفاهیم مزاج در طب سنتی را جداگانه و صرفاً آموزشی توضیح دهد؛ این بخش تشخیص شما نخواهد بود.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text('۲. ویژگی‌های قابل مشاهده',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Text('فقط مواردی را انتخاب کنید که واقعاً در عکس می‌بینید.'),
            const SizedBox(height: 8),
            ...features.map((item) => CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item),
              value: observations.contains(item),
              onChanged: (value) => setState(() {
                if (value == true) {
                  observations.add(item);
                } else {
                  observations.remove(item);
                }
              }),
            )),
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFFEAF1EE),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'یادداشت این ناحیه: $region\n'
                  'موارد انتخاب‌شده: ${observations.isEmpty ? 'هنوز موردی انتخاب نشده' : observations.join('، ')}',
                  style: const TextStyle(height: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'این بخش ثبت و خودارزیابی ظاهری است، نه تحلیل خودکار هوش مصنوعی. '
                  'از ظاهر یک ناحیه زبان نمی‌توان بیماری اندام داخلی، مزاج یا تشخیص پزشکی را تعیین کرد. '
                  'اگر زخم، لکه یا تغییر پایدار دارید، با پزشک یا دندان‌پزشک مشورت کنید.',
                  style: TextStyle(height: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: reviewLoading || reviewSaving ? null : _saveReview,
              icon: reviewSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: Text(reviewSaving ? 'در حال ذخیره...' : 'ذخیره یادداشت این عکس'),
            ),
          ],
        ),
      ),
    );
  }
}


class FaceReviewPage extends StatefulWidget {
  const FaceReviewPage({super.key, required this.file});
  final File file;

  @override
  State<FaceReviewPage> createState() => _FaceReviewPageState();
}

class _FaceReviewPageState extends State<FaceReviewPage> {
  final Set<String> selected = {};
  bool reviewLoading = true;
  bool reviewSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSavedReview();
  }

  Future<void> _loadSavedReview() async {
    final saved = await loadReview(widget.file);
    if (!mounted) return;
    setState(() {
      final values = saved?['observations'];
      if (values is List) selected.addAll(values.whereType<String>());
      reviewLoading = false;
    });
  }

  Future<void> _saveReview() async {
    setState(() => reviewSaving = true);
    try {
      await saveReview(widget.file, {
        'type': 'face',
        'savedAt': DateTime.now().toIso8601String(),
        'observations': selected.toList(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('چک‌لیست کیفیت این عکس ذخیره شد.')),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ذخیره یادداشت انجام نشد.')),
      );
    } finally {
      if (mounted) setState(() => reviewSaving = false);
    }
  }

  static const items = [
    'نور عکس یکنواخت است',
    'چهره در مرکز تصویر قرار دارد',
    'تصویر واضح و بدون تاری است',
    'سایه شدید روی صورت وجود ندارد',
    'مانع یا پوششی جلوی بخش زیادی از صورت نیست',
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('بررسی عکس چهره')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.file(widget.file, height: 280, fit: BoxFit.contain),
            ),
            const SizedBox(height: 12),
            photoLightingCard(widget.file),
            if (reviewLoading) const LinearProgressIndicator(),
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFFEAF1EE),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.auto_awesome_outlined),
                      SizedBox(width: 8),
                      Text('توضیحات عکس چهره',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ]),
                    const SizedBox(height: 8),
                    Text(selected.isEmpty
                        ? 'چک‌لیست پایین را تکمیل کنید تا خلاصه کیفیت ثبت عکس نمایش داده شود.'
                        : 'طبق چک‌لیست شما، این موارد درباره کیفیت عکس تأیید شده‌اند: ${selected.join('، ')}. این نتیجه فقط درباره شرایط ثبت تصویر است.'),
                    const SizedBox(height: 8),
                    const Text('از روی چهره نمی‌توان مزاج، بیماری، شخصیت یا احساسات فرد را تعیین کرد.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text('کیفیت و شرایط ثبت عکس',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Text('مواردی را که در تصویر برقرار است علامت بزنید.'),
            const SizedBox(height: 8),
            ...items.map((item) => CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item),
              value: selected.contains(item),
              onChanged: (value) => setState(() {
                if (value == true) {
                  selected.add(item);
                } else {
                  selected.remove(item);
                }
              }),
            )),
            Card(
              color: const Color(0xFFEAF1EE),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'موارد تأییدشده: ${selected.isEmpty ? 'هنوز موردی انتخاب نشده' : selected.join('، ')}',
                  style: const TextStyle(height: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'این بخش فقط برای بررسی کیفیت عکس است. از چهره نمی‌توان مزاج، بیماری، شخصیت یا احساسات پنهان را به‌طور معتبر تشخیص داد. عکس چهره اطلاعات شخصی حساسی است؛ آن را فقط با رضایت صاحب تصویر ثبت و نگهداری کنید.',
                  style: TextStyle(height: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: reviewLoading || reviewSaving ? null : _saveReview,
              icon: reviewSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: Text(reviewSaving ? 'در حال ذخیره...' : 'ذخیره چک‌لیست این عکس'),
            ),
          ],
        ),
      ),
    );
  }
}
