import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'main.dart';

const List<double> z3 = [0.0, 0.0, 0.0];

// ---------- ایک Look = مکمل گریڈنگ ----------
class Look {
  final String name, cat;
  final double expo, contrast, lift, shoulder, temp, tint, sat, vib;
  final double clarity, bloom, vig, grain, bw, skin;
  final List<double> sh, hi, gA, bA;
  const Look(this.name, this.cat,
      {this.expo = 0,
      this.contrast = 0,
      this.lift = 0,
      this.shoulder = 0,
      this.temp = 0,
      this.tint = 0,
      this.sat = 0,
      this.vib = 0,
      this.clarity = 0,
      this.bloom = 0,
      this.vig = 0,
      this.grain = 0,
      this.bw = 0,
      this.skin = 0,
      this.sh = z3,
      this.hi = z3,
      this.gA = z3,
      this.bA = z3});

  bool get hasHue => gA.any((e) => e != 0) || bA.any((e) => e != 0);

  // لائیو پریویو کے لیے اندازہ (میٹرکس)
  FDef get approx => FDef(name, cat,
      b: expo,
      c: 1 + contrast * 0.8,
      s: bw > 0 ? 1 - bw : 1 + sat * 0.9 + vib * 0.5,
      w: temp * 0.8 + (hi[0] - hi[2]) * 3,
      t: -tint * 0.3,
      f: lift * 2.0);
}

