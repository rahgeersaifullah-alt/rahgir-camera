import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

const navy = Color(0xFF0A1128);
const panel = Color(0xFF111C3D);
const blue = Color(0xFF2E7BFF);
const gold = Color(0xFFFFC107);

late List<CameraDescription> cams;
late Directory store;
final ValueNotifier<int> galleryTick = ValueNotifier(0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cams = await availableCameras();
  final docs = await getApplicationDocumentsDirectory();
  store = Directory('${docs.path}/rahgeer');
  await store.create(recursive: true);
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Rahgeer Camera',
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: navy,
      colorScheme: const ColorScheme.dark(primary: blue, secondary: gold),
    ),
    home: const Shell(),
  ));
}

// ---------- फ़िल्टर सिस्टम (नया फ़िल्टर जोड़ना = नीचे एक लाइन) ----------
class FDef {
  final String name, cat;
  final double b, c, s, w, t, f; // चमक, कंट्रास्ट, सैचुरेशन, गर्मी, टिंट, फ़ेड
  const FDef(this.name, this.cat,
      {this.b = 0, this.c = 1, this.s = 1, this.w = 0, this.t = 0, this.f = 0});
}

const List<FDef> allFilters = [
  FDef('Original', 'All'),
  FDef('Soft Skin', 'Beauty', b: .05, c: .95, s: 1.05, w: .1),
  FDef('Rosy', 'Beauty', b: .04, s: 1.1, w: .25, t: -.1),
  FDef('Porcelain', 'Beauty', b: .08, c: .92, s: .9, w: -.05),
  FDef('Glow', 'Beauty', b: .1, c: .9, s: 1.1, w: .15),
  FDef('Natural', 'Natural', b: .02, s: 1.05),
  FDef('Fresh', 'Natural', b: .04, c: 1.05, s: 1.15, w: -.05),
  FDef('Clear', 'Natural', c: 1.1, s: 1.1),
  FDef('Portrait', 'Portrait', c: 1.08, s: 1.05, w: .1),
  FDef('Studio', 'Portrait', b: .03, c: 1.15, s: .95),
  FDef('Crisp', 'Portrait', c: 1.2, s: 1.1),
  FDef('Cine Teal', 'Cinematic', c: 1.2, s: 1.1, w: -.3, t: -.1, f: .05),
  FDef('Cine Warm', 'Cinematic', c: 1.15, s: .95, w: .3, f: .08),
  FDef('Drama', 'Cinematic', b: -.04, c: 1.35, s: .85),
  FDef('Vintage', 'Vintage', c: .9, s: .7, w: .3, f: .15),
  FDef('Old Photo', 'Vintage', c: .85, s: .4, w: .45, f: .2),
  FDef('Faded', 'Vintage', c: .8, s: .8, f: .25),
  FDef('Retro', 'Retro', c: 1.1, s: .9, w: .35, t: .1, f: .1),
  FDef('70s', 'Retro', s: 1.2, w: .4, t: .15),
  FDef('Polaroid', 'Retro', b: .05, c: .9, s: 1.1, w: .2, f: .12),
  FDef('Kodak', 'Film', c: 1.1, s: 1.2, w: .2, f: .05),
  FDef('Fuji', 'Film', c: 1.05, s: 1.1, w: -.1, t: .12, f: .06),
  FDef('Matte', 'Film', c: .85, s: .9, f: .2),
  FDef('Romance', 'Romantic', b: .05, s: 1.1, w: .15, t: -.15),
  FDef('Blush', 'Romantic', b: .06, s: 1.05, w: .1, t: -.1),
  FDef('Warm', 'Warm', w: .35),
  FDef('Cozy', 'Warm', b: .03, s: 1.05, w: .5),
  FDef('Amber', 'Warm', c: 1.05, w: .6),
  FDef('Cool', 'Cool', w: -.35),
  FDef('Ice', 'Cool', b: .03, s: .9, w: -.55),
  FDef('Moody Blue', 'Cool', b: -.04, c: 1.15, w: -.4),
  FDef('Sunset', 'Sunset', c: 1.1, s: 1.3, w: .6, t: .15),
  FDef('Dusk', 'Sunset', b: -.05, s: 1.1, w: .4, t: .25),
  FDef('Golden Hour', 'Golden Hour', b: .04, c: 1.05, s: 1.25, w: .55),
  FDef('Honey', 'Golden Hour', s: 1.15, w: .45, f: .05),
  FDef('Night', 'Night', b: -.1, c: 1.2, s: .9, w: -.3),
  FDef('Neon Night', 'Night', b: -.06, c: 1.3, s: 1.5, w: -.2, t: .2),
  FDef('Wedding', 'Wedding', b: .08, c: .9, s: .9, w: .1, f: .05),
  FDef('Fashion', 'Fashion', b: .02, c: 1.2, s: .85),
  FDef('Artistic', 'Artistic', c: 1.3, s: 1.4, t: .1, f: .1),
  FDef('B&W', 'Black & White', s: 0),
  FDef('Noir', 'Black & White', b: -.05, c: 1.4, s: 0),
  FDef('Silver', 'Black & White', b: .05, c: .9, s: 0, f: .1),
  FDef('Dreamy', 'Dreamy', b: .08, c: .85, s: 1.1, w: .1, f: .1),
  FDef('Soft Glow', 'Soft Glow', b: .1, c: .88, s: 1.05, w: .08, f: .06),
  FDef('Vivid', 'Colorful', c: 1.1, s: 1.5),
  FDef('Pop', 'Colorful', c: 1.15, s: 1.8),
  FDef('Candy', 'Colorful', b: .05, s: 1.4, t: -.15),
  FDef('Travel', 'Travel', c: 1.1, s: 1.2, w: .1),
  FDef('Forest', 'Nature', c: 1.1, s: 1.25, w: -.1, t: .2),
  FDef('Insta', 'Social Media', c: 1.1, s: 1.2, w: .15, f: .05),
  FDef('Trendy', 'Social Media', b: .04, c: 1.05, s: 1.3, w: .1),
];

