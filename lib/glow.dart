import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'face.dart';
import 'fx.dart';
import 'looks.dart';
import 'lux.dart';
import 'main.dart';

// Decode and normalize an image for Glow's face-detection pipeline.
// The output is bounded to maxSide while preserving the original aspect ratio.
Uint8List normalizeBytes(Map<String, dynamic> args) {
  final bytes = args['bytes'] as Uint8List;
  final maxSide = (args['max'] as num?)?.toInt() ?? 960;
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Unsupported or corrupt image');
  }
  final longest = math.max(decoded.width, decoded.height);
  final normalized = longest > maxSide
      ? img.copyResize(
          decoded,
          width: (decoded.width * maxSide / longest).round().clamp(1, maxSide).toInt(),
          height: (decoded.height * maxSide / longest).round().clamp(1, maxSide).toInt(),
          interpolation: img.Interpolation.average,
        )
      : decoded;
  return Uint8List.fromList(img.encodeJpg(normalized, quality: 92));
}

double c01(double v) => v < 0 ? 0.0 : (v > 1 ? 1.0 : v);

// ---------- ایک Glow Look = رنگ + جلد + چہرے کا مکمل پیکج ----------
class GlowLook {
  final String name, look;
  final double amt;
  final Map<String, double> base, f;
  final int lip, sc;
  const GlowLook(this.name, this.look, this.amt, this.base, this.f,
      {this.lip = 0, this.sc = 0});
}