const List<Look> lookDefs = [
  // ---- Portrait ----
  Look('Skin Glow', 'Portrait',
      expo: .04, contrast: .12, lift: .02, shoulder: .25, temp: .10, sat: -.02,
      vib: .22, hi: [.03, .012, -.01], bloom: .22, clarity: -.06, vig: .08, skin: .8),
  Look('Soft Beauty', 'Portrait',
      expo: .06, contrast: .02, lift: .04, shoulder: .3, temp: .05, sat: -.05,
      vib: .15, hi: [.02, .01, .01], bloom: .3, clarity: -.12, vig: .05, skin: .9),
  Look('Studio Clean', 'Portrait',
      expo: .03, contrast: .2, shoulder: .2, vib: .2, clarity: .15, skin: .8),
  Look('Bright & Fresh', 'Portrait',
      expo: .08, contrast: .08, lift: .02, shoulder: .25, temp: -.02, vib: .3,
      sat: .05, clarity: .05, skin: .7),
  Look('Golden Skin', 'Portrait',
      expo: .03, contrast: .15, temp: .25, vib: .2, hi: [.05, .02, -.02],
      sh: [.02, .004, -.01], bloom: .15, vig: .12, skin: .7),
  Look('Korean Soft', 'Portrait',
      expo: .07, contrast: -.05, lift: .05, shoulder: .3, temp: -.03, tint: .04,
      sat: -.08, vib: .18, hi: [.02, .005, .02], bloom: .3, clarity: -.1, skin: .9),
  Look('Rose Portrait', 'Portrait',
      temp: .06, tint: .08, vib: .25, hi: [.04, 0, .02], sh: [.02, -.005, .015],
      contrast: .12, bloom: .18, vig: .1, skin: .8),
  Look('Dramatic Portrait', 'Portrait',
      expo: -.02, contrast: .38, shoulder: .15, temp: .08, sat: -.08, vib: .1,
      clarity: .3, vig: .3, skin: .8),
  // ---- Cinematic ----
  Look('Teal & Orange', 'Cinematic',
      contrast: .3, lift: .02, temp: .05, sat: .05, vib: .25,
      sh: [-.03, 0, .035], hi: [.045, .015, -.03], gA: [-.04, 0, .03],
      bA: [-.05, 0, .02], clarity: .2, vig: .22, skin: .6),
  Look('Blockbuster', 'Cinematic',
      contrast: .42, shoulder: .2, sat: -.05, vib: .2, sh: [-.04, .005, .04],
      hi: [.05, .02, -.02], clarity: .28, vig: .28, grain: .04),
  Look('Moody Teal', 'Cinematic',
      expo: -.05, contrast: .3, lift: .03, sat: -.15, vib: .1,
      sh: [-.04, .01, .05], hi: [0, .015, .02], gA: [-.05, 0, .04],
      vig: .3, grain: .05),
  Look('Warm Cinema', 'Cinematic',
      contrast: .3, lift: .03, temp: .2, sat: -.05, vib: .15,
      sh: [0, -.005, .03], hi: [.05, .02, -.03], vig: .25, grain: .04, clarity: .15),
  Look('Bleach Bypass', 'Cinematic',
      contrast: .5, shoulder: .1, sat: -.35, clarity: .4, vig: .22, grain: .06),
  // ---- Film ----
  Look('Film Portrait', 'Film',
      expo: .03, contrast: .15, lift: .05, shoulder: .3, temp: .1, sat: -.05,
      vib: .2, hi: [.03, .015, 0], sh: [0, .01, .015], grain: .08, vig: .1, skin: .8),
  Look('Film Vivid', 'Film',
      contrast: .22, lift: .02, shoulder: .2, temp: .04, sat: .15, vib: .3,
      bA: [-.02, 0, .03], gA: [0, .02, -.02], grain: .07, vig: .12),
  Look('Film Fade', 'Film',
      lift: .09, contrast: .05, shoulder: .3, temp: .06, sat: -.12,
      hi: [.03, .015, .005], sh: [.01, .02, .03], grain: .07, vig: .1),
  Look('Film Night', 'Film',
      expo: -.02, contrast: .25, temp: -.05, sat: .05, vib: .2,
      sh: [-.01, 0, .04], hi: [.06, 0, -.01], bloom: .35, grain: .08, vig: .2),
  // ---- Vintage ----
  Look('Vintage Chrome', 'Vintage',
      contrast: .18, lift: .06, shoulder: .25, temp: .12, sat: -.2,
      hi: [.04, .02, -.02], sh: [0, .015, .02], grain: .06, vig: .22),
  Look('Polaroid', 'Vintage',
      expo: .04, contrast: .08, lift: .07, shoulder: .25, temp: .1, tint: .04,
      sat: -.05, vib: .15, hi: [.04, .02, 0], sh: [.015, .03, .025],
      grain: .05, vig: .18, bloom: .1),
  Look('70s Warm', 'Vintage',
      contrast: .12, lift: .05, temp: .3, sat: .08, vib: .15,
      hi: [.05, .025, -.02], sh: [.03, 0, -.01], grain: .06, vig: .2),
  Look('Faded Memory', 'Vintage',
      lift: .1, contrast: -.05, shoulder: .3, temp: .08, sat: -.25,
      grain: .06, vig: .15),
  // ---- Nature ----
  Look('Vivid Nature', 'Nature',
      contrast: .22, shoulder: .15, temp: .03, sat: .1, vib: .45, clarity: .25,
      gA: [0, .03, -.03], bA: [-.03, 0, .04], vig: .1),
  Look('Deep Blue', 'Nature',
      contrast: .25, shoulder: .15, temp: -.06, sat: .1, vib: .35, clarity: .2,
      bA: [-.04, 0, .05], vig: .1),
  Look('Golden Hour', 'Nature',
      expo: .02, contrast: .22, temp: .35, vib: .3, hi: [.06, .025, -.03],
      sh: [.02, 0, .01], bloom: .22, vig: .2, clarity: .1, skin: .6),
  Look('Misty Morning', 'Nature',
      expo: .05, contrast: -.1, lift: .08, shoulder: .3, temp: -.04, sat: -.12,
      vib: .1, bloom: .35, clarity: -.08, sh: [.005, .015, .025]),
  Look('Tropical Pop', 'Nature',
      contrast: .2, shoulder: .15, temp: .05, sat: .15, vib: .45, clarity: .18,
      gA: [-.02, .03, 0], bA: [-.04, .01, .03]),
  // ---- Night ----
  Look('Neon Night', 'Night',
      expo: -.03, contrast: .35, sat: .12, vib: .4, sh: [-.015, -.01, .05],
      hi: [.05, -.005, .04], bloom: .4, vig: .3, clarity: .15, grain: .04),
  Look('City Clean', 'Night',
      expo: .04, contrast: .22, shoulder: .2, temp: -.03, vib: .25,
      clarity: .25, vig: .12),
  Look('Night Boost', 'Night',
      expo: .1, contrast: .15, lift: .02, shoulder: .25, temp: -.02, vib: .3,
      clarity: .15),
  // ---- B&W ----
  Look('Classic B&W', 'B&W',
      bw: 1, contrast: .3, lift: .01, shoulder: .2, clarity: .2, grain: .05, vig: .15),
  Look('High Contrast B&W', 'B&W',
      bw: 1, contrast: .55, clarity: .35, grain: .06, vig: .22),
  Look('Soft B&W', 'B&W',
      bw: 1, contrast: .08, lift: .05, shoulder: .3, clarity: -.06, bloom: .2,
      grain: .04, vig: .1),
  Look('Silver Film', 'B&W',
      bw: 1, contrast: .22, lift: .04, hi: [.01, .012, .02], sh: [0, 0, .012],
      grain: .09, vig: .18),
  Look('Warm Sepia', 'B&W',
      bw: 1, contrast: .2, lift: .04, hi: [.06, .035, -.01], sh: [.03, .012, -.03],
      grain: .05, vig: .2),
  // ---- Mood ----
  Look('Pastel Dream', 'Mood',
      expo: .07, contrast: -.1, lift: .08, shoulder: .3, tint: .04, sat: -.1,
      vib: .25, hi: [.03, .01, .03], sh: [.02, .01, .03], bloom: .3, clarity: -.1),
  Look('Dreamy Glow', 'Mood',
      expo: .05, shoulder: .35, lift: .05, temp: .05, vib: .2,
      hi: [.03, .012, .012], bloom: .55, clarity: -.15, vig: .1),
  Look('Peach Soft', 'Mood',
      expo: .05, contrast: .02, lift: .05, temp: .18, tint: .03, sat: -.05,
      vib: .2, hi: [.04, .015, 0], bloom: .25, clarity: -.08, skin: .9),
  Look('Lavender Haze', 'Mood',
      contrast: .05, lift: .07, temp: -.05, tint: .08, vib: .2,
      sh: [.02, 0, .04], hi: [.035, .01, .035], bloom: .3),
];

