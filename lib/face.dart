import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'main.dart';

// ---------- سلائیڈرز اور رنگ ----------
class FSlider {
  final String key, label;
  const FSlider(this.key, this.label);
}

const List<FSlider> shapeSliders = [
  FSlider('slim', 'Face Slim'),
  FSlider('jaw', 'V-Face / Jawline'),
  FSlider('eyeBig', 'Eye Enlarger'),
  FSlider('noseSlim', 'Nose Slim'),
  FSlider('lipPlump', 'Lip Size'),
];
const List<FSlider> skinSliders = [
  FSlider('fSmooth', 'Face Smooth'),
  FSlider('pore', 'Pore / Wrinkle Soft'),
  FSlider('blemish', 'Blemish / Acne'),
  FSlider('dark', 'Dark Circles'),
  FSlider('foundation', 'Foundation / Even'),
  FSlider('fGlow', 'Skin Glow'),
];
const List<FSlider> makeupSliders = [
  FSlider('lip', 'Lipstick'),
  FSlider('gloss', 'Lip Gloss'),
  FSlider('blush', 'Blush'),
  FSlider('shadow', 'Eyeshadow'),
  FSlider('liner', 'Eyeliner'),
  FSlider('mascara', 'Mascara'),
  FSlider('contour', 'Contour'),
  FSlider('highlight', 'Highlighter'),
];
const List<FSlider> eyeSliders = [
  FSlider('eyeWhite', 'Eye Whitening'),
  FSlider('eyeBright', 'Eye Brightening'),
  FSlider('eyeCol', 'Eye Color Strength'),
  FSlider('teeth', 'Teeth Whitening'),
];
const List<String> faceKeys = [
  'slim', 'jaw', 'eyeBig', 'noseSlim', 'lipPlump',
  'fSmooth', 'pore', 'blemish', 'dark', 'foundation', 'fGlow',
  'lip', 'gloss', 'blush', 'shadow', 'liner', 'mascara', 'contour', 'highlight',
  'eyeWhite', 'eyeBright', 'eyeCol', 'teeth',
];

const Map<String, int> lipColors = {
  'Red': 0xC8102E, 'Pink': 0xE75480, 'Nude': 0xB5705E,
  'Berry': 0x8E2A4F, 'Coral': 0xFF6F61, 'Plum': 0x6A1B4D,
};
const Map<String, int> blushColors = {
  'Pink': 0xFF7A9A, 'Peach': 0xFF9A7A, 'Rose': 0xE0607E,
};
const Map<String, int> shadowColors = {
  'Brown': 0x7B5440, 'Gold': 0xC9A227, 'Pink': 0xD07A9A,
  'Purple': 0x6A4C93, 'Smoky': 0x333333, 'Blue': 0x3A6EA5,
};
const Map<String, int> eyeColors = {
  'Blue': 0x3B82C4, 'Green': 0x3E9B5B, 'Hazel': 0x9A6B2F,
  'Grey': 0x8A9399, 'Brown': 0x5A3A22,
};

class FacePreset {
  final String name;
  final Map<String, double> v;
  final int lip, blush, shadow;
  const FacePreset(this.name, this.v, this.lip, this.blush, this.shadow);
}

const List<FacePreset> facePresets = [
  FacePreset('Natural Makeup', {
    'fSmooth': .3, 'blemish': .4, 'lip': .3, 'blush': .25,
    'shadow': .2, 'liner': .15, 'fGlow': .2, 'eyeBright': .2,
  }, 0xB5705E, 0xFF9A7A, 0x7B5440),
  FacePreset('Bridal', {
    'fSmooth': .5, 'blemish': .5, 'foundation': .4, 'lip': .8, 'gloss': .3,
    'blush': .4, 'shadow': .5, 'liner': .6, 'mascara': .5, 'highlight': .5,
    'fGlow': .3, 'eyeWhite': .3,
  }, 0xC8102E, 0xE0607E, 0xC9A227),
  FacePreset('Party Glam', {
    'fSmooth': .4, 'lip': .6, 'gloss': .4, 'blush': .35, 'shadow': .6,
    'liner': .7, 'mascara': .6, 'contour': .4, 'highlight': .6, 'fGlow': .3,
  }, 0x8E2A4F, 0xFF7A9A, 0x6A4C93),
  FacePreset('Korean Doll', {
    'fSmooth': .6, 'blemish': .4, 'fGlow': .5, 'foundation': .4, 'lip': .4,
    'blush': .45, 'eyeBig': .3, 'slim': .3, 'eyeBright': .3, 'dark': .4,
  }, 0xE75480, 0xFF7A9A, 0xD07A9A),
  FacePreset('Smokey Eyes', {
    'fSmooth': .3, 'lip': .3, 'shadow': .8, 'liner': .8, 'mascara': .6,
    'contour': .3, 'eyeBright': .2,
  }, 0xB5705E, 0xFF9A7A, 0x333333),
  FacePreset('Soft Glam', {
    'fSmooth': .45, 'pore': .35, 'blemish': .45, 'foundation': .25,
    'lip': .45, 'gloss': .25, 'blush': .3, 'shadow': .35, 'liner': .3,
    'mascara': .35, 'highlight': .4, 'fGlow': .35, 'eyeBright': .25,
  }, 0xB5705E, 0xFF9A7A, 0x7B5440),
  FacePreset('K-Beauty Fresh', {
    'fSmooth': .55, 'pore': .4, 'blemish': .45, 'dark': .35,
    'foundation': .3, 'fGlow': .45, 'blush': .3, 'lip': .35,
    'gloss': .25, 'eyeWhite': .2, 'eyeBright': .3,
  }, 0xE75480, 0xFF9A7A, 0xD07A9A),
  FacePreset('Natural Fresh', {
    'fSmooth': .25, 'pore': .25, 'blemish': .3, 'dark': .25,
    'foundation': .15, 'fGlow': .2, 'blush': .15, 'eyeBright': .15,
    'teeth': .15,
  }, 0xB5705E, 0xFF9A7A, 0x7B5440),
  FacePreset('Rose Glow', {
    'fSmooth': .4, 'blemish': .35, 'fGlow': .45, 'blush': .45,
    'lip': .5, 'gloss': .25, 'highlight': .45, 'eyeBright': .25,
  }, 0xE75480, 0xE0607E, 0xD07A9A),
  FacePreset('Studio Portrait', {
    'fSmooth': .35, 'pore': .3, 'blemish': .3, 'foundation': .25,
    'dark': .25, 'fGlow': .25, 'highlight': .3, 'contour': .25,
    'eyeWhite': .15, 'teeth': .15,
  }, 0xB5705E, 0xFF9A7A, 0x7B5440),
];