List<double> buildMatrix(FDef d, double k, [double bAdd = 0, double wAdd = 0]) {
  final b = d.b * k + bAdd;
  final c = 1 + (d.c - 1) * k;
  final s = 1 + (d.s - 1) * k;
  final w = d.w * k + wAdd;
  final t = d.t * k;
  final f = d.f * k;
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final sc = c * (1 - f);
  final base = (128 * (1 - c) + b * 255) * (1 - f) + f * 30;
  return [
    sc * (lr * (1 - s) + s), sc * lg * (1 - s), sc * lb * (1 - s), 0, base + w * 30,
    sc * lr * (1 - s), sc * (lg * (1 - s) + s), sc * lb * (1 - s), 0, base + t * 30,
    sc * lr * (1 - s), sc * lg * (1 - s), sc * (lb * (1 - s) + s), 0, base - w * 30,
    0, 0, 0, 1, 0,
  ];
}

// ---------- साझा स्टेट ----------
class AppState extends ChangeNotifier {
  String filter = 'Original';
  double intensity = 1;
  String preset = 'Custom';
  final Map<String, double> beauty = {'smooth': 0, 'bright': 0, 'tone': 0, 'glow': 0};
  final Map<String, bool> on = {'smooth': true, 'bright': true, 'tone': true, 'glow': true};
  final Set<String> fav = {};
  final List<String> recent = [];
  bool grid = false, square = false, stamp = false, burst = false, lite = false;
  int timer = 0;
  ResolutionPreset res = ResolutionPreset.max;

  void ping() => notifyListeners();
  FDef get def => allFilters.firstWhere((e) => e.name == filter);
  double bv(String k) => on[k]! ? beauty[k]! / 100 : 0.0;
  bool get beautyOn => ['smooth', 'bright', 'tone', 'glow'].any((k) => bv(k) > 0);
  bool get needsProcessing =>
      filter != 'Original' || square || stamp || beautyOn;
  List<double> previewMatrix() =>
      buildMatrix(def, intensity, bv('bright') * 0.06, bv('tone') * 0.15);

  void pick(String n) {
    filter = n;
    if (n != 'Original') {
      recent.remove(n);
      recent.insert(0, n);
      if (recent.length > 8) recent.removeLast();
    }
    notifyListeners();
  }

  void toggleFav(String n) {
    if (fav.contains(n)) {
      fav.remove(n);
    } else {
      fav.add(n);
    }
    notifyListeners();
  }

