import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:sensors_plus/sensors_plus.dart';
import 'face.dart';
import 'fx.dart';
import 'glow.dart';
import 'looks.dart';
import 'main.dart';

// ---------- نئی اسکرین کی اضافی حالتیں ----------
final lux = LuxState();

class LuxState extends ChangeNotifier {
  bool hdr = false, portrait = false, beautyMaster = true, afLock = false, proOn = false;
  double bLevel = 1.0, proC = 1.0, proS = 1.0, proW = 0.0;
  int proSharp = 0;
  String ratio = '';
  bool mirrorSelfie = true, mirrorPreview = true;
  void ping() => notifyListeners();
  double get k => beautyMaster ? bLevel : 0.0;
}

FDef luxEff(FDef d, double k,
        {double bAdd = 0.0,
        double wAdd = 0.0,
        double cMul = 1.0,
        double sMul = 1.0}) =>
    FDef(d.name, d.cat,
        b: d.b * k + bAdd,
        c: (1 + (d.c - 1) * k) * cMul,
        s: (1 + (d.s - 1) * k) * sMul,
        w: d.w * k + wAdd,
        t: d.t * k,
        f: d.f * k);

List<double> luxPreview() {
  final k = lux.k;
  final FDef d = look.active ? look.cur!.approx : fxDef();
  final double ik = look.active ? look.amt : app.intensity;
  return buildMatrix(
      luxEff(d, ik,
          bAdd: app.bv('bright') * k * 0.06 + (lux.hdr ? 0.02 : 0.0),
          wAdd: app.bv('tone') * k * 0.15 + (lux.proOn ? lux.proW : 0.0),
          cMul: lux.proOn ? lux.proC : 1.0,
          sMul: lux.proOn ? lux.proS : 1.0),
      1);
}

Map<String, dynamic> luxJob(String path, double z) {
  final j = app.job(path, z);
  final k = lux.k;
  double v(String key) => math.min(1.0, app.bv(key) * k);
  var smooth = v('smooth');
  var bright = v('bright');
  var tone = v('tone');
  var glow = v('glow');
  var even = v('even');
  var shadow = v('shadow');
  if (lux.portrait) {
    smooth = math.max(smooth, 0.35);
    even = math.max(even, 0.3);
    shadow = math.max(shadow, 0.2);
  }
  if (lux.hdr) shadow = math.max(shadow, 0.35);
  j['smooth'] = smooth;
  j['bright'] = bright;
  j['tone'] = tone;
  j['glow'] = glow;
  j['even'] = even;
  j['shadow'] = shadow;
  j['auto'] = app.autoTone || lux.hdr;
  final FDef d = look.active ? allFilters[0] : fxDef();
  j['matrix'] = buildMatrix(
      luxEff(d, app.intensity,
          wAdd: lux.proOn ? lux.proW : 0.0,
          cMul: lux.proOn ? lux.proC : 1.0,
          sMul: lux.proOn ? lux.proS : 1.0),
      1);
  j['crop'] = lux.ratio.isNotEmpty ? lux.ratio : (app.square ? '1:1' : '');
  final base = j['clean'] as int;
  j['clean'] = math.max(base, lux.proOn ? lux.proSharp : 0);
  return j;
}

bool luxNeeds(double z) =>
    app.needs(z) ||
    lux.hdr ||
    lux.portrait ||
    lux.ratio.isNotEmpty ||
    lux.proOn ||
    fx.active ||
    face.active ||
    look.active;

// ---------- تین زبانوں کے لیبل ----------
const Map<String, List<String>> lt = {
  'gallery': ['Gallery', 'گیلری', 'गैलरी'],
  'aibeauty': ['AI Beauty', 'اے آئی بیوٹی', 'AI ब्यूटी'],
  'filters': ['Filters', 'فلٹرز', 'फ़िल्टर'],
  'glow': ['Glow', 'گلو', 'ग्लो'],
  'looks': ['Looks', 'لُکس', 'लुक्स'],
  'effects': ['Effects', 'ایفیکٹس', 'इफ़ेक्ट्स'],
  'face': ['Face', 'چہرہ', 'चेहरा'],
  'portrait': ['Portrait', 'پورٹریٹ', 'पोर्ट्रेट'],
  'hdr': ['HDR', 'ایچ ڈی آر', 'HDR'],
  'focus': ['Focus', 'فوکس', 'फ़ोकस'],
  'night': ['Night', 'نائٹ', 'नाइट'],
  'photo': ['Photo', 'فوٹو', 'फ़ोटो'],
  'video': ['Video', 'ویڈیو', 'वीडियो'],
  'pro': ['Pro Mode', 'پرو موڈ', 'प्रो मोड'],
  'scan': ['Scan', 'اسکین', 'स्कैन'],
  'blevel': ['Beauty Level', 'بیوٹی لیول', 'ब्यूटी लेवल'],
  'switch': ['Switch', 'سوئچ', 'स्विच'],
  'more': ['More', 'مزید', 'और'],
  'settings': ['Settings', 'سیٹنگز', 'सेटिंग्स'],
  'tag': [
    'Capture Life Beautifully',
    'زندگی کو خوبصورتی سے قید کریں',
    'ज़िंदगी को खूबसूरती से कैद करें'
  ],
  'on': ['ON', 'چالو', 'चालू'],
  'off': ['OFF', 'بند', 'बंद'],
  'locked': ['Focus locked', 'فوکس لاک ہو گیا', 'फ़ोकस लॉक'],
  'unlocked': ['Focus unlocked', 'فوکس کھل گیا', 'फ़ोकस खुला'],
  'portraitmsg': [
    'Portrait look on (background blur not available yet)',
    'پورٹریٹ لُک چالو (بیک گراؤنڈ بلر ابھی نہیں)',
    'पोर्ट्रेट लुक चालू (बैकग्राउंड ब्लर अभी नहीं)'
  ],
  'hdrmsg': [
    'HDR (software tone mapping)',
    'ایچ ڈی آر (سافٹ ویئر ٹون میپنگ)',
    'HDR (सॉफ़्टवेयर टोन मैपिंग)'
  ],
};