// ---------- حالت ----------
final face = FaceState();

class FaceState extends ChangeNotifier {
  final Map<String, double> v = {for (final k in faceKeys) k: 0.0};
  int lipColor = 0xC8102E,
      blushColor = 0xFF7A9A,
      shadowColor = 0x7B5440,
      eyeColor = 0x3B82C4;
  String note = '';
  void ping() => notifyListeners();
  bool get active => v.values.any((e) => e > 0.001);
  Map<String, dynamic> params() => {
        ...v,
        'lipColor': lipColor,
        'blushColor': blushColor,
        'shadowColor': shadowColor,
        'eyeColor': eyeColor,
      };
  void reset() {
    for (final k in faceKeys) {
      v[k] = 0.0;
    }
    note = '';
    ping();
  }
}

void applyFacePreset(FacePreset p) {
  for (final k in faceKeys) {
    face.v[k] = p.v[k] ?? 0.0;
  }
  face.lipColor = p.lip;
  face.blushColor = p.blush;
  face.shadowColor = p.shadow;
  face.ping();
}

// ---------- چہرہ پہچاننا ----------
Map<String, dynamic> faceToMap(Face f) {
  final c = <String, List<double>>{};
  f.contours.forEach((k, v) {
    if (v != null) {
      c[k.name] = v.points.expand((p) => [p.x.toDouble(), p.y.toDouble()]).toList();
    }
  });
  final l = <String, List<double>>{};
  f.landmarks.forEach((k, v) {
    if (v != null) l[k.name] = [v.position.x.toDouble(), v.position.y.toDouble()];
  });
  return {
    'box': [f.boundingBox.left, f.boundingBox.top, f.boundingBox.right, f.boundingBox.bottom],
    'c': c,
    'l': l,
  };
}

Future<List<Map<String, dynamic>>> detectFaces(String path) async {
  final d = FaceDetector(
      options: FaceDetectorOptions(
          enableContours: true,
          enableLandmarks: true,
          performanceMode: FaceDetectorMode.accurate));
  try {
    final fs = await d.processImage(InputImage.fromFilePath(path));
    return fs.map(faceToMap).toList();
  } finally {
    await d.close();
  }
}

Future<Uint8List> facePass(Uint8List bytes) async {
  if (!face.active) return bytes;
  final f = File(
      '${Directory.systemTemp.path}/fc_${DateTime.now().microsecondsSinceEpoch}.jpg');
  await f.writeAsBytes(bytes);
  List<Map<String, dynamic>> faces = [];
  String err = '';
  try {
    faces = await detectFaces(f.path);
  } catch (e) {
    err = 'Face detection error: $e';
  }
  try {
    await f.delete();
  } catch (_) {}
  if (err.isNotEmpty) {
    face.note = err;
    return bytes;
  }
  final usable = faces.where((m) => (m['c'] as Map).isNotEmpty).toList();
  if (usable.isEmpty) {
    face.note = faces.isEmpty ? 'چہرہ نہیں ملا' : 'چہرے کے نقطے نہیں ملے';
    return bytes;
  }
  face.note = '${faces.length} چہرہ ملا';
  return compute(processFace, {
    'bytes': bytes,
    'faces': usable,
    'p': face.params(),
  });
}

Uint8List prepSmall(String path) {
  var im = img.decodeImage(File(path).readAsBytesSync())!;
  im = img.bakeOrientation(im);
  if (math.max(im.width, im.height) > 1100) {
    im = im.width >= im.height
        ? img.copyResize(im, width: 1100, interpolation: img.Interpolation.average)
        : img.copyResize(im, height: 1100, interpolation: img.Interpolation.average);
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 92));
}

// ---------- جیومیٹری کے مددگار ----------
class Pt {
  final double x, y;
  const Pt(this.x, this.y);
}

List<double> cc(Map f, String k) {
  final c = f['c'] as Map;
  final l = c[k];
  return l == null ? <double>[] : (l as List).cast<double>();
}

Pt? lm(Map f, String k) {
  final l = (f['l'] as Map)[k];
  if (l == null) return null;
  final a = (l as List).cast<double>();
  return Pt(a[0], a[1]);
}

List<Pt> pts(List<double> f) =>
    [for (int i = 0; i + 1 < f.length; i += 2) Pt(f[i], f[i + 1])];

Pt cen(List<Pt> l) {
  double sx = 0, sy = 0;
  for (final p in l) {
    sx += p.x;
    sy += p.y;
  }
  return Pt(sx / l.length, sy / l.length);
}