  void setPreset(String n, List<double> v) {
    preset = n;
    final keys = ['smooth', 'bright', 'tone', 'glow'];
    for (int i = 0; i < 4; i++) {
      beauty[keys[i]] = v[i];
      on[keys[i]] = true;
    }
    notifyListeners();
  }

  Map<String, dynamic> job(String path) => {
        'path': path,
        'matrix': buildMatrix(def, intensity),
        'smooth': bv('smooth'),
        'bright': bv('bright'),
        'tone': bv('tone'),
        'glow': bv('glow'),
        'square': square,
        'stamp': stamp,
        'text': stampText(),
        'lite': lite,
      };
}

final app = AppState();

String stampText() {
  final d = DateTime.now();
  final m = d.minute.toString().padLeft(2, '0');
  return '${d.day}/${d.month}/${d.year}  ${d.hour}:$m';
}

List<File> galleryFiles() {
  final l = store.listSync().whereType<File>().toList();
  l.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  return l;
}

File? lastPhoto() {
  final l = galleryFiles().where((f) => f.path.endsWith('.jpg')).toList();
  return l.isEmpty ? null : l.first;
}

// ---------- फ़ोटो प्रोसेसिंग (अलग थ्रेड में) ----------
Uint8List processPhoto(Map<String, dynamic> a) {
  var im = img.decodeImage(File(a['path'] as String).readAsBytesSync())!;
  im = img.bakeOrientation(im);
  if (a['lite'] == true) {
    const cap = 1600;
    if (math.max(im.width, im.height) > cap) {
      im = im.width >= im.height
          ? img.copyResize(im, width: cap)
          : img.copyResize(im, height: cap);
    }
  }
  if (a['square'] == true) {
    final s = math.min(im.width, im.height);
    im = img.copyCrop(im,
        x: (im.width - s) ~/ 2, y: (im.height - s) ~/ 2, width: s, height: s);
  }
  final m = (a['matrix'] as List).cast<double>();
  final smooth = a['smooth'] as double;
  final bright = a['bright'] as double;
  final tone = a['tone'] as double;
  final glow = a['glow'] as double;

  img.Image? bl;
  if (smooth > 0 || glow > 0) {
    final small = img.copyResize(im, width: math.max(64, im.width ~/ 4));
    final blurred = img.gaussianBlur(small, radius: 4);
    bl = img.copyResize(blurred, width: im.width, height: im.height);
  }

  for (final p in im) {
    var r = p.r.toDouble(), g = p.g.toDouble(), b = p.b.toDouble();
    final skin = r > 95 && g > 40 && b > 20 && r > g && r > b && (r - g) > 15;
    if (skin) {
      if (smooth > 0 && bl != null) {
        final q = bl.getPixel(p.x, p.y);
        r += (q.r - r) * smooth * 0.8;
        g += (q.g - g) * smooth * 0.8;
        b += (q.b - b) * smooth * 0.8;
      }
      r += bright * 35;
      g += bright * 35;
      b += bright * 35;
      r += tone * 12;
      b -= tone * 12;
    }
    var nr = m[0] * r + m[1] * g + m[2] * b + m[4];
    var ng = m[5] * r + m[6] * g + m[7] * b + m[9];
    var nb = m[10] * r + m[11] * g + m[12] * b + m[14];
    if (glow > 0 && bl != null) {
      final q = bl.getPixel(p.x, p.y);
      nr += glow * 0.5 * (q.r * (255 - nr.clamp(0.0, 255.0)) / 255);
      ng += glow * 0.5 * (q.g * (255 - ng.clamp(0.0, 255.0)) / 255);
      nb += glow * 0.5 * (q.b * (255 - nb.clamp(0.0, 255.0)) / 255);
    }
    p.r = nr.clamp(0.0, 255.0);
    p.g = ng.clamp(0.0, 255.0);
    p.b = nb.clamp(0.0, 255.0);
  }

  if (a['stamp'] == true) {
    img.drawString(im, a['text'] as String,
        font: img.arial48,
        x: 30,
        y: im.height - 90,
        color: img.ColorRgb8(255, 200, 0));
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 95));
}