// ---------- حالت ----------
final look = LookState();

class LookState extends ChangeNotifier {
  String name = '';
  double amt = 1.0;
  final Set<String> favs = {};
  final List<String> recent = [];
  bool get active => name.isNotEmpty && cur != null;
  Look? get cur {
    if (name.isEmpty) return null;
    for (final l in lookDefs) {
      if (l.name == name) return l;
    }
    return null;
  }

  void setName(String n) {
    name = n;
    if (n.isNotEmpty) {
      recent.remove(n);
      recent.insert(0, n);
      if (recent.length > 8) recent.removeLast();
    }
    notifyListeners();
  }

  void clear() => setName('');
  void ping() => notifyListeners();
  void toggleFav(String n) {
    if (favs.contains(n)) {
      favs.remove(n);
    } else {
      favs.add(n);
    }
    notifyListeners();
  }
}

// ---------- اصل گریڈنگ انجن ----------
img.Image applyLook(img.Image im, Look l, double k, int seed) {
  final w = im.width, h = im.height;
  img.Image? bl;
  if (l.clarity != 0 || l.bloom > 0) {
    final s4 = img.copyResize(im,
        width: math.max(48, w ~/ 4), interpolation: img.Interpolation.average);
    bl = img.copyResize(img.gaussianBlur(s4, radius: 5),
        width: w, height: h, interpolation: img.Interpolation.linear);
  }
  final rnd = math.Random(seed);
  final cx = w / 2, cy = h / 2;
  final hd = math.sqrt(cx * cx + cy * cy);
  final hue = l.hasHue;

  for (final p in im) {
    final r0 = p.r / 255.0, g0 = p.g / 255.0, b0 = p.b / 255.0;
    var r = r0, g = g0, b = b0;

    // سفید توازن اور ایکسپوژر
    r = r * (1 + l.temp * 0.12) + l.expo;
    g = g * (1 - l.tint * 0.08) + l.expo;
    b = b * (1 - l.temp * 0.12) + l.expo;

    // ٹون کرو
    final lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    var x = lum < 0 ? 0.0 : (lum > 1 ? 1.0 : lum);
    x = l.lift + x * (1 - l.lift);
    final sc = x * x * (3 - 2 * x);
    x = x + (sc - x) * l.contrast;
    if (x > 0.7) {
      final d = x - 0.7;
      x -= l.shoulder * d * d * 2.2;
    }
    final dL = x - lum;
    r += dL;
    g += dL;
    b += dL;

    // بلیک اینڈ وائٹ
    if (l.bw > 0) {
      final gy = 0.2126 * r + 0.7152 * g + 0.0722 * b;
      r += (gy - r) * l.bw;
      g += (gy - g) * l.bw;
      b += (gy - b) * l.bw;
    }

    // اسپلٹ ٹوننگ
    final cc = x < 0 ? 0.0 : (x > 1 ? 1.0 : x);
    final ws = (1 - cc) * (1 - cc), wh = cc * cc;
    r += l.sh[0] * ws + l.hi[0] * wh;
    g += l.sh[1] * ws + l.hi[1] * wh;
    b += l.sh[2] * ws + l.hi[2] * wh;

    // سیچوریشن اور وائبرینس (جلد محفوظ)
    if (l.bw < 1) {
      final mx = math.max(r, math.max(g, b));
      final mn = math.min(r, math.min(g, b));
      final sat0 =
          mx <= 0.001 ? 0.0 : ((mx - mn) / mx).clamp(0.0, 1.0).toDouble();
      var amt = l.sat + l.vib * (1 - sat0);
      if (amt > 0 && l.skin > 0) {
        final d = r - b;
        var sk = 0.0;
        if (r > g && g > b && d > 0.06 && d < 0.6) {
          final ratio = (g - b) / d;
          if (ratio > 0.2 && ratio < 0.9) sk = 1.0;
        }
        amt *= 1 - sk * l.skin;
      }
      final gy = 0.2126 * r + 0.7152 * g + 0.0722 * b;
      final f = 1 + amt;
      r = gy + (r - gy) * f;
      g = gy + (g - gy) * f;
      b = gy + (b - gy) * f;

      if (hue) {
        final gw = ((g - math.max(r, b)) * 4).clamp(0.0, 1.0).toDouble();
        final bw2 = ((b - math.max(r, g)) * 4).clamp(0.0, 1.0).toDouble();
        r += l.gA[0] * gw + l.bA[0] * bw2;
        g += l.gA[1] * gw + l.bA[1] * bw2;
        b += l.gA[2] * gw + l.bA[2] * bw2;
      }
    }

    // کلیریٹی اور بلوم
    if (bl != null) {
      final q = bl.getPixel(p.x, p.y);
      final qr = q.r / 255.0, qg = q.g / 255.0, qb = q.b / 255.0;
      final lb = 0.2126 * qr + 0.7152 * qg + 0.0722 * qb;
      if (l.clarity != 0) {
        final lc = 0.2126 * r + 0.7152 * g + 0.0722 * b;
        final mid = 4 * lb * (1 - lb);
        final dt = (lc - lb) * l.clarity * (0.4 + 0.6 * mid) * 1.4;
        r += dt;
        g += dt;
        b += dt;
      }
      if (l.bloom > 0) {
        r += l.bloom * math.max(0.0, qr - 0.55) * 0.9;
        g += l.bloom * math.max(0.0, qg - 0.55) * 0.9;
        b += l.bloom * math.max(0.0, qb - 0.55) * 0.9;
      }
    }

    // ونیٹ
    if (l.vig > 0) {
      final dx = p.x - cx, dy = p.y - cy;
      final dn = math.sqrt(dx * dx + dy * dy) / hd;
      final t = ((dn - 0.35) / 0.65).clamp(0.0, 1.0).toDouble();
      final vv = l.vig * t * t * (3 - 2 * t);
      r *= 1 - vv;
      g *= 1 - vv;
      b *= 1 - vv;
    }

    // فلم گرین
    if (l.grain > 0) {
      final lm = 1 - (2 * cc - 1).abs() * 0.5;
      final n = (rnd.nextDouble() - 0.5) * l.grain * 0.5 * lm;
      r += n;
      g += n;
      b += n;
    }

    // شدت
    r = r0 + (r - r0) * k;
    g = g0 + (g - g0) * k;
    b = b0 + (b - b0) * k;
    p.r = cl(r * 255);
    p.g = cl(g * 255);
    p.b = cl(b * 255);
  }
  return im;
}