// base: 0-100 (smooth, bright, tone, glow, even, shadow)، f: 0-1 (چہرے کے ایفیکٹس)
// lip رنگ: 0 Red، 1 Pink، 2 Nude، 3 Plum، 4 Coral، 5 Berry
// sc آئی شیڈو: 0 Brown، 1 Pink، 2 Gold، 3 Smokey، 4 Blue
const List<GlowLook> glowDefs = [
  GlowLook('Natural Glow', 'Skin Glow', 0.55,
      {'smooth': 25.0, 'bright': 12.0, 'tone': 8.0, 'glow': 15.0, 'even': 30.0, 'shadow': 20.0},
      {'smooth': 0.35, 'dark': 0.35, 'eyeBright': 0.25, 'teeth': 0.15, 'lip': 0.2, 'blush': 0.15, 'brow': 0.15},
      lip: 2),
  GlowLook('Peach Glow', 'Peach Soft', 0.7,
      {'smooth': 30.0, 'bright': 14.0, 'tone': 14.0, 'glow': 20.0, 'even': 35.0, 'shadow': 20.0},
      {'smooth': 0.4, 'dark': 0.35, 'eyeBright': 0.25, 'blush': 0.35, 'lip': 0.3, 'brow': 0.2},
      lip: 4),
  GlowLook('Rose Soft', 'Rose Portrait', 0.65,
      {'smooth': 30.0, 'bright': 14.0, 'glow': 20.0, 'even': 35.0, 'shadow': 18.0},
      {'smooth': 0.4, 'blush': 0.4, 'lip': 0.4, 'eyeBright': 0.25, 'dark': 0.3, 'contour': 0.1},
      lip: 1),
  GlowLook('Korean Glass', 'Korean Soft', 0.8,
      {'smooth': 45.0, 'bright': 22.0, 'glow': 30.0, 'even': 45.0, 'shadow': 22.0},
      {'smooth': 0.55, 'dark': 0.4, 'eyeBright': 0.35, 'eyeBig': 0.15, 'slim': 0.15, 'lip': 0.3, 'blush': 0.3, 'teeth': 0.2},
      lip: 4),
  GlowLook('Clear Skin', 'Studio Clean', 0.6,
      {'smooth': 35.0, 'bright': 15.0, 'even': 45.0, 'shadow': 20.0},
      {'smooth': 0.5, 'dark': 0.45, 'teeth': 0.25, 'eyeBright': 0.3},
      lip: 2),
  GlowLook('Studio Pro', 'Studio Clean', 0.85,
      {'smooth': 22.0, 'bright': 8.0, 'even': 28.0, 'shadow': 18.0},
      {'smooth': 0.3, 'dark': 0.3, 'eyeBright': 0.3, 'brow': 0.25, 'contour': 0.25, 'lip': 0.2},
      lip: 2),
  GlowLook('Golden Glow', 'Golden Hour', 0.5,
      {'smooth': 28.0, 'bright': 12.0, 'tone': 12.0, 'glow': 25.0, 'even': 30.0, 'shadow': 18.0},
      {'smooth': 0.3, 'blush': 0.2, 'lip': 0.25, 'contour': 0.2, 'eyeBright': 0.2},
      lip: 4),
  GlowLook('Fair & Bright', 'Bright & Fresh', 0.7,
      {'smooth': 38.0, 'bright': 35.0, 'glow': 15.0, 'even': 40.0, 'shadow': 25.0},
      {'smooth': 0.45, 'dark': 0.4, 'teeth': 0.3, 'eyeBright': 0.3},
      lip: 2),
  GlowLook('Warm Tan Glow', 'Golden Skin', 0.65,
      {'smooth': 25.0, 'tone': 15.0, 'glow': 18.0, 'even': 30.0, 'shadow': 15.0},
      {'smooth': 0.3, 'contour': 0.35, 'blush': 0.2, 'lip': 0.3, 'eyeBright': 0.2, 'dark': 0.25},
      lip: 2),
  GlowLook('Soft Matte', 'Film Portrait', 0.55,
      {'smooth': 30.0, 'even': 30.0, 'shadow': 15.0},
      {'smooth': 0.4, 'lip': 0.45, 'brow': 0.3, 'contour': 0.2, 'dark': 0.3},
      lip: 3),
  GlowLook('Party Glam', 'Skin Glow', 0.6,
      {'smooth': 40.0, 'bright': 18.0, 'glow': 25.0, 'even': 40.0, 'shadow': 20.0},
      {'lip': 0.7, 'liner': 0.6, 'shadow': 0.5, 'blush': 0.35, 'contour': 0.4, 'brow': 0.4, 'eyeBright': 0.3, 'teeth': 0.25, 'smooth': 0.45},
      lip: 5, sc: 2),
  GlowLook('Bridal', 'Soft Beauty', 0.8,
      {'smooth': 45.0, 'bright': 20.0, 'glow': 30.0, 'even': 45.0, 'shadow': 22.0},
      {'lip': 0.6, 'blush': 0.45, 'liner': 0.5, 'shadow': 0.5, 'brow': 0.35, 'smooth': 0.5, 'dark': 0.4, 'teeth': 0.3, 'contour': 0.3},
      lip: 0, sc: 1),
  GlowLook('Doll Face', 'Pastel Dream', 0.6,
      {'smooth': 45.0, 'bright': 22.0, 'glow': 28.0, 'even': 40.0},
      {'smooth': 0.55, 'eyeBig': 0.3, 'slim': 0.2, 'lip': 0.4, 'blush': 0.45, 'eyeBright': 0.35, 'nose': 0.15, 'dark': 0.35},
      lip: 1),
  GlowLook('Cinema Portrait', 'Warm Cinema', 0.5,
      {'smooth': 22.0, 'even': 25.0, 'shadow': 15.0},
      {'smooth': 0.25, 'contour': 0.3, 'eyeBright': 0.25, 'brow': 0.2, 'dark': 0.25},
      lip: 2),
];

Map<String, dynamic> glowMap(GlowLook g, double k) {
  double b(String key) => c01((g.base[key] ?? 0.0) / 100 * k);
  return {
    'name': g.name,
    'look': g.look,
    'k': c01(g.amt * k),
    'smooth': b('smooth'),
    'bright': b('bright'),
    'tone': b('tone'),
    'glow': b('glow'),
    'even': b('even'),
    'shadow': b('shadow'),
    'p': {
      for (final key in faceKeys) key: c01((g.f[key] ?? 0.0) * k),
      'lipColor': g.lip,
      'eyeColor': 0,
      'shadowColor': g.sc,
      'blushColor': 0xFF7A9A,
    },
  };
}