// ---------- मुख्य ढांचा: 5 सेक्शन ----------
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: tab, children: [
        CameraTab(openGallery: () => setState(() => tab = 3)),
        const BeautyTab(),
        const FiltersTab(),
        const GalleryTab(),
        const SettingsTab(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        backgroundColor: panel,
        indicatorColor: blue,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.camera_alt), label: 'Camera'),
          NavigationDestination(
              icon: Icon(Icons.face_retouching_natural), label: 'Beauty'),
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'Filters'),
          NavigationDestination(icon: Icon(Icons.photo_library), label: 'Gallery'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

// ---------- कैमरा ----------
class CameraTab extends StatefulWidget {
  final VoidCallback openGallery;
  const CameraTab({super.key, required this.openGallery});
  @override
  State<CameraTab> createState() => _CameraTabState();
}

class _CameraTabState extends State<CameraTab> with WidgetsBindingObserver {
  CameraController? c;
  int idx = 0;
  ResolutionPreset res = app.res;
  double zoom = 1, minZ = 1, maxZ = 1, baseZoom = 1;
  double exp = 0, minE = 0, maxE = 0;
  bool rec = false, video = false, busy = false;
  int count = 0;
  FlashMode flash = FlashMode.off;
  Offset? focusPt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.addListener(onApp);
    start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    app.removeListener(onApp);
    c?.dispose();
    super.dispose();
  }

  void onApp() {
    if (!mounted) return;
    if (app.res != res) {
      res = app.res;
      start();
    } else {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      final old = c;
      c = null;
      if (mounted) setState(() {});
      old?.dispose();
    } else if (state == AppLifecycleState.resumed && c == null) {
      start();
    }
  }

  Future<void> start() async {
    final old = c;
    c = null;
    if (mounted) setState(() {});
    await old?.dispose();
    final n = CameraController(cams[idx], res);
    try {
      await n.initialize();
      minZ = await n.getMinZoomLevel();
      maxZ = await n.getMaxZoomLevel();
      minE = await n.getMinExposureOffset();
      maxE = await n.getMaxExposureOffset();
      await n.setFlashMode(flash);
    } catch (e) {
      msg('Camera error: $e');
      return;
    }
    zoom = minZ;
    exp = 0;
    c = n;
    if (mounted) setState(() {});
  }

  void msg(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> saveShot(String path) async {
    final dst = '${store.path}/p_${DateTime.now().microsecondsSinceEpoch}.jpg';
    if (!app.needsProcessing) {
      await File(path).copy(dst);
    } else {
      final out = await compute(processPhoto, app.job(path));
      await File(dst).writeAsBytes(out);
    }
    await Gal.putImage(dst);
    galleryTick.value++;
  }

  Future<void> shoot() async {
    if (busy || c == null) return;
    busy = true;
    for (int i = app.timer; i > 0; i--) {
      setState(() => count = i);
      await Future.delayed(const Duration(seconds: 1));
    }
    setState(() => count = 0);
    try {
      final n = app.burst ? 5 : 1;
      if (app.needsProcessing) msg('प्रोसेस हो रही है, कुछ सेकंड रुकें...');
      for (int i = 0; i < n; i++) {
        final f = await c!.takePicture();
        await saveShot(f.path);
        if (n > 1) await Future.delayed(const Duration(milliseconds: 300));
      }
      msg(app.burst ? '5 फ़ोटो सेव हो गईं' : 'फ़ोटो सेव हो गई');
    } catch (e) {
      msg('Error: $e');
    }
    busy = false;
  }

  Future<void> toggleRec() async {
    try {
      if (rec) {
        final f = await c!.stopVideoRecording();
        setState(() => rec = false);
        final dst = '${store.path}/v_${DateTime.now().microsecondsSinceEpoch}.mp4';
        await File(f.path).copy(dst);
        await Gal.putVideo(dst);
        galleryTick.value++;
        msg('वीडियो सेव हो गई');
        if (!mounted) return;
        Navigator.push(
            context, MaterialPageRoute(builder: (_) => Player(path: dst)));
      } else {
        await c!.startVideoRecording();
        setState(() => rec = true);
      }
    } catch (e) {
      msg('Error: $e');
    }
  }

  void cycleFlash() {
    const m = [FlashMode.off, FlashMode.auto, FlashMode.always, FlashMode.torch];
    flash = m[(m.indexOf(flash) + 1) % m.length];
    c?.setFlashMode(flash);
    setState(() {});
  }

  IconData flashIcon() {
    switch (flash) {
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.torch:
        return Icons.highlight;
      default:
        return Icons.flash_off;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cc = c;
    if (cc == null || !cc.value.isInitialized) {
      return const ColoredBox(
          color: Colors.black,
          child: Center(child: CircularProgressIndicator()));
    }
    return ColoredBox(
      color: Colors.black,
      child: SafeArea(
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            IconButton(
                icon: Icon(flashIcon(), color: Colors.white),
                onPressed: cycleFlash),
            TextButton(
              onPressed: () {
                app.timer = app.timer == 0 ? 3 : (app.timer == 3 ? 10 : 0);
                app.ping();
              },
              child: Text(app.timer == 0 ? 'Timer: Off' : 'Timer: ${app.timer}s',
                  style: const TextStyle(color: Colors.white)),
            ),
            IconButton(
                icon: Icon(Icons.grid_on,
                    color: app.grid ? gold : Colors.white),
                onPressed: () {
                  app.grid = !app.grid;
                  app.ping();
                }),
            Text(app.filter, style: const TextStyle(color: gold)),
          ]),
          Expanded(
            child: LayoutBuilder(builder: (ctx, box) {
              return GestureDetector(
                onTapDown: (d) {
                  final p = Offset(d.localPosition.dx / box.maxWidth,
                      d.localPosition.dy / box.maxHeight);
                  cc.setFocusPoint(p);
                  cc.setExposurePoint(p);
                  setState(() => focusPt = d.localPosition);
                  Future.delayed(const Duration(seconds: 1), () {
                    if (mounted) setState(() => focusPt = null);
                  });
                },
                onScaleStart: (_) => baseZoom = zoom,
                onScaleUpdate: (d) {
                  if (d.pointerCount < 2) return;
                  final z = (baseZoom * d.scale).clamp(minZ, maxZ);
                  setState(() => zoom = z);
                  cc.setZoomLevel(z);
                },
                child: Stack(alignment: Alignment.center, children: [
                  ColorFiltered(
                    colorFilter: ColorFilter.matrix(app.previewMatrix()),
                    child: Center(child: CameraPreview(cc)),
                  ),
                  if (app.grid)
                    IgnorePointer(
                        child: CustomPaint(
                            size: Size(box.maxWidth, box.maxHeight),
                            painter: GridPainter())),
                  if (focusPt != null)
                    Positioned(
                      left: focusPt!.dx - 30,
                      top: focusPt!.dy - 30,
                      child: IgnorePointer(
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                              border: Border.all(color: gold, width: 2),
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                  if (count > 0)
                    Text('$count',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 96,
                            fontWeight: FontWeight.bold)),
                ]),
              );
            }),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            ...[0.5, 1.0, 2.0, 3.0, 5.0]
                .where((z) => z >= minZ - 0.01 && z <= maxZ + 0.01)
                .map((z) => TextButton(
                      onPressed: () {
                        setState(() => zoom = z);
                        cc.setZoomLevel(z);
                      },
                      child: Text('${z}x',
                          style: TextStyle(
                              color: (zoom - z).abs() < 0.15
                                  ? gold
                                  : Colors.white)),
                    )),
            Text('  ${zoom.toStringAsFixed(1)}x',
                style: const TextStyle(color: Colors.white54)),
          ]),
          Row(children: [
            const SizedBox(width: 12),
            const Icon(Icons.brightness_6, color: Colors.white),
            Expanded(
              child: Slider(
                value: exp.clamp(minE, maxE),
                min: minE,
                max: maxE > minE ? maxE : minE + 0.1,
                onChanged: (v) {
                  setState(() => exp = v);
                  cc.setExposureOffset(v);
                },
              ),
            ),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton(
                onPressed: rec ? null : () => setState(() => video = false),
                child: Text('PHOTO',
                    style: TextStyle(color: video ? Colors.white54 : gold))),
            TextButton(
                onPressed: rec ? null : () => setState(() => video = true),
                child: Text('VIDEO',
                    style: TextStyle(color: video ? gold : Colors.white54))),
          ]),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              GestureDetector(
                onTap: widget.openGallery,
                child: ValueListenableBuilder<int>(
                  valueListenable: galleryTick,
                  builder: (_, __, ___) {
                    final f = lastPhoto();
                    return Container(
                      width: 52,
                      height: 52,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                          border: Border.all(color: gold),
                          borderRadius: BorderRadius.circular(8)),
                      child: f == null
                          ? const Icon(Icons.photo_library, color: Colors.white)
                          : Image.file(f, fit: BoxFit.cover, cacheWidth: 120),
                    );
                  },
                ),
              ),
              GestureDetector(
                onTap: video ? toggleRec : shoot,
                child: Container(
                  width: 78,
                  height: 78,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4)),
                  child: Container(
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: video ? Colors.red : Colors.white),
                    child: rec
                        ? const Icon(Icons.stop, color: Colors.white)
                        : null,
                  ),
                ),
              ),
              IconButton(
                iconSize: 32,
                icon: const Icon(Icons.cameraswitch, color: Colors.white),
                onPressed: rec
                    ? null
                    : () {
                        idx = (idx + 1) % cams.length;
                        start();
                      },
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white54
      ..strokeWidth = 1;
    for (int i = 1; i < 3; i++) {
      canvas.drawLine(Offset(s.width * i / 3, 0), Offset(s.width * i / 3, s.height), p);
      canvas.drawLine(Offset(0, s.height * i / 3), Offset(s.width, s.height * i / 3), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ---------- ब्यूटी स्टूडियो ----------
class BeautyTab extends StatelessWidget {
  const BeautyTab({super.key});
  static const names = {
    'smooth': 'Skin Smoothness',
    'bright': 'Skin Brightness',
    'tone': 'Natural Skin Tone (गर्मी)',
    'glow': 'Soft Glow',
  };
  static const presets = {
    'Natural': [25.0, 10.0, 10.0, 10.0],
    'Soft': [40.0, 20.0, 15.0, 30.0],
    'Glamour': [60.0, 35.0, 25.0, 45.0],
    'Professional': [35.0, 15.0, 5.0, 15.0],
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          final f = lastPhoto();
          return ListView(padding: const EdgeInsets.all(12), children: [
            const Text('Beauty Studio',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (f != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: ColorFiltered(
                    colorFilter: ColorFilter.matrix(app.previewMatrix()),
                    child: Image.file(f, fit: BoxFit.cover, cacheWidth: 600),
                  ),
                ),
              )
            else
              Container(
                height: 90,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: panel, borderRadius: BorderRadius.circular(12)),
                child: const Text('पहले कैमरा से एक फ़ोटो खींचिए, फिर यहां प्रीव्यू दिखेगा'),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                  'प्रीव्यू अंदाज़ा है। असली असर सेव होने वाली फ़ोटो में त्वचा के रंग वाले हिस्सों पर लगता है।',
                  style: TextStyle(fontSize: 12, color: Colors.white54)),
            ),
            Wrap(spacing: 6, children: [
              ...presets.entries.map((e) => ChoiceChip(
                    label: Text(e.key),
                    selected: app.preset == e.key,
                    onSelected: (_) => app.setPreset(e.key, e.value),
                  )),
              ChoiceChip(
                  label: const Text('Custom'),
                  selected: app.preset == 'Custom',
                  onSelected: (_) {
                    app.preset = 'Custom';
                    app.ping();
                  }),
            ]),
            ...names.entries.map((e) {
              final k = e.key;
              return Row(children: [
                Switch(
                    value: app.on[k]!,
                    onChanged: (v) {
                      app.on[k] = v;
                      app.ping();
                    }),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.value),
                        Slider(
                          value: app.beauty[k]!,
                          min: 0,
                          max: 100,
                          divisions: 100,
                          onChanged: (v) {
                            app.beauty[k] = v;
                            app.preset = 'Custom';
                            app.ping();
                          },
                        ),
                      ]),
                ),
                SizedBox(
                    width: 34,
                    child: Text('${app.beauty[k]!.round()}',
                        style: const TextStyle(color: gold))),
              ]);
            }),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Reset'),
                onPressed: () => app.setPreset('Custom', [0, 0, 0, 0]),
              ),
            ),
            const Divider(),
            const Text(
                'ये चेहरा पहचानने (face detection) वाले अगले चरण में आएंगे। अभी इनके बटन जानबूझकर नहीं दिए, क्योंकि बटन बिना असर के नहीं रखने हैं:',
                style: TextStyle(fontSize: 12, color: Colors.white54)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              'Blemish/Acne Removal',
              'Eye Brightening',
              'Teeth Whitening',
              'Face Slimming',
              'Lipstick/Makeup',
              'Hair Color',
              'Portrait Blur',
            ]
                .map((n) => Chip(
                    label: Text(n,
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 12)),
                    backgroundColor: panel))
                .toList()),
          ]);
        },
      ),
    );
  }
}