List<Pt> scalePts(List<Pt> l, Pt c, double k) =>
    [for (final p in l) Pt(c.x + (p.x - c.x) * k, c.y + (p.y - c.y) * k)];

List<Pt> byX(List<Pt> l, {bool desc = false}) {
  final r = [...l];
  r.sort((a, b) => desc ? b.x.compareTo(a.x) : a.x.compareTo(b.x));
  return r;
}

List<double> bbox(List<Pt> l) {
  double a = 1e9, b = 1e9, c = -1e9, d = -1e9;
  for (final p in l) {
    if (p.x < a) a = p.x;
    if (p.y < b) b = p.y;
    if (p.x > c) c = p.x;
    if (p.y > d) d = p.y;
  }
  return [a, b, c, d];
}

double sstep(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0).toDouble();
  return t * t * (3 - 2 * t);
}

List<Pt> ellPoly(Pt c, double rx, double ry) => [
      for (int i = 0; i < 16; i++)
        Pt(c.x + rx * math.cos(i * math.pi / 8), c.y + ry * math.sin(i * math.pi / 8))
    ];

// ---------- ماسک ----------
class Mk {
  final int x0, y0, w, h;
  final Float32List d;
  Mk(this.x0, this.y0, this.w, this.h) : d = Float32List(w * h);
  double at(int x, int y) {
    final i = x - x0, j = y - y0;
    if (i < 0 || j < 0 || i >= w || j >= h) return 0.0;
    return d[j * w + i];
  }
}

Mk polyMask(List<Pt> p, int iw, int ih, int pad) {
  if (p.length < 3) return Mk(0, 0, 1, 1);
  final b = bbox(p);
  final x0 = math.max(0, b[0].floor() - pad), y0 = math.max(0, b[1].floor() - pad);
  final x1 = math.min(iw - 1, b[2].ceil() + pad), y1 = math.min(ih - 1, b[3].ceil() + pad);
  if (x1 < x0 || y1 < y0) return Mk(0, 0, 1, 1);
  final m = Mk(x0, y0, x1 - x0 + 1, y1 - y0 + 1);
  final n = p.length;
  for (int y = y0; y <= y1; y++) {
    final yc = y + 0.5;
    final xs = <double>[];
    for (int i = 0; i < n; i++) {
      final a = p[i], c = p[(i + 1) % n];
      if ((a.y <= yc && c.y > yc) || (c.y <= yc && a.y > yc)) {
        xs.add(a.x + (yc - a.y) / (c.y - a.y) * (c.x - a.x));
      }
    }
    xs.sort();
    for (int k = 0; k + 1 < xs.length; k += 2) {
      final xa = math.max(x0, xs[k].ceil()), xb = math.min(x1, xs[k + 1].floor());
      for (int x = xa; x <= xb; x++) {
        m.d[(y - y0) * m.w + (x - x0)] = 1.0;
      }
    }
  }
  return m;
}

void blurMk(Mk m, int r) {
  if (r < 1 || m.w < 2 || m.h < 2) return;
  final w = m.w, h = m.h;
  final t = Float32List(w * h);
  final k = (2 * r + 1).toDouble();
  for (int y = 0; y < h; y++) {
    double s = 0;
    for (int x = -r; x <= r; x++) {
      s += m.d[y * w + math.min(w - 1, math.max(0, x))];
    }
    for (int x = 0; x < w; x++) {
      t[y * w + x] = s / k;
      s += m.d[y * w + math.min(w - 1, x + r + 1)] - m.d[y * w + math.max(0, x - r)];
    }
  }
  for (int x = 0; x < w; x++) {
    double s = 0;
    for (int y = -r; y <= r; y++) {
      s += t[math.min(h - 1, math.max(0, y)) * w + x];
    }
    for (int y = 0; y < h; y++) {
      m.d[y * w + x] = s / k;
      s += t[math.min(h - 1, y + r + 1) * w + x] - t[math.max(0, y - r) * w + x];
    }
  }
}

void subMk(Mk base, Mk cut) {
  for (int j = 0; j < base.h; j++) {
    for (int i = 0; i < base.w; i++) {
      base.d[j * base.w + i] *= 1 - cut.at(base.x0 + i, base.y0 + j);
    }
  }
}

void paintMk(img.Image im, Mk m, void Function(img.Pixel, double) f) {
  for (int y = 0; y < m.h; y++) {
    for (int x = 0; x < m.w; x++) {
      final w = m.d[y * m.w + x];
      if (w < 0.02) continue;
      f(im.getPixel(m.x0 + x, m.y0 + y), w);
    }
  }
}

void ell(img.Image im, Pt c, double rx, double ry, Mk? lim,
    void Function(img.Pixel, double) f) {
  final x0 = math.max(0, (c.x - rx).floor()), x1 = math.min(im.width - 1, (c.x + rx).ceil());
  final y0 = math.max(0, (c.y - ry).floor()), y1 = math.min(im.height - 1, (c.y + ry).ceil());
  for (int y = y0; y <= y1; y++) {
    for (int x = x0; x <= x1; x++) {
      final dx = (x - c.x) / rx, dy = (y - c.y) / ry;
      final d = dx * dx + dy * dy;
      if (d >= 1) continue;
      var w = 1 - d;
      w = w * w;
      if (lim != null) w *= lim.at(x, y);
      if (w < 0.004) continue;
      f(im.getPixel(x, y), w);
    }
  }
}

// ---------- پکسل کے مددگار ----------
double lumOf(img.Pixel px) => 0.299 * px.r + 0.587 * px.g + 0.114 * px.b;