// ---------- حالت ----------
final glowS = GlowState();

class GlowState extends ChangeNotifier {
  String name = '';
  double k = 1.0;
  bool get active => name.isNotEmpty;
  GlowLook? get cur {
    for (final g in glowDefs) {
      if (g.name == name) return g;
    }
    return null;
  }

  void ping() => notifyListeners();
}

void applyGlowState(GlowLook g, double k) {
  for (final key in bKeys) {
    app.beauty[key] = ((g.base[key] ?? 0.0) * k).clamp(0.0, 100.0).toDouble();
    app.on[key] = true;
  }
  app.preset = 'Custom';
  lux.beautyMaster = true;
  lux.bLevel = 1.0;
  for (final key in faceKeys) {
    face.v[key] = c01((g.f[key] ?? 0.0) * k);
  }
  face.lipColor = g.lip;
  face.shadowColor = g.sc;
  face.eyeColor = 0;
  fx.setColor('');
  look.amt = c01(g.amt * k);
  look.setName(g.look);
  app.ping();
  lux.ping();
  face.ping();
  glowS.ping();
}

void clearGlow() {
  glowS.name = '';
  face.reset();
  look.clear();
  app.setPreset('Natural', BeautyTab.presets['Natural']!);
  glowS.ping();
}

void selectGlow(String n) {
  if (n.isEmpty || n == 'Original') {
    clearGlow();
    return;
  }
  final g = glowDefs.firstWhere((e) => e.name == n);
  glowS.name = n;
  applyGlowState(g, glowS.k);
}

// ---------- پراسیسنگ (الگ تھریڈ میں چلتا ہے) ----------
Uint8List glowPipeline(String path, List faces, Map g) {
  final job = {
    ...baseJob(path),
    'smooth': g['smooth'],
    'bright': g['bright'],
    'tone': g['tone'],
    'glow': g['glow'],
    'even': g['even'],
    'shadow': g['shadow'],
    'auto': true,
    'cap': 0,
    'clean': 1,
  };
  var b = processPhoto(job);
  if (faces.isNotEmpty) {
    b = processFace({'bytes': b, 'faces': faces, 'p': g['p']});
  }
  final lk = g['look'] as String;
  if (lk.isNotEmpty) {
    b = lookBytes({'bytes': b, 'name': lk, 'k': g['k'], 'seed': 11});
  }
  return b;
}

Uint8List renderGlowOne(Map<String, dynamic> a) {
  final dir = Directory.systemTemp.createTempSync('go');
  final file = File('${dir.path}/s.jpg')
    ..writeAsBytesSync(a['bytes'] as Uint8List);
  try {
    return glowPipeline(file.path, a['faces'] as List, a['g'] as Map);
  } finally {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  }
}

List<Uint8List> renderGlowThumbs(Map<String, dynamic> a) {
  final bytes = a['bytes'] as Uint8List;
  final faces = a['faces'] as List;
  final dir = Directory.systemTemp.createTempSync('gt');
  final file = File('${dir.path}/s.jpg')..writeAsBytesSync(bytes);
  final out = <Uint8List>[];
  Uint8List thumb(Uint8List b) {
    final im = img.decodeImage(b)!;
    return Uint8List.fromList(img.encodeJpg(
        img.copyResize(im,
            width: 150, interpolation: img.Interpolation.average),
        quality: 85));
  }

  out.add(thumb(bytes));
  for (final raw in (a['looks'] as List)) {
    final g = raw as Map;
    out.add(thumb(glowPipeline(file.path, faces, g)));
  }
  try {
    dir.deleteSync(recursive: true);
  } catch (_) {}
  return out;
}