// ---------- फ़िल्टर ----------
class FiltersTab extends StatefulWidget {
  const FiltersTab({super.key});
  @override
  State<FiltersTab> createState() => _FiltersTabState();
}

class _FiltersTabState extends State<FiltersTab> {
  String cat = 'All';

  Widget sample() {
    final f = lastPhoto();
    if (f != null) return Image.file(f, fit: BoxFit.cover, cacheWidth: 200);
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE57373), Color(0xFFFFD54F), Color(0xFF64B5F6), Color(0xFF81C784)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          final cats = <String>[
            'All',
            '★ Favorites',
            'Recent',
            ...allFilters.map((e) => e.cat).where((e) => e != 'All').toSet(),
          ];
          List<FDef> list;
          if (cat == 'All') {
            list = allFilters;
          } else if (cat == '★ Favorites') {
            list = allFilters.where((e) => app.fav.contains(e.name)).toList();
          } else if (cat == 'Recent') {
            list = app.recent
                .map((n) => allFilters.firstWhere((e) => e.name == n))
                .toList();
          } else {
            list = allFilters.where((e) => e.cat == cat).toList();
          }
          return Column(children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Filters',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: cats
                    .map((k) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(k),
                            selected: cat == k,
                            onSelected: (_) => setState(() => cat = k),
                          ),
                        ))
                    .toList(),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const Center(
                      child: Text('यहां अभी कुछ नहीं। फ़िल्टर को देर तक दबाकर ★ लगाएं।'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.8),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final d = list[i];
                        final sel = app.filter == d.name;
                        return GestureDetector(
                          onTap: () => app.pick(d.name),
                          onLongPress: () => app.toggleFav(d.name),
                          child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: sel ? gold : Colors.transparent, width: 2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(children: [
                              Expanded(
                                child: Stack(fit: StackFit.expand, children: [
                                  ColorFiltered(
                                      colorFilter:
                                          ColorFilter.matrix(buildMatrix(d, 1)),
                                      child: sample()),
                                  if (app.fav.contains(d.name))
                                    const Positioned(
                                        top: 4,
                                        right: 4,
                                        child: Icon(Icons.star, color: gold, size: 18)),
                                ]),
                              ),
                              Container(
                                width: double.infinity,
                                color: panel,
                                padding: const EdgeInsets.all(4),
                                child: Text(d.name,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12)),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
            ),
            Row(children: [
              const SizedBox(width: 12),
              const Text('Intensity'),
              Expanded(
                child: Slider(
                  value: app.intensity,
                  onChanged: (v) {
                    app.intensity = v;
                    app.ping();
                  },
                ),
              ),
              SizedBox(
                  width: 40,
                  child: Text('${(app.intensity * 100).round()}',
                      style: const TextStyle(color: gold))),
            ]),
          ]);
        },
      ),
    );
  }
}