// ---------- مددگار فنکشن (الگ تھریڈ میں چلتے ہیں) ----------
img.Image sampleImage(int w, int h) {
  final im = img.Image(width: w, height: h);
  final cx = w * 0.5, cy = h * 0.52;
  final rx = w * 0.2, ry = h * 0.24;
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      double r, g, b;
      final t = y / h;
      if (t < 0.45) {
        r = 110 + 90 * t / 0.45;
        g = 170 + 55 * t / 0.45;
        b = 235 + 15 * t / 0.45;
      } else {
        final u = (t - 0.45) / 0.55;
        r = 70 - 30 * u;
        g = 140 - 40 * u;
        b = 60 - 20 * u;
      }
      final dx = (x - cx) / rx, dy = (y - cy) / ry;
      if (dx * dx + dy * dy < 1) {
        final sh = 1 - 0.18 * (dx + 1) / 2;
        r = 224 * sh;
        g = 172 * sh;
        b = 142 * sh;
      } else if (y > h * 0.72 && x > w * 0.1 && x < w * 0.38) {
        r = 205;
        g = 55;
        b = 55;
      } else if ((x - w * 0.82) * (x - w * 0.82) + (y - h * 0.3) * (y - h * 0.3) <
          (w * 0.07) * (w * 0.07)) {
        r = 245;
        g = 215;
        b = 70;
      }
      im.setPixelRgb(x, y, r, g, b);
    }
  }
  return im;
}