// ---------- چہرے کی شناخت ----------
Future<List> detectFaces(Uint8List jpg) async {
  final dir = await Directory.systemTemp.createTemp('gd');
  final file = File('${dir.path}/d.jpg');
  await file.writeAsBytes(jpg);
  List faces = [];
  final det = FaceDetector(
      options: FaceDetectorOptions(
          enableContours: true,
          enableLandmarks: true,
          performanceMode: FaceDetectorMode.accurate));
  try {
    final r = await det.processImage(InputImage.fromFilePath(file.path));
    faces = r.map(faceToMap).toList();
  } catch (_) {}
  try {
    await det.close();
  } catch (_) {}
  try {
    await dir.delete(recursive: true);
  } catch (_) {}
  return faces;
}

class _GC {
  String key = '';
  Uint8List? bytes;
  List faces = [];
}

final _gc = _GC();

Future<Uint8List> glowBase(File f, int maxSide) async {
  final key = '${f.path}|${f.lastModifiedSync().millisecondsSinceEpoch}|$maxSide';
  if (_gc.key == key && _gc.bytes != null) return _gc.bytes!;
  final b = await compute(
      normalizeBytes, {'bytes': await f.readAsBytes(), 'max': maxSide});
  final faces = await detectFaces(b);
  _gc.key = key;
  _gc.bytes = b;
  _gc.faces = faces;
  return b;
}

Future<Uint8List> glowRender(File f, GlowLook? g, double k, int maxSide) async {
  final base = await glowBase(f, maxSide);
  if (g == null) return base;
  return compute(renderGlowOne,
      {'bytes': base, 'faces': _gc.faces, 'g': glowMap(g, k)});
}

// ---------- اصلی تھمب نیل ----------
final Map<String, Uint8List> glowThumbs = {};
final ValueNotifier<int> glowThumbTick = ValueNotifier(0);
bool glowFaceFound = false;
String _gKey = '#';
bool _gBusy = false;
bool _gAgain = false;

Future<void> ensureGlowThumbs(File? f) async {
  if (_gBusy) {
    _gAgain = true;
    return;
  }
  String key = '';
  if (f != null) {
    try {
      key = '${f.path}|${f.lastModifiedSync().millisecondsSinceEpoch}';
    } catch (_) {}
  }
  if (key == _gKey && glowThumbs.isNotEmpty) return;
  _gBusy = true;
  _gKey = key;
  try {
    Uint8List small;
    List faces = [];
    if (f != null) {
      small = await compute(
          normalizeBytes, {'bytes': await f.readAsBytes(), 'max': 480});
      faces = await detectFaces(small);
    } else {
      small = Uint8List.fromList(img.encodeJpg(sampleImage(360, 450), quality: 90));
    }
    final res = await compute(renderGlowThumbs, {
      'bytes': small,
      'faces': faces,
      'looks': glowDefs.map((g) => glowMap(g, 1.0)).toList(),
    });
    glowThumbs.clear();
    glowThumbs['Original'] = res[0];
    for (int i = 0; i < glowDefs.length; i++) {
      glowThumbs[glowDefs[i].name] = res[i + 1];
    }
    glowFaceFound = faces.isNotEmpty;
    glowThumbTick.value++;
  } catch (_) {
    _gKey = '#';
  }
  _gBusy = false;
  if (_gAgain) {
    _gAgain = false;
    ensureGlowThumbs(lastPhoto());
  }
}

// ---------- کیمرے کی نچلی پٹی ----------
class GlowStrip extends StatelessWidget {
  const GlowStrip({super.key});

  static const List<String> quickFilters = [
    'Original', 'Crystal', 'Fair Bright', 'Radiant', 'Silk', 'Rosy',
    'Glass Skin', 'Peach', 'Golden Hour', 'Cine Teal', 'Vivid', 'B&W',
  ];