// ---------- गैलरी ----------
class GalleryTab extends StatelessWidget {
  const GalleryTab({super.key});
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ValueListenableBuilder<int>(
        valueListenable: galleryTick,
        builder: (ctx, _, __) {
          final files = galleryFiles();
          if (files.isEmpty) {
            return const Center(child: Text('अभी कोई फ़ोटो या वीडियो नहीं'));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(4),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, mainAxisSpacing: 4, crossAxisSpacing: 4),
            itemCount: files.length,
            itemBuilder: (_, i) {
              final f = files[i];
              final isV = f.path.endsWith('.mp4');
              return GestureDetector(
                onTap: () => Navigator.push(
                    ctx,
                    MaterialPageRoute(
                        builder: (_) =>
                            isV ? Player(path: f.path) : Viewer(file: f))),
                child: isV
                    ? Container(
                        color: panel,
                        child: const Icon(Icons.play_circle, size: 40))
                    : Image.file(f, fit: BoxFit.cover, cacheWidth: 300),
              );
            },
          );
        },
      ),
    );
  }
}

class Viewer extends StatelessWidget {
  final File file;
  const Viewer({super.key, required this.file});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
          icon: const Icon(Icons.info_outline),
          onPressed: () {
            final st = file.statSync();
            showDialog(
                context: context,
                builder: (_) => AlertDialog(
                      title: const Text('जानकारी'),
                      content: Text(
                          'आकार: ${(st.size / 1048576).toStringAsFixed(2)} MB\nतारीख़: ${st.modified}'),
                    ));
          },
        ),
        IconButton(
          icon: const Icon(Icons.delete),
          onPressed: () {
            file.deleteSync();
            galleryTick.value++;
            Navigator.pop(context);
          },
        ),
      ]),
      body: Center(child: InteractiveViewer(child: Image.file(file))),
    );
  }
}