void mix(img.Pixel px, double tr, double tg, double tb, double a) {
  final r = px.r.toDouble(), g = px.g.toDouble(), b = px.b.toDouble();
  px.r = cl(r + (tr - r) * a);
  px.g = cl(g + (tg - g) * a);
  px.b = cl(b + (tb - b) * a);
}

void tint(img.Pixel px, int col, double a,
    {double lo = 0.55, double hi = 1.25, double ref = 150}) {
  final k = (lumOf(px) / ref).clamp(lo, hi).toDouble();
  mix(px, ((col >> 16) & 255) * k, ((col >> 8) & 255) * k, (col & 255) * k, a);
}

img.Image blurOf(img.Image c, double rad) {
  final half = img.copyResize(c,
      width: math.max(8, c.width ~/ 2),
      height: math.max(8, c.height ~/ 2),
      interpolation: img.Interpolation.average);
  final g = img.gaussianBlur(half, radius: math.max(1, rad.round()));
  return img.copyResize(g,
      width: c.width, height: c.height, interpolation: img.Interpolation.linear);
}

void band(img.Image im, List<Pt> upper, double th, int col, double a) {
  final poly = [
    ...upper,
    ...[for (final q in upper.reversed) Pt(q.x, q.y - th)]
  ];
  final m = polyMask(poly, im.width, im.height, 3);
  blurMk(m, 1);
  paintMk(
      im,
      m,
      (px, w) => mix(px, ((col >> 16) & 255).toDouble(), ((col >> 8) & 255).toDouble(),
          (col & 255).toDouble(), a * w));
}

void bil(img.Image s, double x, double y, List<double> o) {
  final cx = x.clamp(0.0, s.width - 1.001).toDouble();
  final cy = y.clamp(0.0, s.height - 1.001).toDouble();
  final x0 = cx.floor(), y0 = cy.floor();
  final fx = cx - x0, fy = cy - y0;
  final a = s.getPixel(x0, y0), b = s.getPixel(x0 + 1, y0);
  final c = s.getPixel(x0, y0 + 1), d = s.getPixel(x0 + 1, y0 + 1);
  double ch(double va, double vb, double vc, double vd) =>
      (va * (1 - fx) + vb * fx) * (1 - fy) + (vc * (1 - fx) + vd * fx) * fy;
  o[0] = ch(a.r.toDouble(), b.r.toDouble(), c.r.toDouble(), d.r.toDouble());
  o[1] = ch(a.g.toDouble(), b.g.toDouble(), c.g.toDouble(), d.g.toDouble());
  o[2] = ch(a.b.toDouble(), b.b.toDouble(), c.b.toDouble(), d.b.toDouble());
}