img.Image loadSmall(String path, int width) {
  if (path.isEmpty) return sampleImage(width, (width * 1.25).round());
  var im = img.decodeImage(File(path).readAsBytesSync())!;
  im = img.bakeOrientation(im);
  if (im.width > width) {
    im = img.copyResize(im,
        width: width, interpolation: img.Interpolation.average);
  }
  return im;
}

List<Uint8List> renderThumbs(Map<String, dynamic> a) {
  final base = loadSmall(a['path'] as String, 140);
  final names = (a['names'] as List).cast<String>();
  final out = <Uint8List>[];
  for (final n in names) {
    final im = base.clone();
    if (n != 'Original') {
      final l = lookDefs.firstWhere((e) => e.name == n);
      applyLook(im, l, 1.0, 5);
    }
    out.add(Uint8List.fromList(img.encodeJpg(im, quality: 85)));
  }
  return out;
}

Uint8List lookPreviewBytes(Map<String, dynamic> a) {
  final im = loadSmall(a['path'] as String, a['max'] as int);
  final name = a['name'] as String;
  if (name.isNotEmpty) {
    final l = lookDefs.firstWhere((e) => e.name == name);
    applyLook(im, l, (a['k'] as num).toDouble(), 11);
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 88));
}

Uint8List lookBytes(Map<String, dynamic> a) {
  var im = img.decodeImage(a['bytes'] as Uint8List)!;
  im = img.bakeOrientation(im);
  final l = lookDefs.firstWhere((e) => e.name == a['name']);
  applyLook(im, l, (a['k'] as num).toDouble(), a['seed'] as int);
  return Uint8List.fromList(img.encodeJpg(im, quality: 96));
}

Future<Uint8List> lookPass(Uint8List bytes) async {
  final l = look.cur;
  if (l == null) return bytes;
  return compute(lookBytes,
      {'bytes': bytes, 'name': l.name, 'k': look.amt, 'seed': 11});
}

// ---------- اصلی تھمب نیل (آپ کی اپنی تصویر پر) ----------
final Map<String, Uint8List> lookThumbs = {};
final ValueNotifier<int> lookThumbTick = ValueNotifier(0);
String _thumbKey = '#';

Future<void> ensureLookThumbs(File? f) async {
  String key = '';
  if (f != null) {
    try {
      key = '${f.path}|${f.lastModifiedSync().millisecondsSinceEpoch}';
    } catch (_) {}
  }
  if (key == _thumbKey && lookThumbs.isNotEmpty) return;
  _thumbKey = key;
  final names = ['Original', ...lookDefs.map((e) => e.name)];
  try {
    final res = await compute(renderThumbs, {'path': f?.path ?? '', 'names': names});
    lookThumbs.clear();
    for (int i = 0; i < names.length; i++) {
      lookThumbs[names[i]] = res[i];
    }
    lookThumbTick.value++;
  } catch (_) {
    _thumbKey = '#';
  }
}

// ---------- ونیٹ پینٹر (لائیو پریویو) ----------
class VigPainter extends CustomPainter {
  final double v;
  VigPainter(this.v);
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    final hd = math.sqrt(s.width * s.width + s.height * s.height) / 2;
    final a = (v * 0.9).clamp(0.0, 1.0).toDouble();
    final sh = RadialGradient(
      center: Alignment.center,
      radius: hd / math.min(s.width, s.height),
      colors: [const Color.fromRGBO(0, 0, 0, 0), Color.fromRGBO(0, 0, 0, a)],
      stops: const [0.35, 1.0],
    ).createShader(r);
    c.drawRect(r, Paint()..shader = sh);
  }

  @override
  bool shouldRepaint(covariant VigPainter o) => o.v != v;
}

// ---------- Looks اسٹوڈیو ----------
class LooksStudio extends StatefulWidget {
  final File? file;
  const LooksStudio({super.key, this.file});
  @override
  State<LooksStudio> createState() => _LooksStudioState();
}