// ---------- सेटिंग्स ----------
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          Widget sw(String t, bool v, void Function(bool) f) => SwitchListTile(
              title: Text(t),
              value: v,
              onChanged: (x) {
                f(x);
                app.ping();
              });
          return ListView(children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Settings',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              title: const Text('Resolution'),
              trailing: DropdownButton<ResolutionPreset>(
                value: app.res,
                items: ResolutionPreset.values
                    .map((r) => DropdownMenuItem(value: r, child: Text(r.name)))
                    .toList(),
                onChanged: (r) {
                  app.res = r!;
                  app.ping();
                },
              ),
            ),
            sw('Grid Lines', app.grid, (v) => app.grid = v),
            sw('फ़ोटो पर तारीख़ (Watermark)', app.stamp, (v) => app.stamp = v),
            sw('1:1 चौकोर क्रॉप', app.square, (v) => app.square = v),
            sw('Burst Mode (5 फ़ोटो)', app.burst, (v) => app.burst = v),
            sw('Lightweight Mode (कमज़ोर फ़ोन, तेज़ प्रोसेसिंग)', app.lite,
                (v) => app.lite = v),
            ListTile(
              title: const Text('Timer'),
              trailing: TextButton(
                child: Text(app.timer == 0 ? 'Off' : '${app.timer}s'),
                onPressed: () {
                  app.timer = app.timer == 0 ? 3 : (app.timer == 3 ? 10 : 0);
                  app.ping();
                },
              ),
            ),
            const Divider(),
            ListTile(title: Text('उपलब्ध कैमरे: ${cams.length}')),
            ...cams.map((e) => ListTile(
                dense: true,
                title: Text('${e.lensDirection.name} कैमरा, सेंसर ${e.sensorOrientation}°'))),
          ]);
        },
      ),
    );
  }
}