// ---------- رنگ اور میک اپ ----------
void faceColor(img.Image im, Map f, double Function(String) g, Map p) {
  final W = im.width, H = im.height;
  final oval = pts(cc(f, 'face'));
  if (oval.length < 8) return;
  final fc = cen(oval);
  final ob = bbox(oval);
  final fw = ob[2] - ob[0], fh = ob[3] - ob[1];
  if (fw < 40 || fh < 40) return;

  final eyes = [pts(cc(f, 'leftEye')), pts(cc(f, 'rightEye'))]
      .where((e) => e.length >= 6)
      .toList();
  final ut = byX(pts(cc(f, 'upperLipTop')));
  final lb = byX(pts(cc(f, 'lowerLipBottom')), desc: true);
  final ub = byX(pts(cc(f, 'upperLipBottom')));
  final lt = byX(pts(cc(f, 'lowerLipTop')), desc: true);
  final hasLips = ut.length >= 3 && lb.length >= 3;
  final hasInner = ub.length >= 3 && lt.length >= 3;
  final outerLip = hasLips ? [...ut, ...lb] : <Pt>[];
  final innerLip = hasInner ? [...ub, ...lt] : <Pt>[];

  final cheeks = <Pt>[];
  final lcP = lm(f, 'leftCheek'), rcP = lm(f, 'rightCheek');
  if (lcP != null) cheeks.add(lcP);
  if (rcP != null) cheeks.add(rcP);
  if (cheeks.isEmpty) {
    for (final e in eyes) {
      final ec = cen(e);
      cheeks.add(Pt(ec.x, ec.y + fh * 0.22));
    }
  }

  final smooth = g('fSmooth'), pore = g('pore'), blem = g('blemish');
  final found = g('foundation'), glow = g('fGlow');
  final blush = g('blush'), contour = g('contour'), hl = g('highlight');
  final needBlur = smooth > 0 || pore > 0 || blem > 0 || found > 0 || glow > 0;
  final needSkin = needBlur || blush > 0 || contour > 0 || hl > 0;

  // جلد کا ماسک (آنکھ، بھنویں، ہونٹ، ناک کے نیچے کا حصہ نکال کر)
  Mk? skinMk;
  if (needSkin) {
    final sm = polyMask(scalePts(oval, fc, 0.97), W, H, 6);
    blurMk(sm, math.max(1, (fw * 0.015).round()));
    for (final e in eyes) {
      final m = polyMask(scalePts(e, cen(e), 1.5), W, H, 6);
      blurMk(m, 2);
      subMk(sm, m);
    }
    for (final side in ['left', 'right']) {
      final bt = byX(pts(cc(f, '${side}EyebrowTop')));
      final bb = byX(pts(cc(f, '${side}EyebrowBottom')), desc: true);
      if (bt.length >= 2 && bb.length >= 2) {
        final poly = [...bt, ...bb];
        final m = polyMask(scalePts(poly, cen(poly), 1.15), W, H, 6);
        blurMk(m, 2);
        subMk(sm, m);
      }
    }
    if (hasLips) {
      final m = polyMask(scalePts(outerLip, cen(outerLip), 1.2), W, H, 6);
      blurMk(m, 2);
      subMk(sm, m);
    }
    final nbp = pts(cc(f, 'noseBottom'));
    if (nbp.length >= 2) {
      final m = polyMask(ellPoly(cen(nbp), fw * 0.09, fw * 0.05), W, H, 6);
      blurMk(m, 3);
      subMk(sm, m);
    }
    skinMk = sm;
  }

  // جلد کی صفائی (چہرے کے اندر)
  final bx = math.max(0, (ob[0] - fw * 0.05).floor());
  final by = math.max(0, (ob[1] - fh * 0.05).floor());
  final bw = math.min(W, (ob[2] + fw * 0.05).ceil()) - bx;
  final bh = math.min(H, (ob[3] + fh * 0.05).ceil()) - by;
  if (skinMk != null && needBlur && bw > 16 && bh > 16) {
    final crop = img.copyCrop(im, x: bx, y: by, width: bw, height: bh);
    final mid = blurOf(crop, fw * 0.006);
    final big = blurOf(crop, fw * 0.02);
    for (int y = by; y < by + bh; y++) {
      for (int x = bx; x < bx + bw; x++) {
        final sw = skinMk.at(x, y);
        if (sw < 0.02) continue;
        final px = im.getPixel(x, y);
        var r = px.r.toDouble(), gg = px.g.toDouble(), b = px.b.toDouble();
        final m = mid.getPixel(x - bx, y - by);
        final mr = m.r.toDouble(), mg = m.g.toDouble(), mb = m.b.toDouble();
        final q = big.getPixel(x - bx, y - by);
        final br = q.r.toDouble(), bg = q.g.toDouble(), bb = q.b.toDouble();
        if (smooth > 0 || pore > 0) {
          final dm = ((r - mr).abs() + (gg - mg).abs() + (b - mb).abs()) / 3;
          final th = pore > 0 ? 40.0 : 28.0;
          final e = 1 - (dm / th).clamp(0.0, 1.0).toDouble();
          final k = (smooth * 0.85 + pore * 0.95).clamp(0.0, 1.0).toDouble() * sw * e;
          r += (mr - r) * k;
          gg += (mg - gg) * k;
          b += (mb - b) * k;
        }
        if (blem > 0) {
          final l = 0.299 * r + 0.587 * gg + 0.114 * b;
          final lb2 = 0.299 * br + 0.587 * bg + 0.114 * bb;
          final red = r - (gg + b) / 2, redB = br - (bg + bb) / 2;
          final spot = (math.max(0.0, lb2 - l - 5) / 28 + math.max(0.0, red - redB - 6) / 36)
              .clamp(0.0, 1.0)
              .toDouble();
          final k = blem * sw * spot;
          r += (br - r) * k;
          gg += (bg - gg) * k;
          b += (bb - b) * k;
        }
        if (found > 0) {
          final et = found * sw * 0.8;
          final l0 = 0.299 * r + 0.587 * gg + 0.114 * b;
          final lq = 0.299 * br + 0.587 * bg + 0.114 * bb;
          r = l0 + (r - l0) * (1 - et) + (br - lq) * et;
          gg = l0 + (gg - l0) * (1 - et) + (bg - lq) * et;
          b = l0 + (b - l0) * (1 - et) + (bb - lq) * et;
          final add = found * sw * 10;
          r += add;
          gg += add;
          b += add;
        }
        if (glow > 0) {
          final k = glow * sw * 0.45;
          r += k * (br * (255 - cl(r)) / 255);
          gg += k * (bg * (255 - cl(gg)) / 255);
          b += k * (bb * (255 - cl(b)) / 255);
        }
        px.r = cl(r);
        px.g = cl(gg);
        px.b = cl(b);
      }
    }
  }

  // ڈارک سرکلز
  final dark = g('dark');
  if (dark > 0) {
    for (final e in eyes) {
      final ec = cen(e);
      final eb = bbox(e);
      final ew = eb[2] - eb[0];
      ell(im, Pt(ec.x, ec.y + ew * 0.34), ew * 0.8, ew * 0.3, null, (px, w) {
        final l0 = lumOf(px);
        final a = dark * w;
        final r = px.r.toDouble(), gr = px.g.toDouble(), b = px.b.toDouble();
        px.r = cl(r + 32 * a + (l0 - r) * 0.25 * a);
        px.g = cl(gr + 30 * a + (l0 - gr) * 0.25 * a);
        px.b = cl(b + 26 * a + (l0 - b) * 0.25 * a);
      });
    }
  }

  // بلش
  if (blush > 0 && skinMk != null) {
    final bc = p['blushColor'] as int;
    for (final c in cheeks) {
      ell(im, c, fw * 0.17, fw * 0.11, skinMk,
          (px, w) => tint(px, bc, blush * 0.5 * w, lo: 0.7, hi: 1.2, ref: 170));
    }
  }

  // کنٹور اور ہائی لائٹر
  if (skinMk != null && (contour > 0 || hl > 0)) {
    if (contour > 0) {
      final inner = polyMask(scalePts(oval, fc, 0.78), W, H, 6);
      blurMk(inner, math.max(1, (fw * 0.07).round()));
      final y0 = math.max(0, ob[1].floor()), y1 = math.min(H - 1, ob[3].ceil());
      final x0 = math.max(0, ob[0].floor()), x1 = math.min(W - 1, ob[2].ceil());
      for (int y = y0; y <= y1; y++) {
        final wy = 0.35 + 0.65 * sstep(fc.y - fh * 0.2, fc.y + fh * 0.3, y.toDouble());
        for (int x = x0; x <= x1; x++) {
          final w = skinMk.at(x, y) * (1 - inner.at(x, y));
          if (w < 0.02) continue;
          final d = contour * 0.3 * w * wy;
          final px = im.getPixel(x, y);
          px.r = cl(px.r * (1 - d * 0.85));
          px.g = cl(px.g * (1 - d * 0.95));
          px.b = cl(px.b * (1 - d));
        }
      }
    }
    if (hl > 0) {
      final nbr = pts(cc(f, 'noseBridge'));
      if (nbr.length >= 2) {
        ell(im, cen(nbr), fw * 0.05, fh * 0.16, skinMk,
            (px, w) => mix(px, 255, 252, 245, hl * 0.3 * w));
      }
      for (final c in cheeks) {
        ell(im, Pt(c.x, c.y - fh * 0.07), fw * 0.1, fw * 0.05, skinMk,
            (px, w) => mix(px, 255, 252, 245, hl * 0.25 * w));
      }
      ell(im, Pt(fc.x, ob[1] + fh * 0.18), fw * 0.18, fh * 0.07, skinMk,
          (px, w) => mix(px, 255, 252, 245, hl * 0.2 * w));
    }
  }

  // ہونٹ
  final lipS = g('lip'), gloss = g('gloss');
  if ((lipS > 0 || gloss > 0) && hasLips) {
    final om = polyMask(outerLip, W, H, 6);
    final lbb = bbox(outerLip);
    if (hasInner) {
      final ib = bbox(innerLip);
      if ((ib[3] - ib[1]) > (lbb[3] - lbb[1]) * 0.12) {
        subMk(om, polyMask(innerLip, W, H, 6));
      }
    }
    blurMk(om, math.max(1, ((lbb[2] - lbb[0]) * 0.025).round()));
    final lc = p['lipColor'] as int;
    paintMk(im, om, (px, w) {
      if (lipS > 0) tint(px, lc, lipS * 0.85 * w);
      if (gloss > 0) {
        final l = lumOf(px);
        if (l > 110) {
          mix(px, 255, 250, 250,
              gloss * 0.5 * w * ((l - 110) / 145).clamp(0.0, 1.0).toDouble());
        }
      }
    });
  }

  // آنکھوں کا میک اپ
  final shadowS = g('shadow'), linerS = g('liner'), mascS = g('mascara');
  if (shadowS > 0 || linerS > 0 || mascS > 0) {
    final sc = p['shadowColor'] as int;
    for (final e in eyes) {
      final ec = cen(e);
      final eb = bbox(e);
      final ew = eb[2] - eb[0];
      final upper = byX(e.where((q) => q.y <= ec.y + ew * 0.02).toList());
      if (upper.length < 3) continue;
      if (shadowS > 0) {
        final poly = [
          ...upper,
          ...[for (final q in upper.reversed) Pt(q.x, q.y - ew * 0.5)]
        ];
        final m = polyMask(poly, W, H, 6);
        blurMk(m, math.max(1, (ew * 0.12).round()));
        paintMk(im, m,
            (px, w) => tint(px, sc, shadowS * 0.6 * w, lo: 0.6, hi: 1.2, ref: 170));
      }
      if (linerS > 0) band(im, upper, ew * 0.07 * (0.7 + linerS), 0x1A1212, linerS * 0.9);
      if (mascS > 0) band(im, upper, ew * 0.11, 0x0D0A0A, mascS * 0.75);
    }
  }

  // آنکھوں کی سفیدی، چمک اور رنگ
  final eW = g('eyeWhite'), eB = g('eyeBright'), eC = g('eyeCol');
  if (eW > 0 || eB > 0 || eC > 0) {
    final ecol = p['eyeColor'] as int;
    for (final e in eyes) {
      final ec = cen(e);
      final eb = bbox(e);
      final ew = eb[2] - eb[0];
      final m = polyMask(scalePts(e, ec, 0.92), W, H, 3);
      blurMk(m, math.max(1, (ew * 0.03).round()));
      final ri = ew * 0.2;
      for (int y = 0; y < m.h; y++) {
        for (int x = 0; x < m.w; x++) {
          final a = m.d[y * m.w + x];
          if (a < 0.02) continue;
          final xx = m.x0 + x, yy = m.y0 + y;
          final px = im.getPixel(xx, yy);
          final r = px.r.toDouble(), gr = px.g.toDouble(), b = px.b.toDouble();
          final l = lumOf(px);
          final sat = math.max(r, math.max(gr, b)) - math.min(r, math.min(gr, b));
          if (eC > 0) {
            final d = math.sqrt((xx - ec.x) * (xx - ec.x) + (yy - ec.y) * (yy - ec.y)) / ri;
            if (d < 1.2 && l > 25 && l < 175 && !(sat < 40 && l > 120)) {
              final edge = 1 - sstep(0.8, 1.2, d);
              tint(px, ecol, eC * 0.85 * edge * a, lo: 0.45, hi: 1.5, ref: 100);
            }
          }
          if (eW > 0 && l > 110 && sat < 70) mix(px, 255, 255, 255, eW * 0.55 * a);
          if (eB > 0) {
            final k = eB * a;
            px.r = cl(128 + (px.r.toDouble() + 20 * k - 128) * (1 + 0.12 * k));
            px.g = cl(128 + (px.g.toDouble() + 20 * k - 128) * (1 + 0.12 * k));
            px.b = cl(128 + (px.b.toDouble() + 20 * k - 128) * (1 + 0.12 * k));
          }
        }
      }
    }
  }

  // دانت
  final teethS = g('teeth');
  if (teethS > 0 && hasInner && hasLips) {
    final ib = bbox(innerLip), lbb = bbox(outerLip);
    final mouthW = lbb[2] - lbb[0];
    if ((ib[3] - ib[1]) > mouthW * 0.06) {
      final m = polyMask(scalePts(innerLip, cen(innerLip), 0.88), W, H, 3);
      blurMk(m, math.max(1, (mouthW * 0.01).round()));
      paintMk(im, m, (px, w) {
        final r = px.r.toDouble(), gr = px.g.toDouble(), b = px.b.toDouble();
        final l = lumOf(px);
        final mx = math.max(r, math.max(gr, b)), mn = math.min(r, math.min(gr, b));
        if (l > 95 && (r - b) < 110 && (mx - mn) < 120) {
          mix(px, l + 32, l + 32, l + 40, 0.75 * teethS * w);
        }
      });
    }
  }
}

