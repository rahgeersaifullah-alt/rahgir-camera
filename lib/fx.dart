import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'face.dart';
import 'lux.dart';
import 'main.dart';

// ---------- جلد کے فلٹرز ----------
class SkinDef {
  final String name;
  final double br, warm, pink, sat, glow, smooth;
  const SkinDef(this.name,
      {this.br = 0,
      this.warm = 0,
      this.pink = 0,
      this.sat = 1,
      this.glow = 0,
      this.smooth = 0});
}

const List<SkinDef> skinDefs = [
  SkinDef('Porcelain Skin', br: .09, warm: -.05, sat: .85, smooth: .5),
  SkinDef('Glass Skin', br: .07, sat: .9, glow: .5, smooth: .6),
  SkinDef('Peach Skin', warm: .3, pink: .1, br: .03, sat: 1.05),
  SkinDef('Rose Skin', pink: .3, warm: .1, br: .03),
  SkinDef('Golden Glow', warm: .4, br: .05, glow: .4, sat: 1.05),
  SkinDef('Warm Skin', warm: .35),
  SkinDef('Cool Skin', warm: -.3, br: .03),
  SkinDef('Fair Skin', br: .15, sat: .85, smooth: .3),
  SkinDef('Tan Skin', br: -.06, warm: .25, sat: 1.1),
  SkinDef('Bronze Skin', br: -.1, warm: .4, sat: 1.15),
  SkinDef('Soft Pink Skin', pink: .25, br: .06, smooth: .3),
  SkinDef('Natural Skin', br: .02, smooth: .15),
  SkinDef('Radiant Skin', br: .06, glow: .4, sat: 1.05),
  SkinDef('Creamy Skin', br: .06, warm: .15, sat: .9, smooth: .5),
  SkinDef('Fresh Face', br: .05, sat: 1.1, pink: .05),
  SkinDef('Dewy Skin', glow: .6, br: .04, smooth: .3),
  SkinDef('Sun Kissed Skin', warm: .3, pink: .08, sat: 1.1),
  SkinDef('Healthy Glow', warm: .15, pink: .12, br: .04, glow: .3),
  SkinDef('Bright Skin', br: .12, smooth: .2),
  SkinDef('Smooth Complexion', smooth: .85, br: .02),
];

// ---------- روشنی کے ایفیکٹس ----------
class LightDef {
  final String name;
  final double cx, cy, r, str, vig, bloom, lift, cx2, cy2, str2;
  final int cr, cg, cb, c2r, c2g, c2b;
  final bool ring, back;
  const LightDef(this.name, this.cx, this.cy, this.r, this.cr, this.cg, this.cb,
      this.str,
      {this.vig = 0,
      this.bloom = 0,
      this.lift = 0,
      this.ring = false,
      this.back = false,
      this.cx2 = -1,
      this.cy2 = 0,
      this.c2r = 255,
      this.c2g = 255,
      this.c2b = 255,
      this.str2 = 0});
}

const List<LightDef> lightDefs = [
  LightDef('Soft Light', .5, .35, 1.0, 255, 255, 255, .25, bloom: .2),
  LightDef('Ring Light', .5, .45, .6, 255, 255, 255, .35, ring: true, bloom: .15),
  LightDef('Studio Light', .35, .3, 1.1, 255, 255, 255, .35, vig: .2),
  LightDef('Golden Light', .9, .1, 1.3, 255, 190, 80, .45),
  LightDef('Beauty Light', .5, .4, .8, 255, 235, 225, .3, bloom: .3),
  LightDef('Face Light', .5, .4, .6, 255, 255, 255, .3),
  LightDef('Spotlight', .5, .4, .55, 255, 255, 255, .35, vig: .55),
  LightDef('Natural Daylight', .8, .1, 1.3, 255, 250, 235, .3),
  LightDef('Sunset Light', .95, .5, 1.3, 255, 120, 60, .45),
  LightDef('Sunrise Light', .05, .6, 1.3, 255, 170, 110, .4),
  LightDef('Glow Light', .5, .5, 1.0, 255, 240, 200, .25, bloom: .5),
  LightDef('Cinematic Light', .2, .3, 1.2, 80, 170, 200, .25,
      vig: .25, cx2: .9, cy2: .8, c2r: 255, c2g: 150, c2b: 60, str2: .2),
  LightDef('Neon Light', .1, .5, 1.0, 255, 40, 180, .5,
      cx2: .95, cy2: .5, c2r: 40, c2g: 200, c2b: 255, str2: .5),
  LightDef('Backlight', .5, .5, 1.0, 255, 255, 255, .4, back: true),
  LightDef('Softbox Light', .25, .25, 1.0, 255, 255, 255, .3),
  LightDef('Portrait Lighting', .4, .35, .9, 255, 240, 230, .28, vig: .3),
  LightDef('Flash Glow', .5, .5, 1.2, 255, 255, 255, .3, bloom: .35, lift: .05),
  LightDef('Ambient Light', .5, .5, 2.0, 255, 245, 230, .15, lift: .06),
  LightDef('Warm Glow', .5, .6, 1.1, 255, 170, 90, .3),
  LightDef('Dream Light', .5, .4, 1.2, 255, 180, 230, .3, bloom: .5),
  LightDef('Light Leaks', .0, .3, .9, 255, 140, 60, .5,
      cx2: 1.0, cy2: .75, c2r: 255, c2g: 60, c2b: 140, str2: .45),
];