// ---------- वीडियो प्लेयर (स्पीड) ----------
class Player extends StatefulWidget {
  final String path;
  const Player({super.key, required this.path});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
  late VideoPlayerController v;
  double speed = 1;

  @override
  void initState() {
    super.initState();
    v = VideoPlayerController.file(File(widget.path))
      ..initialize().then((_) {
        v.setLooping(true);
        v.play();
        setState(() {});
      });
  }

  @override
  void dispose() {
    v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('वीडियो')),
      body: Column(children: [
        Expanded(
          child: v.value.isInitialized
              ? Center(
                  child: AspectRatio(
                      aspectRatio: v.value.aspectRatio, child: VideoPlayer(v)))
              : const Center(child: CircularProgressIndicator()),
        ),
        Wrap(
          spacing: 6,
          children: [0.25, 0.5, 1.0, 2.0, 4.0]
              .map((s) => ChoiceChip(
                    label: Text('${s}x'),
                    selected: speed == s,
                    onSelected: (_) {
                      setState(() => speed = s);
                      v.setPlaybackSpeed(s);
                    },
                  ))
              .toList(),
        ),
        IconButton(
          iconSize: 48,
          color: Colors.white,
          icon: Icon(v.value.isPlaying ? Icons.pause : Icons.play_arrow),
          onPressed: () {
            v.value.isPlaying ? v.pause() : v.play();
            setState(() {});
          },
        ),
      ]),
    );
  }
}