// ---------- چہرے کی شکل (وارپ) ----------
void faceWarp(img.Image im, Map f, double Function(String) g) {
  final slim = g('slim'), jaw = g('jaw'), eyeBig = g('eyeBig');
  final noseS = g('noseSlim'), lipP = g('lipPlump');
  if (slim + jaw + eyeBig + noseS + lipP <= 0) return;
  final W = im.width, H = im.height;
  final oval = pts(cc(f, 'face'));
  if (oval.length < 8) return;
  final fc = cen(oval);
  final ob = bbox(oval);
  final fw = ob[2] - ob[0], fh = ob[3] - ob[1];
  if (fw < 40 || fh < 40) return;

  final rx0 = math.max(0, (ob[0] - fw * 0.3).floor());
  final ry0 = math.max(0, (ob[1] - fh * 0.3).floor());
  final rx1 = math.min(W, (ob[2] + fw * 0.3).ceil());
  final ry1 = math.min(H, (ob[3] + fh * 0.3).ceil());
  final rw = rx1 - rx0, rh = ry1 - ry0;
  if (rw < 20 || rh < 20) return;
  final src = img.copyCrop(im, x: rx0, y: ry0, width: rw, height: rh);

  final ctrl = <List<double>>[];
  if (slim > 0 || jaw > 0) {
    for (final q in oval) {
      final wy = ((q.y - (fc.y - fh * 0.05)) / (fh * 0.55)).clamp(0.0, 1.0).toDouble();
      if (wy <= 0) continue;
      final dx = q.x - fc.x, dy = q.y - fc.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1) continue;
      final mag = fw * (slim * 0.075 * wy + jaw * 0.1 * wy * wy);
      ctrl.add([q.x, q.y, dx / len * mag, dy / len * mag * 0.6]);
    }
  }
  final sig = fw * 0.16;
  final inv = 1 / (2 * sig * sig);
  final cut2 = 9 * sig * sig;

  final bulges = <List<double>>[];
  if (eyeBig > 0) {
    for (final e in [pts(cc(f, 'leftEye')), pts(cc(f, 'rightEye'))]) {
      if (e.length < 6) continue;
      final ec = cen(e);
      final eb = bbox(e);
      bulges.add([ec.x, ec.y, (eb[2] - eb[0]) * 1.25, eyeBig * 0.45]);
    }
  }
  if (lipP > 0) {
    final ut = pts(cc(f, 'upperLipTop')), lb = pts(cc(f, 'lowerLipBottom'));
    if (ut.length >= 3 && lb.length >= 3) {
      final all = [...ut, ...lb];
      final lc = cen(all);
      final lbx = bbox(all);
      bulges.add([lc.x, lc.y, (lbx[2] - lbx[0]) * 0.75, lipP * 0.35]);
    }
  }
  final nosePts = [...pts(cc(f, 'noseBottom')), ...pts(cc(f, 'noseBridge'))];
  final hasNose = noseS > 0 && nosePts.length >= 2;
  final nc = hasNose ? cen(nosePts) : const Pt(0, 0);
  final rn = fw * 0.15, rhn = fw * 0.17;

  final o = <double>[0, 0, 0];
  for (int y = ry0; y < ry1; y++) {
    for (int x = rx0; x < rx1; x++) {
      double sx = 0, sy = 0;
      if (ctrl.isNotEmpty && y > fc.y - fh * 0.15) {
        double ax = 0, ay = 0;
        for (final c in ctrl) {
          final dx = x - c[0], dy = y - c[1];
          final d2 = dx * dx + dy * dy;
          if (d2 > cut2) continue;
          final e = math.exp(-d2 * inv);
          ax += c[2] * e;
          ay += c[3] * e;
        }
        sx += ax;
        sy += ay;
      }
      for (final bl in bulges) {
        final dx = x - bl[0], dy = y - bl[1];
        final r2 = (dx * dx + dy * dy) / (bl[2] * bl[2]);
        if (r2 < 1) {
          final k = bl[3] * (1 - r2) * (1 - r2);
          sx -= dx * k;
          sy -= dy * k;
        }
      }
      if (hasNose) {
        final ddx = (x - nc.x) / rn, ddy = (y - nc.y) / rhn;
        if (ddx.abs() < 1 && ddy.abs() < 1) {
          final w = (1 - ddx * ddx) * (1 - ddy * ddy);
          sx += (x - nc.x) * noseS * 0.25 * w;
        }
      }
      if (sx.abs() + sy.abs() < 0.25) continue;
      bil(src, x + sx - rx0, y + sy - ry0, o);
      final px = im.getPixel(x, y);
      px.r = o[0];
      px.g = o[1];
      px.b = o[2];
    }
  }
}