// ---------- خاص ایفیکٹس (ذرات) ----------
class OverDef {
  final String name;
  final int shape, count;
  final double smin, smax, alpha;
  final bool glow;
  final List<int> colors;
  const OverDef(this.name, this.shape, this.count, this.smin, this.smax,
      this.alpha, this.colors,
      {this.glow = false});
}

// شکلیں: 0 نقطہ، 1 چار نوکیلا ستارہ، 2 دل، 3 ہیرا، 4 کنفیٹی، 5 لکیر، 6 پنکھڑی
const List<OverDef> overDefs = [
  OverDef('Sparkles', 1, 40, .008, .02, .95, [0xFFFFFF, 0xFFE082], glow: true),
  OverDef('Glitter', 0, 170, .002, .005, .9, [0xFFFFFF, 0xFFD54F, 0xFFB3D9]),
  OverDef('Stars', 1, 24, .015, .035, .95, [0xFFF176, 0xFFFFFF]),
  OverDef('Hearts', 2, 22, .015, .04, .85, [0xFF4D88, 0xFF80AB, 0xFF1744]),
  OverDef('Floating Hearts', 2, 12, .03, .06, .7, [0xFF80AB, 0xFF4D88]),
  OverDef('Snowfall', 0, 150, .003, .012, .85, [0xFFFFFF]),
  OverDef('Rain Effect', 5, 120, .02, .05, .5, [0xCFE8FF]),
  OverDef('Confetti', 4, 90, .006, .014, .95,
      [0xFF5252, 0xFFD740, 0x40C4FF, 0x69F0AE, 0xE040FB]),
  OverDef('Falling Flowers', 6, 45, .01, .025, .85,
      [0xFFB3C6, 0xFFFFFF, 0xFF8FAB]),
  OverDef('Magic Dust', 1, 60, .004, .012, .9,
      [0xCE93D8, 0x80DEEA, 0xF48FB1], glow: true),
  OverDef('Golden Particles', 0, 90, .003, .012, .85,
      [0xFFD54F, 0xFFB300], glow: true),
  OverDef('Shimmer Effect', 1, 70, .004, .012, .9, [0xFFFFFF, 0xE0E0E0]),
  OverDef('Diamond Effect', 3, 35, .008, .02, .85, [0xFFFFFF, 0xB2EBF2]),
  OverDef('Glow Particles', 0, 35, .01, .03, .45,
      [0xFFCCE5, 0xCCE5FF, 0xFFF4B3], glow: true),
  OverDef('Bokeh Lights', 0, 28, .02, .06, .3,
      [0xFFD180, 0xFFAB91, 0xFFF59D, 0xF8BBD0]),
  OverDef('Lens Flare', 0, 0, 0, 0, 0, []),
];

// ---------- اضافی رنگ فلٹرز ----------
const List<FDef> extraColors = [
  FDef('Sunrise', 'Color+', b: .04, c: 1.05, s: 1.2, w: .35, t: .1),
  FDef('Soft Pink', 'Color+', b: .06, c: .95, s: 1.05, w: .08, t: -.18),
  FDef('Moody', 'Color+', b: -.06, c: 1.25, s: .8, w: -.15, f: .06),
  FDef('Dramatic', 'Color+', b: -.03, c: 1.45, s: 1.1),
  FDef('HDR', 'Color+', b: .02, c: 1.3, s: 1.35),
  FDef('Neon', 'Color+', b: -.04, c: 1.3, s: 1.8, w: -.1, t: -.1),
  FDef('Fade', 'Color+', b: .03, c: .82, s: .85, f: .22),
  FDef('Contrast', 'Color+', c: 1.4),
  FDef('Saturation', 'Color+', s: 1.7),
  FDef('Soft Light', 'Color+', b: .07, c: .9, f: .04),
  FDef('Cinematic', 'Color+', b: -.02, c: 1.25, s: 1.05, w: -.15, t: -.05, f: .04),
  FDef('Sepia', 'Color+', c: .95, s: .15, w: .6, f: .08),
  FDef('Film Grain', 'Color+', c: 1.05, s: .95, f: .08),
  FDef('Pastel Pop', 'Color+', b: .1, c: .78, s: 1.3, f: .1),
];