String ll(String k) {
  final i = app.lang == 'en' ? 0 : (app.lang == 'ur' ? 1 : 2);
  return lt[k]![i];
}

void openPage(BuildContext context, String title, Widget w) {
  Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => Scaffold(
                appBar: AppBar(title: Text(title)),
                body: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        colors: [Color(0xFF0A1128), Color(0xFF060A18)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter),
                  ),
                  child: w,
                ),
              )));
}

class RatioMask extends CustomPainter {
  final double r;
  RatioMask(this.r);
  @override
  void paint(Canvas canvas, Size s) {
    double w = s.width, h = s.height;
    if (w / h > r) {
      w = h * r;
    } else {
      h = w / r;
    }
    final rect = Rect.fromCenter(
        center: Offset(s.width / 2, s.height / 2), width: w, height: h);
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, s.width, s.height))
      ..addRect(rect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = const Color(0x99000000));
    canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = gold
          ..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant RatioMask o) => o.r != r;
}

class _M {
  final int id;
  final String key;
  final IconData icon;
  const _M(this.id, this.key, this.icon);
}

const List<_M> _modes = [
  _M(1, 'night', Icons.nightlight_round),
  _M(0, 'photo', Icons.camera_alt),
  _M(2, 'video', Icons.videocam),
  _M(3, 'pro', Icons.tune),
  _M(4, 'scan', Icons.document_scanner),
];

String resLabel(ResolutionPreset r) {
  switch (r) {
    case ResolutionPreset.max:
      return 'MAX';
    case ResolutionPreset.ultraHigh:
      return '4K';
    case ResolutionPreset.veryHigh:
      return '1080p';
    case ResolutionPreset.high:
      return '720p';
    default:
      return r.name;
  }
}

// ---------- نئی کیمرہ اسکرین ----------
class LuxHome extends StatefulWidget {
  const LuxHome({super.key});
  @override
  State<LuxHome> createState() => _LuxHomeState();
}

Uint8List mirrorPhotoBytes(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes;
  final oriented = img.bakeOrientation(decoded);
  return Uint8List.fromList(img.encodeJpg(img.flipHorizontal(oriented), quality: 96));
}

class _LuxHomeState extends State<LuxHome> with WidgetsBindingObserver {
  final sk = GlobalKey<ScaffoldState>();
  CameraController? c;
  int idx = 0;
  ResolutionPreset res = app.res;
  double zoom = 1, minZ = 1, maxZ = 1, baseZoom = 1;
  double exp = 0, minE = 0, maxE = 0;
  int mode = 0; // 0 فوٹو، 1 نائٹ، 2 ویڈیو، 3 پرو، 4 اسکین
  bool rec = false, busy = false, recordingPaused = false;
  int count = 0;
  final Stopwatch _recordWatch = Stopwatch();
  Timer? _recordTicker;
  Duration _recordElapsed = Duration.zero;
  FlashMode flash = FlashMode.off;
  Offset? focusPt;
  File? thumb;
  String lastFilter = app.filter;
  int _cameraStartToken = 0;