  @override
  Widget build(BuildContext context) {
    final names = ['Original', ...glowDefs.map((e) => e.name)];
    return Container(
      height: 116,
      padding: const EdgeInsets.only(top: 2),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            colors: [Color(0x00000000), Color(0xEE000000)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter),
      ),
      child: ListenableBuilder(
        listenable: Listenable.merge([app, fx, look, glowS, glowThumbTick]),
        builder: (_, __) => Column(
          children: [
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                children: [
                  ...quickFilters.map((n) {
                    final selected = app.filter == n && !look.active && fx.color == null;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text(n, style: const TextStyle(fontSize: 10)),
                        selected: selected,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        selectedColor: gold,
                        backgroundColor: const Color(0xCC17213B),
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) {
                          look.setName('');
                          fx.setColor('');
                          app.pick(n);
                        },
                      ),
                    );
                  }),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ActionChip(
                      avatar: const Icon(Icons.tune, size: 14, color: gold),
                      label: const Text('All Filters', style: TextStyle(fontSize: 10)),
                      backgroundColor: const Color(0xCC17213B),
                      onPressed: () => openPage(context, 'Filters', const FiltersTab()),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                children: [
                  ...names.map((n) {
                    final sel = (n == 'Original' && !glowS.active) || glowS.name == n;
                    final tb = glowThumbs[n];
                    return GestureDetector(
                      onTap: () => selectGlow(n),
                      child: Container(
                        width: 58,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: sel ? gold : const Color(0x66FFC107),
                              width: sel ? 2.5 : 1),
                        ),
                        child: Stack(fit: StackFit.expand, children: [
                          tb == null
                              ? const ColoredBox(color: panel)
                              : Image.memory(tb, fit: BoxFit.cover, gaplessPlayback: true),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              color: const Color(0xAA000000),
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(n,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 9, color: Colors.white)),
                            ),
                          ),
                        ]),
                      ),
                    );
                  }),
                  GestureDetector(
                    onTap: () => openPage(context, 'Glow Studio', const GlowStudio()),
                    child: Container(
                      width: 58,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: const Color(0x99000000),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: gold),
                      ),
                      child: const Center(
                        child: Text('Glow\nStudio',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: gold, fontWeight: FontWeight.bold, fontSize: 11)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Glow اسٹوڈیو ----------
class GlowStudio extends StatefulWidget {
  final File? file;
  const GlowStudio({super.key, this.file});
  @override
  State<GlowStudio> createState() => _GlowStudioState();
}

class _GlowStudioState extends State<GlowStudio> {
  File? f;
  Uint8List? orig, prev;
  bool busy = false, showOrig = false, saving = false;
  String note = '';
  int token = 0;

  @override
  void initState() {
    super.initState();
    f = widget.file ?? lastPhoto();
    ensureGlowThumbs(f);
    render();
  }

  Future<void> render() async {
    final file = f;
    if (file == null) return;
    final t = ++token;
    setState(() => busy = true);
    try {
      final o = await glowBase(file, 900);
      final r = await glowRender(file, glowS.cur, glowS.k, 900);
      if (!mounted || t != token) return;
      setState(() {
        orig = o;
        prev = r;
        busy = false;
        note = (glowS.active && _gc.faces.isEmpty)
            ? 'چہرہ نہیں ملا، صرف رنگ اور جلد کی عمومی درستی لگی'
            : '';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          note = 'Error: $e';
        });
      }
    }
  }

  void pick(String n) {
    selectGlow(n);
    render();
  }

  Future<void> saveCopy() async {
    final file = f;
    if (file == null || !glowS.active) {
      setState(() => note = 'پہلے کوئی Glow Look چنیں اور تصویر موجود ہو');
      return;
    }
    setState(() {
      saving = true;
      note = 'محفوظ ہو رہی ہے، 20 سے 30 سیکنڈ لگ سکتے ہیں...';
    });
    try {
      final out = await glowRender(file, glowS.cur, glowS.k, 2600);
      final dst = '${store.path}/p_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(dst).writeAsBytes(out);
      await Gal.putImage(dst);
      galleryTick.value++;
      note = 'نئی کاپی محفوظ ہو گئی';
    } catch (e) {
      note = 'Error: $e';
    }
    if (mounted) setState(() => saving = false);
  }

  void pickFile() {
    final files = galleryFiles().where((x) => x.path.endsWith('.jpg')).toList();
    showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      builder: (ctx) => SafeArea(
        child: GridView.builder(
          padding: const EdgeInsets.all(6),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, mainAxisSpacing: 4, crossAxisSpacing: 4),
          itemCount: files.length,
          itemBuilder: (_, i) => GestureDetector(
            onTap: () {
              Navigator.pop(ctx);
              f = files[i];
              ensureGlowThumbs(f);
              render();
            },
            child: Image.file(files[i], fit: BoxFit.cover, cacheWidth: 200),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final names = ['Original', ...glowDefs.map((e) => e.name)];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Glow Studio'),
        actions: [
          GestureDetector(
            onTapDown: (_) => setState(() => showOrig = true),
            onTapUp: (_) => setState(() => showOrig = false),
            onTapCancel: () => setState(() => showOrig = false),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Center(child: Text('Before/After')),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([glowS, glowThumbTick]),
        builder: (_, __) {
          final shown = showOrig ? orig : (prev ?? orig);
          return Column(children: [
            SizedBox(
              height: 280,
              width: double.infinity,
              child: Stack(alignment: Alignment.center, children: [
                if (f == null)
                  const Text('پہلے کیمرے سے ایک تصویر کھینچیں')
                else if (shown != null)
                  Image.memory(shown, fit: BoxFit.contain, gaplessPlayback: true),
                if (busy) const CircularProgressIndicator(color: gold),
              ]),
            ),
            Row(children: [
              const SizedBox(width: 12),
              Text(glowS.active ? glowS.name : 'Original',
                  style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
              Expanded(
                child: Slider(
                  value: glowS.k,
                  min: 0.2,
                  max: 1.2,
                  onChanged: (v) {
                    glowS.k = v;
                    glowS.ping();
                  },
                  onChangeEnd: (_) {
                    if (glowS.active) applyGlowState(glowS.cur!, glowS.k);
                    render();
                  },
                ),
              ),
              SizedBox(
                  width: 40,
                  child: Text('${(glowS.k * 100).round()}%',
                      style: const TextStyle(color: gold, fontSize: 12))),
            ]),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.72),
                itemCount: names.length,
                itemBuilder: (_, i) {
                  final n = names[i];
                  final sel = (n == 'Original' && !glowS.active) || glowS.name == n;
                  final tb = glowThumbs[n];
                  return GestureDetector(
                    onTap: () => pick(n),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: sel ? gold : const Color(0x33FFC107),
                            width: sel ? 2.5 : 1),
                      ),
                      child: Column(children: [
                        Expanded(
                          child: tb == null
                              ? const ColoredBox(color: panel)
                              : Image.memory(tb,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  gaplessPlayback: true),
                        ),
                        Container(
                          width: double.infinity,
                          color: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text(n,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10)),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Column(children: [
                if (note.isNotEmpty)
                  Text(note,
                      style: const TextStyle(fontSize: 12, color: Colors.greenAccent)),
                Wrap(spacing: 4, children: [
                  TextButton(
                      onPressed: () => openPage(context, 'Face Studio', const FaceStudio()),
                      child: const Text('Face Studio', style: TextStyle(fontSize: 12))),
                  TextButton(
                      onPressed: () => openPage(context, 'Looks Studio', const LooksStudio()),
                      child: const Text('Looks', style: TextStyle(fontSize: 12))),
                  TextButton(
                      onPressed: () => openPage(context, tx('beauty'), const BeautyTab()),
                      child: const Text('Beauty', style: TextStyle(fontSize: 12))),
                ]),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: pickFile,
                      icon: const Icon(Icons.photo_library, size: 18),
                      label: const Text('تصویر چنیں'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: saving ? null : saveCopy,
                      icon: saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save, size: 18),
                      label: const Text('Save copy'),
                    ),
                  ),
                ]),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                      'چنا ہوا Glow Look کیمرے سے لی جانے والی ہر نئی تصویر پر بھی خود لگتا ہے۔ ہٹانے کے لیے Original چنیں۔',
                      style: TextStyle(fontSize: 11, color: Colors.white54)),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