// ---------- ایفیکٹس کی حالت ----------
class FxPreset {
  final String name, skin, light, over, color;
  final double skinAmt, lightAmt, overAmt, grain;
  FxPreset(this.name, this.skin, this.light, this.over, this.color,
      this.skinAmt, this.lightAmt, this.overAmt, this.grain);
}

final fx = FxState();

class FxState extends ChangeNotifier {
  FxState() {
    face.addListener(notifyListeners);
  }

  FDef? color;
  String colorName = '';
  String skin = '', light = '', over = '';
  double skinAmt = 0.7, lightAmt = 0.8, overAmt = 0.9, grain = 0.0;
  int seed = 7;
  final Set<String> favs = {};
  final List<String> recent = [];
  final List<FxPreset> presets = [];

  void ping() => notifyListeners();
  bool get needsPass =>
      skin.isNotEmpty || light.isNotEmpty || over.isNotEmpty || grain > 0;
  bool get hasOverlay => light.isNotEmpty || over.isNotEmpty;
  bool get active => needsPass || color != null || face.active;

  void touch(String key) {
    recent.remove(key);
    recent.insert(0, key);
    if (recent.length > 10) recent.removeLast();
  }

  void setSkin(String n) {
    skin = n;
    if (n.isNotEmpty) touch('skin:$n');
    ping();
  }

  void setLight(String n) {
    light = n;
    if (n.isNotEmpty) touch('light:$n');
    ping();
  }

  void setOver(String n) {
    over = n;
    if (n.isNotEmpty) touch('fx:$n');
    ping();
  }

  void setColor(String n) {
    colorName = n;
    color = n.isEmpty ? null : extraColors.firstWhere((e) => e.name == n);
    if (n.isNotEmpty) touch('color:$n');
    ping();
  }

  void toggleFav(String key) {
    if (favs.contains(key)) {
      favs.remove(key);
    } else {
      favs.add(key);
    }
    ping();
  }

  void applyKey(String key) {
    final i = key.indexOf(':');
    final t = key.substring(0, i), n = key.substring(i + 1);
    if (t == 'skin') setSkin(n);
    if (t == 'light') setLight(n);
    if (t == 'fx') setOver(n);
    if (t == 'color') setColor(n);
  }

  void reset() {
    skin = '';
    light = '';
    over = '';
    grain = 0;
    colorName = '';
    color = null;
    ping();
  }

  void savePreset() {
    presets.add(FxPreset('Preset ${presets.length + 1}', skin, light, over,
        colorName, skinAmt, lightAmt, overAmt, grain));
    ping();
  }

  void applyPreset(FxPreset p) {
    skin = p.skin;
    light = p.light;
    over = p.over;
    skinAmt = p.skinAmt;
    lightAmt = p.lightAmt;
    overAmt = p.overAmt;
    grain = p.grain;
    colorName = p.color;
    color = p.color.isEmpty
        ? null
        : extraColors.firstWhere((e) => e.name == p.color);
    ping();
  }
}

FDef fxDef() => fx.color ?? app.def;

// ---------- ذرات ----------
class P {
  final double x, y, r, a, rot;
  final int shape, c;
  final bool glow;
  const P(this.x, this.y, this.r, this.a, this.rot, this.shape, this.c, this.glow);
  int get cr => (c >> 16) & 255;
  int get cg => (c >> 8) & 255;
  int get cb => c & 255;
}

List<P> genParticles(OverDef d, int seed) {
  final out = <P>[];
  if (d.name == 'Lens Flare') {
    const cols = [0xFFE9B0, 0xFF9EC8, 0x9ED8FF, 0xB6FFB0, 0xFFFFFF];
    const ts = [.2, .4, .6, .85, 1.05];
    const sz = [.03, .05, .025, .06, .035];
    out.add(const P(.85, .15, .09, .55, 0, 0, 0xFFFFFF, true));
    for (int i = 0; i < 5; i++) {
      out.add(P(.85 - .7 * ts[i], .15 + .7 * ts[i], sz[i], .35, 0, 0, cols[i], false));
    }
    return out;
  }
  final rnd = math.Random(seed);
  for (int i = 0; i < d.count; i++) {
    final u = rnd.nextDouble();
    final r = d.smin + (d.smax - d.smin) * u * u;
    final rot = d.shape == 5
        ? 1.77 + (rnd.nextDouble() - .5) * .08
        : rnd.nextDouble() * math.pi;
    out.add(P(rnd.nextDouble(), rnd.nextDouble(), r,
        d.alpha * (0.6 + 0.4 * rnd.nextDouble()), rot, d.shape,
        d.colors[rnd.nextInt(d.colors.length)], d.glow));
  }
  return out;
}