  StreamSubscription<AccelerometerEvent>? sub;
  double motion = 0, px = 0, py = 0, pz = 0, tilt = 0;
  int tick = 0;
  bool get isSteady => motion < 0.3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.addListener(onApp);
    lux.addListener(onApp);
    fx.addListener(onApp);
    face.addListener(onApp);
    look.addListener(onApp);
    galleryTick.addListener(refreshThumb);
    try {
      sub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
          .listen((e) {
        final d = (e.x - px).abs() + (e.y - py).abs() + (e.z - pz).abs();
        px = e.x;
        py = e.y;
        pz = e.z;
        motion = motion * 0.8 + d * 0.2;
        tilt = math.atan2(e.x, e.y);
        tick++;
        if (mounted && tick % 5 == 0) setState(() {});
      }, onError: (_) {});
    } catch (_) {}
    refreshThumb();
    start();
  }

  @override
  void dispose() {
    _cameraStartToken++;
    sub?.cancel();
    _recordTicker?.cancel();
    _recordWatch.stop();
    WidgetsBinding.instance.removeObserver(this);
    app.removeListener(onApp);
    lux.removeListener(onApp);
    fx.removeListener(onApp);
    face.removeListener(onApp);
    look.removeListener(onApp);
    galleryTick.removeListener(refreshThumb);
    c?.dispose();
    super.dispose();
  }

  void refreshThumb() {
    thumb = lastPhoto();
    ensureGlowThumbs(thumb);
    if (mounted) setState(() {});
  }

  void onApp() {
    if (!mounted) return;
    if (app.filter != lastFilter) {
      lastFilter = app.filter;
      if (app.filter != 'Original' && look.active) look.name = '';
    }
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
      _cameraStartToken++;
      final old = c;
      c = null;
      if (mounted) setState(() {});
      old?.dispose();
    } else if (state == AppLifecycleState.resumed && c == null) {
      start();
    }
  }

  Future<void> start() async {
    final token = ++_cameraStartToken;
    final old = c;
    c = null;
    if (mounted) setState(() {});
    try {
      await old?.dispose();
    } catch (_) {}
    if (!mounted || token != _cameraStartToken) return;
    if (cams.isEmpty) {
      msg('اس فون میں کوئی کیمرہ دستیاب نہیں');
      return;
    }

    final n = CameraController(cams[idx], res);
    try {
      await n.initialize();
      if (!mounted || token != _cameraStartToken) {
        await n.dispose();
        return;
      }
      // Query camera capabilities together instead of sequential channel calls.
      final limits = await Future.wait<double>([
        n.getMinZoomLevel(),
        n.getMaxZoomLevel(),
        n.getMinExposureOffset(),
        n.getMaxExposureOffset(),
      ]);
      minZ = limits[0];
      maxZ = limits[1];
      minE = limits[2];
      maxE = limits[3];
      try {
        await n.setFlashMode(flash);
      } catch (_) {}
      try {
        await n.setFocusMode(FocusMode.auto);
      } catch (_) {}
    } catch (e) {
      try {
        await n.dispose();
      } catch (_) {}
      if (!mounted || token != _cameraStartToken) return;
      if (res != ResolutionPreset.high) {
        res = ResolutionPreset.high;
        app.res = ResolutionPreset.high;
        msg('یہ ریزولوشن اس فون میں دستیاب نہیں، HD منتخب کر دیا');
        return start();
      }
      msg('Camera error: $e');
      return;
    }
    if (!mounted || token != _cameraStartToken) {
      await n.dispose();
      return;
    }
    zoom = minZ;
    exp = 0;
    lux.afLock = false;
    c = n;
    setState(() {});
  }

  void msg(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 2)));
  }

  Future<void> waitSteady() async {
    if (!app.steady) return;
    for (int i = 0; i < 15 && motion > 0.3; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> saveJob(String raw, Map<String, dynamic> job, bool needs,
      {bool useFx = true}) async {
    final dst = '${store.path}/p_${DateTime.now().microsecondsSinceEpoch}.jpg';
    if (app.keepOrig) {
      try {
        await Gal.putImage(raw);
      } catch (_) {}
    }
    if (!needs) {
      await File(raw).copy(dst);
    } else {
      var bytes = await compute(processPhoto, job);
      if (useFx) {
        // fxPass already runs facePass when face retouch is enabled.
        // Calling facePass here too caused duplicate ML Kit face detection.
        bytes = await lookPass(bytes);
        bytes = await fxPass(bytes);
      }
      await File(dst).writeAsBytes(bytes);
    }
    if (lux.mirrorSelfie && cams.isNotEmpty &&
        cams[idx].lensDirection == CameraLensDirection.front) {
      final mirrored = await compute(mirrorPhotoBytes, await File(dst).readAsBytes());
      await File(dst).writeAsBytes(mirrored, flush: true);
    }
    await Gal.putImage(dst);
    galleryTick.value++;
  }

  Future<void> saveShot(String path, double z,
      {List<String> extra = const []}) async {
    final job = luxJob(path, z);
    if (extra.isNotEmpty) {
      job['extra'] = extra;
      job['clean'] = 2;
    }
    await saveJob(path, job, extra.isNotEmpty || luxNeeds(z));
  }

  Future<void> shoot() async {
    final controller = c;
    if (busy || controller == null || !controller.value.isInitialized) return;
    busy = true;
    final captureTemps = <String>[];
    if (mounted) setState(() {});
    try {
      for (int i = app.timer; i > 0; i--) {
        if (!mounted) return;
        setState(() => count = i);
        await Future.delayed(const Duration(seconds: 1));
      }
      if (!mounted) return;
      setState(() => count = 0);
      await HapticFeedback.mediumImpact();
      final z = zoom;

      // Autofocus remains active from camera startup; no extra 200 ms pause.
      if (app.steady) await waitSteady();
      if (!mounted || controller != c || !controller.value.isInitialized) return;

      if (mode == 4) {
        final f = await controller.takePicture();
        captureTemps.add(f.path);
        msg(tx('busy'));
        final sm = modes.firstWhere((m) => m.name == 'Scan Document');
        await saveJob(f.path, enhanceJob(f.path, sm), true, useFx: false);
        msg(tx('saved'));
      } else if (mode == 1) {
        msg('فون سیدھا رکھیں، 4 تصویریں لی جا رہی ہیں...');
        final paths = <String>[];
        for (int i = 0; i < 4; i++) {
          final f = await controller.takePicture();
          captureTemps.add(f.path);
          paths.add(f.path);
          if (i < 3) await Future.delayed(const Duration(milliseconds: 100));
        }
        msg(tx('busy'));
        await saveShot(paths.first, z, extra: paths.sublist(1));
        msg(tx('saved'));
      } else if (app.burst) {
        for (int i = 0; i < app.burstCount; i++) {
          final f = await controller.takePicture();
          captureTemps.add(f.path);
          await saveShot(f.path, z);
          if (i < app.burstCount - 1) {
            await Future.delayed(const Duration(milliseconds: 250));
          }
        }
        msg('${app.burstCount} × ${tx('saved')}');
      } else if (app.best) {
        final paths = <String>[];
        for (int i = 0; i < 3; i++) {
          final f = await controller.takePicture();
          captureTemps.add(f.path);
          paths.add(f.path);
          if (i < 2) await Future.delayed(const Duration(milliseconds: 100));
        }
        msg(tx('busy'));
        final sc = await compute(sharpScores, paths);
        var best = 0;
        for (int i = 1; i < sc.length; i++) {
          if (sc[i] > sc[best]) best = i;
        }
        await saveShot(paths[best], z);
        msg(tx('saved'));
      } else {
        // Standard photo mode captures only one frame.
        final f = await controller.takePicture();
        captureTemps.add(f.path);
        if (luxNeeds(z)) msg(tx('busy'));
        await saveShot(f.path, z);
        msg(tx('saved'));
      }
    } catch (e) {
      msg('Error: $e');
    } finally {
      // Camera plugin captures are temporary files. Remove them after every
      // processing/save path (including partial failures) to avoid cache growth.
      for (final path in captureTemps.toSet()) {
        try {
          final file = File(path);
          if (await file.exists()) await file.delete();
        } catch (_) {
          // A cleanup failure must not hide the capture result/error.
        }
      }
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> toggleRec() async {
    try {
      if (rec) {
        final f = await c!.stopVideoRecording();
        _recordTicker?.cancel();
        _recordWatch.stop();
        setState(() {
          rec = false;
          recordingPaused = false;
          _recordElapsed = _recordWatch.elapsed;
        });
        final dst = '${store.path}/v_${DateTime.now().microsecondsSinceEpoch}.mp4';
        await File(f.path).copy(dst);
        await Gal.putVideo(dst);
        try {
          final tempVideo = File(f.path);
          if (await tempVideo.exists()) await tempVideo.delete();
        } catch (_) {
          // Keep the saved gallery copy even if temporary cleanup is blocked.
        }
        galleryTick.value++;
        msg('ویڈیو محفوظ ہو گئی');
        if (!mounted) return;
        Navigator.push(
            context, MaterialPageRoute(builder: (_) => Player(path: dst)));
      } else {
        await c!.startVideoRecording();
        _recordWatch..reset()..start();
        _recordElapsed = Duration.zero;
        _recordTicker?.cancel();
        _recordTicker = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted || !rec || recordingPaused) return;
          setState(() => _recordElapsed = _recordWatch.elapsed);
        });
        setState(() { rec = true; recordingPaused = false; });
      }
    } catch (e) {
      msg('Error: $e');
    }
  }

  Future<void> toggleVideoPause() async {
    final cc = c;
    if (!rec || cc == null) return;
    try {
      if (recordingPaused) {
        await cc.resumeVideoRecording();
        _recordWatch.start();
      } else {
        await cc.pauseVideoRecording();
        _recordWatch.stop();
        _recordElapsed = _recordWatch.elapsed;
      }
      setState(() => recordingPaused = !recordingPaused);
    } catch (e) {
      msg('Video pause/resume unavailable: $e');
    }
  }

  String get recordClock {
    final seconds = _recordElapsed.inSeconds;
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  void switchCamera() {
    if (rec || cams.length < 2) return;
    HapticFeedback.selectionClick();
    idx = (idx + 1) % cams.length;
    start();
  }

  Future<void> cycleFlash() async {
    final cc = c;
    if (cc == null || !cc.value.isInitialized) return;
    const modes = [
      FlashMode.off,
      FlashMode.auto,
      FlashMode.always,
      FlashMode.torch,
    ];
    final startAt = modes.indexOf(flash);
    for (int step = 1; step <= modes.length; step++) {
      final candidate = modes[(startAt + step) % modes.length];
      try {
        await cc.setFlashMode(candidate);
        if (!mounted || cc != c) return;
        setState(() => flash = candidate);
        return;
      } catch (_) {
        // Try the next supported flash mode on this camera.
      }
    }
    msg('Flash is not supported by this camera.');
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

  void cycleRes() {
    if (rec) return;
    const l = [
      ResolutionPreset.max,
      ResolutionPreset.ultraHigh,
      ResolutionPreset.veryHigh,
      ResolutionPreset.high
    ];
    final i = l.indexOf(app.res);
    app.res = l[(i + 1) % l.length];
    app.ping();
    msg('Resolution: ${resLabel(app.res)}');
  }

  void zoomTo(double z) {
    final v = z.clamp(minZ, maxZ).toDouble();
    setState(() => zoom = v);
    c?.setZoomLevel(v);
  }

  Future<void> toggleLock() async {
    final cc = c;
    if (cc == null || !cc.value.isInitialized) return;
    final requested = !lux.afLock;
    try {
      await cc.setFocusMode(requested ? FocusMode.locked : FocusMode.auto);
      await cc.setExposureMode(
          requested ? ExposureMode.locked : ExposureMode.auto);
      if (!mounted || cc != c) return;
      lux.afLock = requested;
      lux.ping();
      msg(requested ? ll('locked') : ll('unlocked'));
    } catch (_) {
      lux.afLock = false;
      try {
        await cc.setFocusMode(FocusMode.auto);
        await cc.setExposureMode(ExposureMode.auto);
      } catch (_) {}
      lux.ping();
      msg('AF/AE lock is not supported by this camera.');
    }
  }

  void setMode(int m) {
    if (rec) return;
    setState(() => mode = m);
    lux.proOn = m == 3;
    lux.ping();
    if (m == 2) {
      msg('Video is recorded from the camera feed. Photo filters, face retouch and beauty edits are not embedded in video yet.');
    }
    if (m == 3) openPro();
  }

  // ---------- شیٹس ----------
  Widget sheetSlider(String t, double v, double mn, double mx,
          void Function(double) f) =>
      Row(children: [
        SizedBox(width: 92, child: Text(t, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            value: v.clamp(mn, mx).toDouble(),
            min: mn,
            max: mx,
            onChanged: (x) {
              f(x);
              lux.ping();
            },
          ),
        ),
      ]);

  void openPro() {
    showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([app, lux]),
          builder: (_, __) => ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(12),
            children: [
              const Text('Pro Mode',
                  style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
              sheetSlider('Exposure (EV)', exp, minE, maxE > minE ? maxE : minE + 0.1,
                  (x) {
                setState(() => exp = x);
                c?.setExposureOffset(x);
              }),
              sheetSlider('Contrast', lux.proC, 0.7, 1.4, (x) => lux.proC = x),
              sheetSlider('Saturation', lux.proS, 0.0, 2.0, (x) => lux.proS = x),
              sheetSlider('Warmth', lux.proW, -0.4, 0.4, (x) => lux.proW = x),
              Row(children: [
                const SizedBox(width: 92, child: Text('Sharpness', style: TextStyle(fontSize: 12))),
                for (final e in {0: 'Off', 1: 'Light', 2: 'Strong'}.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: lux.proSharp == e.key,
                      onSelected: (_) {
                        lux.proSharp = e.key;
                        lux.ping();
                      },
                    ),
                  ),
              ]),
              SwitchListTile(
                title: const Text('AF / AE Lock'),
                value: lux.afLock,
                onChanged: (_) => toggleLock(),
              ),
              TextButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Reset'),
                onPressed: () {
                  lux.proC = 1.0;
                  lux.proS = 1.0;
                  lux.proW = 0.0;
                  lux.proSharp = 0;
                  setState(() => exp = 0);
                  c?.setExposureOffset(0);
                  lux.ping();
                },
              ),
              const Text(
                  'ISO اور شٹر اسپیڈ اس کیمرہ لائبریری سے کنٹرول نہیں ہو سکتے۔ اس کے لیے اگلے مرحلے میں نیٹو کوڈ چاہیے۔',
                  style: TextStyle(fontSize: 11, color: Colors.white54)),
            ],
          ),
        ),
      ),
    );
  }

  void openBeautyLevel() {
    showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([app, lux]),
          builder: (_, __) => ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(12),
            children: [
              Text(ll('blevel'),
                  style: const TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
              SwitchListTile(
                title: Text(ll('aibeauty')),
                value: lux.beautyMaster,
                onChanged: (v) {
                  lux.beautyMaster = v;
                  lux.ping();
                },
              ),
              sheetSlider('Level ${(lux.bLevel * 100).round()}%', lux.bLevel, 0.0, 1.5,
                  (x) => lux.bLevel = x),
              Wrap(
                spacing: 6,
                children: BeautyTab.presets.entries
                    .map((e) => ChoiceChip(
                          label: Text(e.key),
                          selected: app.preset == e.key,
                          onSelected: (_) => app.setPreset(e.key, e.value),
                        ))
                    .toList(),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  openPage(context, tx('beauty'), const BeautyTab());
                },
                child: const Text('Beauty Studio →'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void openMore() {
    Widget sw(String t, bool v, void Function(bool) f) => SwitchListTile(
        title: Text(t),
        value: v,
        onChanged: (x) {
          f(x);
          app.ping();
        });
    showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([app, lux]),
          builder: (_, __) => ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(12),
            children: [
              const Text('Ratio', style: TextStyle(color: gold)),
              Wrap(
                spacing: 6,
                children: ['', '1:1', '4:5', '3:4', '16:9', '9:16']
                    .map((k) => ChoiceChip(
                          label: Text(k.isEmpty ? 'Full' : k),
                          selected: lux.ratio == k,
                          onSelected: (_) {
                            lux.ratio = k;
                            lux.ping();
                          },
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              const Text('Timer', style: TextStyle(color: gold)),
              Wrap(
                spacing: 6,
                children: [0, 3, 5, 10, 15]
                    .map((t) => ChoiceChip(
                          label: Text(t == 0 ? 'Off' : '${t}s'),
                          selected: app.timer == t,
                          onSelected: (_) {
                            app.timer = t;
                            app.ping();
                          },
                        ))
                    .toList(),
              ),
              sw('Grid + Level', app.grid, (v) => app.grid = v),
              sw('Best Shot (3 میں سے صاف تصویر)', app.best, (v) {
                 app.best = v;
                 if (v) app.burst = false;
               }),
               sw('Burst Mode', app.burst, (v) {
                 app.burst = v;
                 if (v) app.best = false;
               }),
              if (app.burst)
                Wrap(spacing: 6, children: [3, 5, 10].map((n) => ChoiceChip(
                  label: Text('$n shots'), selected: app.burstCount == n,
                  onSelected: (_) { app.burstCount = n; app.ping(); },
                )).toList()),
              sw('Mirror Selfie (preview + saved photo)', lux.mirrorSelfie,
                  (v) { lux.mirrorSelfie = v; lux.ping(); }),
              sw('Mirror Front Camera Preview', lux.mirrorPreview,
                  (v) { lux.mirrorPreview = v; lux.ping(); }),
              sw('Steady Shot', app.steady, (v) => app.steady = v),
              sw('Auto Tone', app.autoTone, (v) => app.autoTone = v),
              sw('تاریخ (Watermark)', app.stamp, (v) => app.stamp = v),
              sw('اصل تصویر بھی رکھیں', app.keepOrig, (v) => app.keepOrig = v),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- چھوٹے ویجٹ ----------
  Widget sideBtn(IconData i, String label, VoidCallback f,
          {bool on = false, VoidCallback? hold, Widget? leading}) =>
      GestureDetector(
        onTap: f,
        onLongPress: hold,
        child: Container(
          width: 54,
          height: 48,
          margin: const EdgeInsets.only(bottom: 3),
          decoration: BoxDecoration(
            color: on ? const Color(0xCC3A2E00) : const Color(0x99000000),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: on ? gold : const Color(0x88FFC107), width: on ? 2 : 1),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            leading ?? Icon(i, color: on ? gold : Colors.white, size: 20),
            const SizedBox(height: 1),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 9.5, color: on ? gold : Colors.white)),
          ]),
        ),
      );

  Widget roundBtn(Widget child, String label, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 56,
            height: 56,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black,
              border: Border.all(color: gold, width: 1.6),
            ),
            child: Center(child: child),
          ),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.white)),
        ]),
      );

  Widget zoomPill() {
    final levels = [10.0, 5.0, 3.0, 1.0, 0.5]
        .where((z) => z >= minZ - 0.01 && z <= maxZ + 0.01)
        .toList();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0x88FFC107)),
      ),
      child: Column(
        children: levels.map((z) {
          final sel = (zoom - z).abs() < 0.15;
          return GestureDetector(
            onTap: () => zoomTo(z),
            child: Container(
              width: 40,
              height: 40,
              margin: const EdgeInsets.symmetric(vertical: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: sel ? Colors.black : Colors.transparent,
                border: sel ? Border.all(color: gold, width: 2) : null,
              ),
              child: Text(z == z.roundToDouble() ? '${z.toInt()}x' : '${z}x',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: sel ? gold : Colors.white)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget topBar() => Container(
        height: 56,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF000000), Color(0xFF1A1405)]),
          border: Border(bottom: BorderSide(color: gold, width: 1.2)),
        ),
        child: Row(children: [
          IconButton(
              icon: const Icon(Icons.menu, color: gold),
              onPressed: () => sk.currentState?.openDrawer()),
          const Icon(Icons.photo_camera, color: gold, size: 22),
          const SizedBox(width: 6),
          const Expanded(
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text('Rahgeer Camera',
                  style: TextStyle(
                      color: gold,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      fontStyle: FontStyle.italic)),
            ),
          ),
          GestureDetector(
            onTap: cycleRes,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: gold, width: 1.5),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(resLabel(app.res),
                    style: const TextStyle(
                        color: gold, fontSize: 15, fontWeight: FontWeight.w900)),
                Text(app.res == ResolutionPreset.high ? 'HD' : 'ULTRA HD',
                    style: const TextStyle(color: gold, fontSize: 7)),
              ]),
            ),
          ),
          IconButton(
              icon: Icon(flashIcon(), color: Colors.white), onPressed: cycleFlash),
          if (rec)
            Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(recordClock, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))),
          IconButton(
              icon: const Icon(Icons.settings, color: gold),
              onPressed: () =>
                  openPage(context, tx('settings'), const SettingsTab())),
        ]),
      );

  Widget modeBar() => Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xCC000000),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: gold, width: 1.2),
          ),
          child: Row(
            children: _modes.map((m) {
              final sel = mode == m.id;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setMode(m.id),
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: sel
                          ? const LinearGradient(
                              colors: [Color(0xFFFFE082), gold])
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(m.icon,
                            size: 15, color: sel ? Colors.black : gold),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(ll(m.key),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: sel ? Colors.black : Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      );

  Widget shutter() => GestureDetector(
        onTap: mode == 2 ? toggleRec : shoot,
        child: Container(
          width: 86,
          height: 86,
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                colors: [Color(0xFFFFE082), gold, Color(0xFFB8860B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            boxShadow: [BoxShadow(color: Color(0x88FFC107), blurRadius: 18)],
          ),
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration:
                const BoxDecoration(shape: BoxShape.circle, color: Colors.black),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: mode == 2
                        ? [Colors.red, const Color(0xFF8B0000)]
                        : [const Color(0xFFFFE082), gold]),
              ),
              child: Center(
                child: busy
                    ? const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                            color: Colors.black, strokeWidth: 3))
                    : Icon(
                        rec
                            ? Icons.stop
                            : (mode == 2
                                ? Icons.fiber_manual_record
                                : Icons.camera_alt),
                        color: mode == 2 ? Colors.white : Colors.black87,
                        size: 34),
              ),
            ),
          ),
        ),
      );

  Widget bottomPanel() => Container(
        decoration: const BoxDecoration(
          color: Colors.black,
          border: Border(top: BorderSide(color: gold, width: 1.2)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          modeBar(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              roundBtn(
                  thumb == null
                      ? const Icon(Icons.photo_library, color: gold)
                      : Image.file(thumb!,
                          width: 56, height: 56, fit: BoxFit.cover, cacheWidth: 140),
                  ll('gallery'),
                  () => openPage(context, tx('gallery'), const GalleryTab())),
              shutter(),
              if (mode == 2 && rec)
                roundBtn(Icon(recordingPaused ? Icons.play_arrow : Icons.pause, color: gold),
                    recordingPaused ? 'Resume' : 'Pause', toggleVideoPause)
              else
                roundBtn(const Icon(Icons.face_retouching_natural, color: gold),
                    ll('blevel'), openBeautyLevel),
              roundBtn(const Icon(Icons.cameraswitch, color: Colors.white),
                  ll('switch'), switchCamera),
            ]),
          ),
          SizedBox(
            height: 40,
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              TextButton.icon(
                onPressed: openMore,
                icon: const Icon(Icons.apps, color: gold, size: 18),
                label: Text(ll('more'), style: const TextStyle(color: Colors.white)),
              ),
              Flexible(
                child: Text(ll('tag'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: gold, fontStyle: FontStyle.italic, fontSize: 13)),
              ),
              TextButton.icon(
                onPressed: () =>
                    openPage(context, tx('settings'), const SettingsTab()),
                icon: const Icon(Icons.settings, color: gold, size: 18),
                label: Text(ll('settings'),
                    style: const TextStyle(color: Colors.white)),
              ),
            ]),
          ),
        ]),
      );

  Widget previewArea(CameraController cc) {
    return Stack(children: [
      Align(
        alignment: Alignment.topCenter,
        child: AspectRatio(
          aspectRatio: 1 / cc.value.aspectRatio,
          child: LayoutBuilder(builder: (ctx, box) {
            return GestureDetector(
              onDoubleTap: switchCamera,
              onTapDown: (d) {
                final rawPoint = Offset(d.localPosition.dx / box.maxWidth,
                    d.localPosition.dy / box.maxHeight);
                final p = cams[idx].lensDirection == CameraLensDirection.front && lux.mirrorPreview
                    ? Offset(1 - rawPoint.dx, rawPoint.dy)
                    : rawPoint;
                if (lux.afLock) {
                  lux.afLock = false;
                  cc.setFocusMode(FocusMode.auto).catchError((_) {});
                  cc.setExposureMode(ExposureMode.auto).catchError((_) {});
                  lux.ping();
                }
                cc.setFocusPoint(p).catchError((_) {});
                cc.setExposurePoint(p).catchError((_) {});
                HapticFeedback.selectionClick();
                setState(() => focusPt = d.localPosition);
                Future.delayed(const Duration(seconds: 1), () {
                  if (mounted) setState(() => focusPt = null);
                });
              },
              onScaleStart: (_) => baseZoom = zoom,
              onScaleUpdate: (d) {
                if (d.pointerCount < 2) return;
                zoomTo(baseZoom * d.scale);
              },
              child: Stack(fit: StackFit.expand, children: [
                ColorFiltered(
                  colorFilter: ColorFilter.matrix(
                      mode == 2 ? buildMatrix(allFilters.first, 1) : luxPreview()),
                  child: (cams[idx].lensDirection == CameraLensDirection.front && lux.mirrorPreview)
                      ? Transform(alignment: Alignment.center, transform: Matrix4.rotationY(math.pi), child: CameraPreview(cc))
                      : CameraPreview(cc),
                ),
                if (mode != 2 && look.active && look.cur!.vig > 0)
                  IgnorePointer(
                      child: CustomPaint(
                          painter: VigPainter(look.cur!.vig * look.amt))),
                if (mode != 2 && fx.hasOverlay)
                  IgnorePointer(
                      child: CustomPaint(
                          painter: FxPainter(fx.light, fx.lightAmt, fx.over,
                              fx.overAmt, fx.seed))),
                if (app.grid) IgnorePointer(child: CustomPaint(painter: GridPainter())),
                if (app.grid && tilt.abs() < 0.8)
                  IgnorePointer(child: CustomPaint(painter: LevelPainter(tilt))),
                if (lux.ratio.isNotEmpty)
                  IgnorePointer(
                      child: CustomPaint(
                          painter: RatioMask(cropRatios[lux.ratio]!))),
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
                Positioned(
                  top: 6,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Text(
                        '${zoom.toStringAsFixed(1)}x   ${isSteady ? tx('steady') : tx('shaky')}${rec ? '   ● ${recordingPaused ? 'PAUSED' : 'REC'} $recordClock' : ''}${glowS.active ? '   ✦ ${glowS.name}' : (look.active ? '   ✦ ${look.name}' : '')}',
                        style: TextStyle(
                            fontSize: 12,
                            color: rec
                                ? Colors.redAccent
                                : (isSteady
                                    ? Colors.greenAccent
                                    : Colors.orangeAccent))),
                  ),
                ),
                if (count > 0)
                  Center(
                    child: Text('$count',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 96,
                            fontWeight: FontWeight.bold)),
                  ),
              ]),
            );
          }),
        ),
      ),
      Positioned(
        left: 8,
        top: 8,
        child: Column(children: [
          sideBtn(Icons.auto_awesome, ll('glow'),
              () => openPage(context, 'Glow Studio', const GlowStudio()),
              on: glowS.active),
          sideBtn(Icons.auto_fix_high, ll('aibeauty'), () {
            lux.beautyMaster = !lux.beautyMaster;
            lux.ping();
            msg('${ll('aibeauty')}: ${lux.beautyMaster ? ll('on') : ll('off')}');
          },
              on: lux.beautyMaster,
              hold: () => openPage(context, tx('beauty'), const BeautyTab())),
          sideBtn(Icons.filter_vintage, ll('looks'),
              () => openPage(context, 'Looks Studio', const LooksStudio()),
              on: look.active,
              hold: () => openPage(context, tx('filters'), const FiltersTab())),
          sideBtn(Icons.auto_awesome_mosaic, ll('effects'),
              () => openPage(context, 'Effects Studio', const EffectsStudio()),
              on: fx.active),
          sideBtn(Icons.face, ll('face'),
              () => openPage(context, 'Face Studio', const FaceStudio()),
              on: face.active),
          sideBtn(Icons.portrait, ll('portrait'), () {
            lux.portrait = !lux.portrait;
            lux.ping();
            msg(lux.portrait ? ll('portraitmsg') : '${ll('portrait')}: ${ll('off')}');
          }, on: lux.portrait),
          sideBtn(Icons.hdr_on, ll('hdr'), () {
            lux.hdr = !lux.hdr;
            lux.ping();
            msg(lux.hdr ? ll('hdrmsg') : 'HDR: ${ll('off')}');
          }, on: lux.hdr),
        ]),
      ),
      Positioned(
        right: 8,
        top: 12,
        child: Column(children: [
          zoomPill(),
          const SizedBox(height: 10),
          sideBtn(lux.afLock ? Icons.lock : Icons.center_focus_strong,
              ll('focus'), toggleLock,
              on: lux.afLock),
        ]),
      ),
      if (mode != 2)
        const Positioned(left: 0, right: 0, bottom: 0, child: GlowStrip()),
    ]);
  }

  Widget drawerW() => Drawer(
        backgroundColor: panel,
        child: SafeArea(
          child: ListView(children: [
            Padding(
                padding: const EdgeInsets.all(16), child: gtitle('Rahgeer Camera')),
            ListTile(
              leading: const Icon(Icons.auto_awesome, color: gold),
              title: const Text('Glow Studio'),
              onTap: () {
                Navigator.pop(context);
                openPage(context, 'Glow Studio', const GlowStudio());
              },
            ),
            ListTile(
              leading: const Icon(Icons.filter_vintage, color: gold),
              title: const Text('Looks Studio'),
              onTap: () {
                Navigator.pop(context);
                openPage(context, 'Looks Studio', const LooksStudio());
              },
            ),
            ListTile(
              leading: const Icon(Icons.face_retouching_natural, color: gold),
              title: Text(tx('beauty')),
              onTap: () {
                Navigator.pop(context);
                openPage(context, tx('beauty'), const BeautyTab());
              },
            ),
            ListTile(
              leading: const Icon(Icons.face, color: gold),
              title: const Text('Face Studio'),
              onTap: () {
                Navigator.pop(context);
                openPage(context, 'Face Studio', const FaceStudio());
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome, color: gold),
              title: const Text('Classic Filters'),
              onTap: () {
                Navigator.pop(context);
                openPage(context, 'Classic Filters', const FiltersTab());
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_mosaic, color: gold),
              title: const Text('Effects Studio'),
              onTap: () {
                Navigator.pop(context);
                openPage(context, 'Effects Studio', const EffectsStudio());
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: gold),
              title: Text(tx('gallery')),
              onTap: () {
                Navigator.pop(context);
                openPage(context, tx('gallery'), const GalleryTab());
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: gold),
              title: Text(tx('settings')),
              onTap: () {
                Navigator.pop(context);
                openPage(context, tx('settings'), const SettingsTab());
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.language, color: gold),
              title: Text(tx('language')),
              trailing: DropdownButton<String>(
                value: app.lang,
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'ur', child: Text('اردو')),
                  DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                ],
                onChanged: (v) {
                  app.lang = v!;
                  app.ping();
                },
              ),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cc = c;
    return Scaffold(
      key: sk,
      backgroundColor: Colors.black,
      drawer: drawerW(),
      body: SafeArea(
        child: Column(children: [
          topBar(),
          Expanded(
            child: (cc == null || !cc.value.isInitialized)
                ? const Center(child: CircularProgressIndicator(color: gold))
                : previewArea(cc),
          ),
          bottomPanel(),
        ]),
      ),
    );
  }
}