class _LooksStudioState extends State<LooksStudio> {
  File? f;
  String cat = 'All';
  Uint8List? prev;
  bool busy = false, orig = false, saving = false;
  String note = '';
  int token = 0;
  Uint8List? base;

  @override
  void initState() {
    super.initState();
    f = widget.file ?? lastPhoto();
    ensureLookThumbs(f);
    render();
    loadBase();
  }

  Future<void> loadBase() async {
    final b = await compute(lookPreviewBytes,
        {'path': f?.path ?? '', 'name': '', 'k': 1.0, 'max': 900});
    if (mounted) setState(() => base = b);
  }

  Future<void> render() async {
    final t = ++token;
    setState(() => busy = true);
    final b = await compute(lookPreviewBytes, {
      'path': f?.path ?? '',
      'name': look.name,
      'k': look.amt,
      'max': 900
    });
    if (!mounted || t != token) return;
    setState(() {
      prev = b;
      busy = false;
    });
  }

  void pick(String n) {
    look.setName(n == 'Original' ? '' : n);
    render();
  }

  Future<void> saveCopy() async {
    final file = f;
    if (file == null || !look.active) {
      setState(() => note = 'پہلے کوئی Look چنیں اور تصویر موجود ہو');
      return;
    }
    setState(() {
      saving = true;
      note = '';
    });
    try {
      final out = await compute(lookBytes, {
        'bytes': await file.readAsBytes(),
        'name': look.name,
        'k': look.amt,
        'seed': 11
      });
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
              ensureLookThumbs(f);
              loadBase();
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Looks Studio'),
        actions: [
          GestureDetector(
            onTapDown: (_) => setState(() => orig = true),
            onTapUp: (_) => setState(() => orig = false),
            onTapCancel: () => setState(() => orig = false),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Center(child: Text('Before/After')),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([look, lookThumbTick]),
        builder: (_, __) {
          final cats = <String>[
            'All',
            '★ Favorites',
            'Recent',
            ...lookDefs.map((e) => e.cat).toSet()
          ];
          List<String> names;
          if (cat == 'All') {
            names = ['Original', ...lookDefs.map((e) => e.name)];
          } else if (cat == '★ Favorites') {
            names = look.favs.toList();
          } else if (cat == 'Recent') {
            names = look.recent.toList();
          } else {
            names = lookDefs.where((e) => e.cat == cat).map((e) => e.name).toList();
          }
          final shown = orig ? base : (prev ?? base);
          return Column(children: [
            SizedBox(
              height: 270,
              width: double.infinity,
              child: Stack(alignment: Alignment.center, children: [
                if (shown != null)
                  Image.memory(shown, fit: BoxFit.contain, gaplessPlayback: true),
                if (busy) const CircularProgressIndicator(color: gold),
              ]),
            ),
            Row(children: [
              const SizedBox(width: 12),
              Text(look.active ? look.name : 'Original',
                  style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
              Expanded(
                child: Slider(
                  value: look.amt,
                  onChanged: (v) {
                    look.amt = v;
                    look.ping();
                  },
                  onChangeEnd: (_) => render(),
                ),
              ),
              SizedBox(
                  width: 36,
                  child: Text('${(look.amt * 100).round()}',
                      style: const TextStyle(color: gold))),
            ]),
            SizedBox(
              height: 42,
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
              child: names.isEmpty
                  ? const Center(child: Text('یہاں ابھی کچھ نہیں۔ Look کو دیر تک دبا کر ★ لگائیں'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.72),
                      itemCount: names.length,
                      itemBuilder: (_, i) {
                        final n = names[i];
                        final sel = (n == 'Original' && !look.active) || look.name == n;
                        final tb = lookThumbs[n];
                        return GestureDetector(
                          onTap: () => pick(n),
                          onLongPress: () => n == 'Original' ? null : look.toggleFav(n),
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
                                child: Stack(fit: StackFit.expand, children: [
                                  tb == null
                                      ? const ColoredBox(color: panel)
                                      : Image.memory(tb,
                                          fit: BoxFit.cover, gaplessPlayback: true),
                                  if (look.favs.contains(n))
                                    const Positioned(
                                        top: 3,
                                        right: 3,
                                        child: Icon(Icons.star, color: gold, size: 16)),
                                ]),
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
                      'چنا ہوا Look کیمرے سے لی جانے والی ہر نئی تصویر پر بھی خود لگتا ہے۔ ہٹانے کے لیے Original چنیں۔',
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