double shapeCover(int shape, double dx, double dy, double r, double rot) {
  if (shape == 0) {
    final d = math.sqrt(dx * dx + dy * dy) / r;
    if (d >= 1) return 0;
    return d < 0.55 ? 1.0 : 1 - (d - 0.55) / 0.45;
  }
  if (shape == 1) {
    final v = (math.sqrt(dx.abs()) + math.sqrt(dy.abs())) / math.sqrt(r);
    return v >= 1 ? 0 : 1 - v;
  }
  if (shape == 2) {
    final u = dx / (r * 1.1), v = -dy / (r * 1.1) + 0.1;
    final q = u * u + v * v - 1;
    return (q * q * q - u * u * v * v * v) <= 0 ? 1 : 0;
  }
  if (shape == 3) {
    final v = (dx.abs() + dy.abs()) / r;
    return v >= 1 ? 0 : math.min(1.0, (1 - v) * 3);
  }
  final cs = math.cos(rot), sn = math.sin(rot);
  final x = dx * cs + dy * sn, y = -dx * sn + dy * cs;
  if (shape == 4) return (x.abs() <= r && y.abs() <= r * 0.5) ? 1 : 0;
  if (shape == 5) {
    return (x.abs() <= r && y.abs() <= math.max(0.8, r * 0.03)) ? 1 : 0;
  }
  final q = (x / r) * (x / r) + (y / (r * .55)) * (y / (r * .55));
  if (q >= 1) return 0;
  return q < .6 ? 1.0 : (1 - q) / .4;
}

void drawParticle(img.Image im, P p, double amt) {
  final w = im.width, h = im.height;
  final cx = p.x * w, cy = p.y * h, r = p.r * w;
  final ext = (r * 1.3).ceil() + 1;
  final x0 = math.max(0, (cx - ext).floor());
  final x1 = math.min(w - 1, (cx + ext).ceil());
  final y0 = math.max(0, (cy - ext).floor());
  final y1 = math.min(h - 1, (cy + ext).ceil());
  for (int y = y0; y <= y1; y++) {
    for (int x = x0; x <= x1; x++) {
      final cov = shapeCover(p.shape, x - cx, y - cy, r, p.rot);
      if (cov <= 0) continue;
      final a = p.a * amt * cov;
      if (a < 0.003) continue;
      final px = im.getPixel(x, y);
      px.r = px.r + (p.cr - px.r) * a;
      px.g = px.g + (p.cg - px.g) * a;
      px.b = px.b + (p.cb - px.b) * a;
    }
  }
}

// ---------- جلد کا نرم ماسک ----------
img.Image buildSkinMask(img.Image small4, int w, int h) {
  final mm = img.Image(width: small4.width, height: small4.height);
  for (final p in small4) {
    final r = p.r.toDouble(), g = p.g.toDouble(), b = p.b.toDouble();
    final y = 0.299 * r + 0.587 * g + 0.114 * b;
    final cb = 128 - 0.168736 * r - 0.331264 * g + 0.5 * b;
    final cr = 128 + 0.5 * r - 0.418688 * g - 0.081312 * b;
    var sc = rng(cb, 80, 125, 10) * rng(cr, 138, 170, 8);
    if (y < 50) sc *= y / 50;
    final v = sc * 255;
    final q = mm.getPixel(p.x, p.y);
    q.r = v;
    q.g = v;
    q.b = v;
  }
  return img.copyResize(img.gaussianBlur(mm, radius: 3),
      width: w, height: h, interpolation: img.Interpolation.linear);
}

// ---------- ایفیکٹس کی پراسیسنگ (محفوظ تصویر) ----------
Future<Uint8List> fxPass(Uint8List bytes) async {
  var b = bytes;
  if (face.active) b = await facePass(b);
  if (!fx.needsPass) return b;
  return compute(processFx, {
    'bytes': b,
    'skin': fx.skin,
    'skinAmt': fx.skinAmt,
    'light': fx.light,
    'lightAmt': fx.lightAmt,
    'over': fx.over,
    'overAmt': fx.overAmt,
    'grain': fx.grain,
    'seed': fx.seed,
  });
}