// ---------- الگ تھریڈ میں مکمل کام ----------
Uint8List processFace(Map<String, dynamic> a) {
  final im = img.decodeImage(a['bytes'] as Uint8List)!;
  final faces = (a['faces'] as List).cast<Map>();
  final p = a['p'] as Map;
  double g(String k) => (p[k] as num?)?.toDouble() ?? 0.0;
  for (int i = 0; i < faces.length && i < 3; i++) {
    final f = faces[i];
    if ((f['c'] as Map).isEmpty) continue;
    faceColor(im, f, g, p);
    faceWarp(im, f, g);
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 96));
}

// ---------- فیس اسٹوڈیو ----------
class FaceStudio extends StatefulWidget {
  const FaceStudio({super.key});
  @override
  State<FaceStudio> createState() => _FaceStudioState();
}

class _FaceStudioState extends State<FaceStudio>
    with SingleTickerProviderStateMixin {
  late final TabController tc = TabController(length: 5, vsync: this);
  Uint8List? base, out;
  bool busy = false, pending = false, orig = false;

  @override
  void initState() {
    super.initState();
    loadBase();
  }

  @override
  void dispose() {
    tc.dispose();
    super.dispose();
  }

  Future<void> loadBase() async {
    final f = lastPhoto();
    if (f == null) return;
    final b = await compute(prepSmall, f.path);
    if (!mounted) return;
    setState(() => base = b);
    if (face.active) runPreview();
  }

  Future<void> runPreview() async {
    if (busy) {
      pending = true;
      return;
    }
    final b = base;
    if (b == null) return;
    setState(() => busy = true);
    try {
      out = await facePass(b);
    } catch (e) {
      face.note = 'Error: $e';
    }
    busy = false;
    if (mounted) setState(() {});
    if (pending) {
      pending = false;
      runPreview();
    }
  }

  Widget preview() {
    final b = base;
    if (b == null) {
      return const Center(
          child: Text('پہلے کیمرے سے ایک تصویر کھینچیں، پھر یہاں آزمائیں'));
    }
    final shown = orig ? b : (out ?? b);
    return Stack(fit: StackFit.expand, children: [
      ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.memory(shown, fit: BoxFit.contain)),
      if (busy) const Center(child: CircularProgressIndicator(color: gold)),
    ]);
  }

  Widget sliderRow(FSlider s) => Row(children: [
        SizedBox(
            width: 118,
            child: Text(s.label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            value: face.v[s.key]!,
            onChanged: (x) {
              face.v[s.key] = x;
              face.ping();
            },
            onChangeEnd: (_) => runPreview(),
          ),
        ),
        SizedBox(
            width: 30,
            child: Text('${(face.v[s.key]! * 100).round()}',
                style: const TextStyle(color: gold, fontSize: 12))),
      ]);

  Widget colorRow(String title, Map<String, int> m, int cur, void Function(int) set) =>
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: gold, fontSize: 12)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: m.entries
                .map((e) => GestureDetector(
                      onTap: () {
                        set(e.value);
                        face.ping();
                        runPreview();
                      },
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF000000 | e.value),
                          border: Border.all(
                              color: cur == e.value ? gold : Colors.white24,
                              width: cur == e.value ? 3 : 1),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ]),
      );

  Widget list(List<FSlider> l, [List<Widget> extra = const []]) => ListView(
        padding: const EdgeInsets.all(10),
        children: [...l.map(sliderRow), ...extra],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Studio'),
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
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              face.reset();
              out = null;
              setState(() {});
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: face,
        builder: (_, __) => Column(children: [
          SizedBox(
              height: 250,
              child: Padding(padding: const EdgeInsets.all(8), child: preview())),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
                face.note.isEmpty
                    ? 'ایفیکٹس کیمرے کے لائیو پریویو میں نہیں دکھتے؛ تصویر کھینچنے پر لگتے ہیں۔ یہاں آخری تصویر پر آزمائیں۔'
                    : face.note,
                style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ),
          TabBar(
            controller: tc,
            isScrollable: true,
            labelColor: gold,
            indicatorColor: gold,
            tabs: const [
              Tab(text: 'Shape'),
              Tab(text: 'Skin'),
              Tab(text: 'Makeup'),
              Tab(text: 'Eyes & Teeth'),
              Tab(text: 'Presets'),
            ],
          ),
          Expanded(
            child: TabBarView(controller: tc, children: [
              list(shapeSliders),
              list(skinSliders),
              list(makeupSliders, [
                colorRow('Lip color', lipColors, face.lipColor, (c) => face.lipColor = c),
                colorRow('Blush color', blushColors, face.blushColor,
                    (c) => face.blushColor = c),
                colorRow('Eyeshadow color', shadowColors, face.shadowColor,
                    (c) => face.shadowColor = c),
              ]),
              list(eyeSliders, [
                colorRow('Eye color', eyeColors, face.eyeColor, (c) => face.eyeColor = c),
              ]),
              ListView(padding: const EdgeInsets.all(10), children: [
                Wrap(
                  spacing: 8,
                  children: facePresets
                      .map((p) => ActionChip(
                            label: Text(p.name),
                            onPressed: () {
                              applyFacePreset(p);
                              runPreview();
                            },
                          ))
                      .toList(),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