Uint8List processFx(Map<String, dynamic> a) {
  final im = img.decodeImage(a['bytes'] as Uint8List)!;
  final skinName = a['skin'] as String;
  final lightName = a['light'] as String;
  final overName = a['over'] as String;
  final skinAmt = (a['skinAmt'] as num).toDouble();
  final lightAmt = (a['lightAmt'] as num).toDouble();
  final overAmt = (a['overAmt'] as num).toDouble();
  final grain = (a['grain'] as num).toDouble();
  final seed = a['seed'] as int;
  final sd = skinName.isEmpty ? null : skinDefs.firstWhere((e) => e.name == skinName);
  final ld = lightName.isEmpty ? null : lightDefs.firstWhere((e) => e.name == lightName);
  final od = overName.isEmpty ? null : overDefs.firstWhere((e) => e.name == overName);
  final w = im.width, h = im.height;
  final hd = math.sqrt(w * w + h * h) / 2;

  final needBs = (sd != null && sd.glow > 0) || (ld != null && ld.bloom > 0);
  img.Image? small4;
  if (sd != null || needBs) {
    small4 = img.copyResize(im,
        width: math.max(64, w ~/ 4), interpolation: img.Interpolation.average);
  }
  img.Image? bs;
  if (needBs && small4 != null) {
    bs = img.copyResize(img.gaussianBlur(small4.clone(), radius: 5),
        width: w, height: h, interpolation: img.Interpolation.linear);
  }
  img.Image? mk;
  if (sd != null && small4 != null) mk = buildSkinMask(small4, w, h);
  img.Image? bf;
  if (sd != null && sd.smooth > 0) {
    final half = img.copyResize(im,
        width: w ~/ 2, height: h ~/ 2, interpolation: img.Interpolation.average);
    bf = img.copyResize(img.gaussianBlur(half, radius: 2),
        width: w, height: h, interpolation: img.Interpolation.linear);
  }

  final lights = <List<double>>[];
  if (ld != null) {
    lights.add([
      ld.cx * w, ld.cy * h, ld.r * w,
      ld.cr.toDouble(), ld.cg.toDouble(), ld.cb.toDouble(),
      ld.str * lightAmt, ld.ring ? 1.0 : 0.0, ld.back ? 1.0 : 0.0
    ]);
    if (ld.cx2 >= 0) {
      lights.add([
        ld.cx2 * w, ld.cy2 * h, ld.r * w,
        ld.c2r.toDouble(), ld.c2g.toDouble(), ld.c2b.toDouble(),
        ld.str2 * lightAmt, 0.0, 0.0
      ]);
    }
  }

  if (sd != null || ld != null || grain > 0) {
    final rnd = math.Random(99);
    final cxm = w / 2, cym = h / 2;
    for (final p in im) {
      var r = p.r.toDouble(), g = p.g.toDouble(), b = p.b.toDouble();
      final x = p.x, y = p.y;

      if (sd != null && mk != null) {
        final sw = mk.getPixel(x, y).r / 255.0 * skinAmt;
        if (sw > 0.02) {
          if (bf != null) {
            final q = bf.getPixel(x, y);
            final qr = q.r.toDouble(), qg = q.g.toDouble(), qb = q.b.toDouble();
            final dm = ((r - qr).abs() + (g - qg).abs() + (b - qb).abs()) / 3;
            final k = sd.smooth * sw * (1 - (dm / 28).clamp(0.0, 1.0).toDouble()) * 0.9;
            r += (qr - r) * k;
            g += (qg - g) * k;
            b += (qb - b) * k;
          }
          final add = sd.br * 60 * sw;
          r += add + sd.warm * 26 * sw + sd.pink * 14 * sw;
          g += add - sd.pink * 10 * sw;
          b += add - sd.warm * 26 * sw + sd.pink * 4 * sw;
          if (sd.sat != 1.0) {
            final l0 = 0.299 * r + 0.587 * g + 0.114 * b;
            final f = 1 + (sd.sat - 1) * sw;
            r = l0 + (r - l0) * f;
            g = l0 + (g - l0) * f;
            b = l0 + (b - l0) * f;
          }
          if (sd.glow > 0 && bs != null) {
            final q = bs.getPixel(x, y);
            r += sd.glow * sw * 0.5 * (q.r.toDouble() * (255 - cl(r)) / 255);
            g += sd.glow * sw * 0.5 * (q.g.toDouble() * (255 - cl(g)) / 255);
            b += sd.glow * sw * 0.5 * (q.b.toDouble() * (255 - cl(b)) / 255);
          }
        }
      }

      if (ld != null) {
        for (final L in lights) {
          final dx = x - L[0], dy = y - L[1];
          final d = math.sqrt(dx * dx + dy * dy) / L[2];
          double al;
          if (L[7] > 0) {
            al = math.max(0.0, 1 - (d - 0.6).abs() / 0.25);
          } else if (L[8] > 0) {
            final dn = math.sqrt((x - cxm) * (x - cxm) + (y - cym) * (y - cym)) / hd;
            al = ((dn - 0.5) / 0.5).clamp(0.0, 1.0).toDouble();
          } else {
            al = math.max(0.0, 1 - d);
          }
          al *= L[6];
          if (al > 0.002) {
            r += (L[3] - r) * al;
            g += (L[4] - g) * al;
            b += (L[5] - b) * al;
          }
        }
        if (ld.vig > 0) {
          final dn = math.sqrt((x - cxm) * (x - cxm) + (y - cym) * (y - cym)) / hd;
          final v = ld.vig * lightAmt * ((dn - 0.35) / 0.65).clamp(0.0, 1.0).toDouble();
          r *= 1 - v;
          g *= 1 - v;
          b *= 1 - v;
        }
        if (ld.lift > 0) {
          final lf = ld.lift * lightAmt;
          r += (255 - r) * lf;
          g += (255 - g) * lf;
          b += (255 - b) * lf;
        }
        if (ld.bloom > 0 && bs != null) {
          final q = bs.getPixel(x, y);
          final bl = ld.bloom * lightAmt * 0.6;
          r += math.max(0.0, q.r.toDouble() - r) * bl;
          g += math.max(0.0, q.g.toDouble() - g) * bl;
          b += math.max(0.0, q.b.toDouble() - b) * bl;
        }
      }

      if (grain > 0) {
        final n = (rnd.nextDouble() - 0.5) * grain * 60;
        r += n;
        g += n;
        b += n;
      }
      p.r = cl(r);
      p.g = cl(g);
      p.b = cl(b);
    }
  }

  if (od != null) {
    for (final p in genParticles(od, seed)) {
      if (p.glow && (p.shape == 0 || p.shape == 1)) {
        drawParticle(im, P(p.x, p.y, p.r * 2.4, p.a * .22, 0, 0, p.c, false), overAmt);
      }
      drawParticle(im, p, overAmt);
    }
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 96));
}

// ---------- لائیو پریویو پینٹر ----------
class FxPainter extends CustomPainter {
  final String light, over;
  final double lightAmt, overAmt;
  final int seed;
  FxPainter(this.light, this.lightAmt, this.over, this.overAmt, this.seed);

  Color col(int r, int g, int b, double a) =>
      Color.fromRGBO(r, g, b, a.clamp(0.0, 1.0).toDouble());

  void paintLight(Canvas c, Size s, LightDef l) {
    final rect = Offset.zero & s;
    final shortest = math.min(s.width, s.height);
    final hd = math.sqrt(s.width * s.width + s.height * s.height) / 2;
    void rad(double cx, double cy, int r, int g, int b, double str) {
      final al = Alignment(cx * 2 - 1, cy * 2 - 1);
      Shader sh;
      if (l.ring) {
        sh = RadialGradient(
          center: al,
          radius: l.r,
          colors: [col(r, g, b, 0), col(r, g, b, 0), col(r, g, b, str * lightAmt), col(r, g, b, 0), col(r, g, b, 0)],
          stops: const [0.0, 0.35, 0.6, 0.85, 1.0],
        ).createShader(rect);
      } else if (l.back) {
        sh = RadialGradient(
          center: Alignment.center,
          radius: hd / shortest,
          colors: [col(r, g, b, 0), col(r, g, b, 0), col(r, g, b, str * lightAmt)],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect);
      } else {
        sh = RadialGradient(
          center: al,
          radius: l.r,
          colors: [col(r, g, b, str * lightAmt), col(r, g, b, 0)],
        ).createShader(rect);
      }
      c.drawRect(rect, Paint()..shader = sh);
    }

    rad(l.cx, l.cy, l.cr, l.cg, l.cb, l.str);
    if (l.cx2 >= 0) rad(l.cx2, l.cy2, l.c2r, l.c2g, l.c2b, l.str2);
    if (l.vig > 0) {
      final sh = RadialGradient(
        center: Alignment.center,
        radius: hd / shortest,
        colors: [col(0, 0, 0, 0), col(0, 0, 0, l.vig * lightAmt)],
        stops: const [0.35, 1.0],
      ).createShader(rect);
      c.drawRect(rect, Paint()..shader = sh);
    }
    if (l.lift > 0) {
      c.drawRect(rect, Paint()..color = col(255, 255, 255, l.lift * lightAmt));
    }
  }

  void paintParticle(Canvas c, Size s, P p) {
    final cx = p.x * s.width, cy = p.y * s.height, r = p.r * s.width;
    final paint = Paint()..color = col(p.cr, p.cg, p.cb, p.a * overAmt);
    if (p.glow) {
      c.drawCircle(
          Offset(cx, cy),
          r * 2.4,
          Paint()
            ..color = col(p.cr, p.cg, p.cb, p.a * overAmt * 0.22)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.9));
    }
    if (p.shape == 0) {
      paint.maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.3);
      c.drawCircle(Offset(cx, cy), r * 0.85, paint);
    } else if (p.shape == 1) {
      final path = Path()
        ..moveTo(cx, cy - r)
        ..quadraticBezierTo(cx, cy, cx + r, cy)
        ..quadraticBezierTo(cx, cy, cx, cy + r)
        ..quadraticBezierTo(cx, cy, cx - r, cy)
        ..quadraticBezierTo(cx, cy, cx, cy - r)
        ..close();
      c.drawPath(path, paint);
    } else if (p.shape == 2) {
      final path = Path()
        ..moveTo(cx, cy + r * 0.9)
        ..cubicTo(cx - r * 1.4, cy - r * 0.1, cx - r * 0.7, cy - r * 1.1, cx, cy - r * 0.35)
        ..cubicTo(cx + r * 0.7, cy - r * 1.1, cx + r * 1.4, cy - r * 0.1, cx, cy + r * 0.9)
        ..close();
      c.drawPath(path, paint);
    } else if (p.shape == 3) {
      final path = Path()
        ..moveTo(cx, cy - r)
        ..lineTo(cx + r, cy)
        ..lineTo(cx, cy + r)
        ..lineTo(cx - r, cy)
        ..close();
      c.drawPath(path, paint);
    } else {
      c.save();
      c.translate(cx, cy);
      c.rotate(p.rot);
      if (p.shape == 4) {
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: 2 * r, height: r), paint);
      } else if (p.shape == 5) {
        paint.strokeWidth = math.max(1.0, r * 0.06);
        c.drawLine(Offset(-r, 0), Offset(r, 0), paint);
      } else {
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: 2 * r, height: 1.1 * r), paint);
      }
      c.restore();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (light.isNotEmpty) {
      paintLight(canvas, size, lightDefs.firstWhere((l) => l.name == light));
    }
    if (over.isNotEmpty) {
      final d = overDefs.firstWhere((e) => e.name == over);
      for (final p in genParticles(d, seed)) {
        paintParticle(canvas, size, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant FxPainter o) => true;
}

// ---------- ایفیکٹس اسٹوڈیو ----------
class EffectsStudio extends StatefulWidget {
  const EffectsStudio({super.key});
  @override
  State<EffectsStudio> createState() => _EffectsStudioState();
}

class _EffectsStudioState extends State<EffectsStudio>
    with SingleTickerProviderStateMixin {
  late final TabController tc = TabController(length: 5, vsync: this);
  bool orig = false;

  @override
  void dispose() {
    tc.dispose();
    super.dispose();
  }

  Widget preview() {
    final f = lastPhoto();
    if (f == null) {
      return const Center(
          child: Text('پہلے کیمرے سے ایک تصویر کھینچیں، پھر یہاں ایفیکٹس نظر آئیں گے'));
    }
    Widget im = Image.file(f,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 700);
    if (!orig) {
      im = ColorFiltered(colorFilter: ColorFilter.matrix(luxPreview()), child: im);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(fit: StackFit.expand, children: [
        im,
        if (!orig && fx.hasOverlay)
          CustomPaint(
              painter: FxPainter(
                  fx.light, fx.lightAmt, fx.over, fx.overAmt, fx.seed)),
      ]),
    );
  }

  Widget amt(String t, double v, void Function(double) f) => Row(children: [
        SizedBox(width: 74, child: Text(t, style: const TextStyle(fontSize: 12))),
        Expanded(
            child: Slider(
                value: v,
                onChanged: (x) {
                  f(x);
                  fx.ping();
                })),
        SizedBox(
            width: 34,
            child: Text('${(v * 100).round()}',
                style: const TextStyle(color: gold))),
      ]);

  Widget chipList(String prefix, List<String> names, String sel,
      void Function(String) pick) {
    return Wrap(spacing: 6, runSpacing: 2, children: [
      ChoiceChip(
          label: const Text('None'),
          selected: sel.isEmpty,
          onSelected: (_) => pick('')),
      ...names.map((n) {
        final key = '$prefix:$n';
        return GestureDetector(
          onLongPress: () => fx.toggleFav(key),
          child: ChoiceChip(
            label: Text(n + (fx.favs.contains(key) ? ' ★' : ''),
                style: const TextStyle(fontSize: 12)),
            selected: sel == n,
            onSelected: (_) => pick(n),
          ),
        );
      }),
    ]);
  }

  Widget note(String t) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(t, style: const TextStyle(fontSize: 11, color: Colors.white54)),
      );

  Widget skinTab() => ListView(padding: const EdgeInsets.all(10), children: [
        chipList('skin', skinDefs.map((e) => e.name).toList(), fx.skin, fx.setSkin),
        amt('Intensity', fx.skinAmt, (x) => fx.skinAmt = x),
        note('جلد کے فلٹرز صرف جلد کے رنگ والے حصوں پر لگتے ہیں اور محفوظ ہونے والی تصویر میں نظر آتے ہیں۔ لائیو پریویو میں یہ ابھی نہیں دکھتے۔ دیر تک دبانے سے ★ لگتا ہے۔'),
      ]);

  Widget lightTab() => ListView(padding: const EdgeInsets.all(10), children: [
        chipList('light', lightDefs.map((e) => e.name).toList(), fx.light, fx.setLight),
        amt('Intensity', fx.lightAmt, (x) => fx.lightAmt = x),
        note('روشنی کے ایفیکٹس کیمرے کے لائیو پریویو میں بھی دکھتے ہیں اور تصویر میں بھی محفوظ ہوتے ہیں۔ Bloom (چمک کا پھیلاؤ) صرف محفوظ تصویر میں آتا ہے۔'),
      ]);

  Widget overTab() => ListView(padding: const EdgeInsets.all(10), children: [
        chipList('fx', overDefs.map((e) => e.name).toList(), fx.over, fx.setOver),
        amt('Intensity', fx.overAmt, (x) => fx.overAmt = x),
        TextButton.icon(
          icon: const Icon(Icons.casino, color: gold),
          label: const Text('Shuffle (ذرات کی جگہ بدلیں)'),
          onPressed: () {
            fx.seed = math.Random().nextInt(1 << 30);
            fx.ping();
          },
        ),
        note('Butterflies، Fire، Smoke اور Rainbow ابھی نہیں بنے۔ یہ ایفیکٹس صرف فوٹو میں محفوظ ہوتے ہیں، ویڈیو میں ابھی نہیں۔'),
      ]);

  Widget colorTab() => ListView(padding: const EdgeInsets.all(10), children: [
        chipList('color', extraColors.map((e) => e.name).toList(), fx.colorName,
            fx.setColor),
        amt('Film Grain', fx.grain, (x) => fx.grain = x),
        note('Color+ فلٹرز لائیو پریویو اور محفوظ تصویر دونوں میں ایک جیسے آتے ہیں۔ باقی 138 فلٹرز کیمرے کی نچلی پٹی اور Filters صفحے میں ہیں۔'),
      ]);

  Widget favTab() => ListView(padding: const EdgeInsets.all(10), children: [
        const Text('★ Favorites', style: TextStyle(color: gold)),
        Wrap(
            spacing: 6,
            children: fx.favs
                .map((k) => ActionChip(
                    label: Text(k.replaceFirst(':', ' · ')),
                    onPressed: () => fx.applyKey(k)))
                .toList()),
        const SizedBox(height: 8),
        const Text('Recently Used', style: TextStyle(color: gold)),
        Wrap(
            spacing: 6,
            children: fx.recent
                .map((k) => ActionChip(
                    label: Text(k.replaceFirst(':', ' · ')),
                    onPressed: () => fx.applyKey(k)))
                .toList()),
        const Divider(),
        Row(children: [
          ElevatedButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Save preset'),
            onPressed: fx.active ? fx.savePreset : null,
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.refresh),
            label: Text(tx('reset')),
            onPressed: fx.reset,
          ),
        ]),
        ...fx.presets.map((p) => ListTile(
              dense: true,
              title: Text(p.name),
              subtitle: Text(
                  [p.skin, p.light, p.over, p.color].where((e) => e.isNotEmpty).join(' + ')),
              onTap: () => fx.applyPreset(p),
              trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    fx.presets.remove(p);
                    fx.ping();
                  }),
            )),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Effects Studio'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.face_retouching_natural, color: gold),
            label: const Text('Face', style: TextStyle(color: gold)),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const FaceStudio())),
          ),
          GestureDetector(
            onTapDown: (_) => setState(() => orig = true),
            onTapUp: (_) => setState(() => orig = false),
            onTapCancel: () => setState(() => orig = false),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Center(child: Text('Before/After')),
            ),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: fx.reset),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([fx, app, lux]),
        builder: (_, __) => Column(children: [
          SizedBox(
              height: 230,
              child: Padding(padding: const EdgeInsets.all(8), child: preview())),
          TabBar(
            controller: tc,
            isScrollable: true,
            labelColor: gold,
            indicatorColor: gold,
            tabs: const [
              Tab(text: 'Skin'),
              Tab(text: 'Light'),
              Tab(text: 'FX'),
              Tab(text: 'Color+'),
              Tab(text: '★ Presets'),
            ],
          ),
          Expanded(
            child: TabBarView(controller: tc, children: [
              skinTab(),
              lightTab(),
              overTab(),
              colorTab(),
              favTab(),
            ]),
          ),
        ]),
      ),
    );
  }
}
