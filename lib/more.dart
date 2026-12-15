import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'ar.dart';

void heartEyes(Canvas c, FG g, double t) {
  final k = 1 + 0.12 * math.sin(t * 6);
  for (final e in [g.eL, g.eR]) {
    heart(c, e, g.w * .095 * k, const Color(0xFFFF2D6F), g.roll);
    heart(c, e.translate(-g.w * .03, -g.w * .035), g.w * .025,
        const Color(0xCCFFFFFF), g.roll);
  }
}

void heartRing(Canvas c, FG g, double t) {
  const n = 8;
  for (int i = 0; i < n; i++) {
    final a = t * 1.2 + i * 2 * math.pi / n;
    final back = math.sin(a) < 0;
    final p = g.at(math.cos(a) * .62, -.82 + math.sin(a) * .09);
    heart(c, p, g.w * (.045 + .015 * math.sin(a)),
        Color.fromRGBO(255, 80 + i * 12, 140, back ? .5 : .95), g.roll);
  }
}

void starRing(Canvas c, FG g, double t) {
  const n = 9;
  for (int i = 0; i < n; i++) {
    final a = -t + i * 2 * math.pi / n;
    final back = math.sin(a) < 0;
    final p = g.at(math.cos(a) * .64, -.84 + math.sin(a) * .09);
    star(
        c,
        p,
        g.w * (.04 + .012 * math.sin(a)),
        i.isEven
            ? const Color(0xFFFFE082)
            : Colors.white.withAlpha(back ? 130 : 240),
        g.roll + t);
  }
}

void sparkleCheeks(Canvas c, FG g, double t) {
  for (final s in [-1.0, 1.0]) {
    for (int i = 0; i < 4; i++) {
      final ph = math.sin(t * 3 + i * 1.9 + s);
      final p = g.at(s * (.22 + i * .05), .1 + (i % 2) * .07);
      sparkle(c, p, g.w * (.025 + .015 * ph.abs()),
          i.isEven ? Colors.white : const Color(0xFFFFE082));
    }
  }
}

void jhumka(Canvas c, FG g, double t) {
  const gold = Color(0xFFFFC53D);
  for (final s in [-1.0, 1.0]) {
    final top = g.at(s * .56, .1);
    c.drawCircle(top, g.w * .018, fp(gold));
    final sw = math.sin(t * 2.5 + s) * .02;
    final bell = g.at(s * .56 + sw, .22);
    c.drawLine(
        top,
        bell.translate(0, -g.w * .03),
        Paint()
          ..color = gold
          ..strokeWidth = math.max(1.5, g.w * .01));
    final path = Path()
      ..moveTo(bell.dx - g.w * .05, bell.dy)
      ..quadraticBezierTo(
          bell.dx, bell.dy - g.w * .08, bell.dx + g.w * .05, bell.dy)
      ..lineTo(bell.dx + g.w * .06, bell.dy + g.w * .04)
      ..lineTo(bell.dx - g.w * .06, bell.dy + g.w * .04)
      ..close();
    c.drawPath(path, fp(gold));
    for (int i = -1; i <= 1; i++) {
      c.drawCircle(bell.translate(i * g.w * .04, g.w * .06), g.w * .011,
          fp(const Color(0xFFFFE9A6)));
    }
  }
}

void pearlNecklace(Canvas c, FG g, double t) {
  const n = 13;
  for (int i = 0; i < n; i++) {
    final u = (i / (n - 1)) * 2 - 1;
    final p = g.at(u * .62, .98 + .22 * (1 - u * u));
    final r = g.w * (.032 + .012 * (1 - u.abs()));
    c.drawCircle(p, r, fp(const Color(0xFFF7F3EC)));
    c.drawCircle(p.translate(-r * .3, -r * .3), r * .3, fp(Colors.white));
  }
}

void maangTikka(Canvas c, FG g, double t) {
  const gold = Color(0xFFFFC53D);
  final top = g.at(0, -.66), pend = g.at(0, -.4);
  c.drawLine(
      top,
      pend,
      Paint()
        ..color = gold
        ..strokeWidth = math.max(1.6, g.w * .012));
  for (int i = 1; i < 4; i++) {
    c.drawCircle(Offset.lerp(top, pend, i / 4)!, g.w * .008, fp(gold));
  }
  gem(c, pend.translate(0, g.w * .035), g.w * .04, const Color(0xFFE53870));
  for (final s in [-1.0, 1.0]) {
    c.drawCircle(g.at(s * .08, -.62), g.w * .012, fp(gold));
  }
}

void eidCrescent(Canvas c, FG g, double t) {
  final p = g.at(0, -.92);
  final r = g.w * .2;
  final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: p, radius: r)),
      Path()
        ..addOval(Rect.fromCircle(
            center: p.translate(r * .42, -r * .12), radius: r * .85)));
  c.drawPath(
      moon,
      Paint()
        ..shader = ui.Gradient.linear(p.translate(0, -r), p.translate(0, r),
            const [Color(0xFFFFF0A0), Color(0xFFFFC53D)]));
  star(c, p.translate(r * 1.1, -r * .25), r * .38, const Color(0xFFFFE082),
      g.roll + t * .5);
  final s = 0.7 + 0.3 * math.sin(t * 4);
  sparkle(c, p.translate(-r * 1.2, -r * .6), r * .3 * s, Colors.white);
  sparkle(c, p.translate(r * 1.8, r * .5), r * .22 * s, Colors.white);
}

void pandaEars(Canvas c, FG g, double t) {
  for (final s in [-1.0, 1.0]) {
    c.drawCircle(g.at(s * .5, -.64), g.w * .14, fp(const Color(0xFF1B1B1B)));
  }
  for (final e in [g.eL, g.eR]) {
    c.save();
    c.translate(e.dx, e.dy);
    c.rotate(g.roll + (e == g.eL ? .35 : -.35));
    c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: g.w * .2, height: g.w * .16),
        fp(const Color(0x88000000)));
    c.restore();
  }
  c.drawCircle(g.nose, g.w * .03, fp(const Color(0xFF1B1B1B)));
}

void moustache(Canvas c, FG g, double t) {
  final b = Offset.lerp(g.nose, g.mouth, .45)!;
  c.save();
  c.translate(b.dx, b.dy);
  c.rotate(g.roll);
  final w = g.w;
  final path = Path()
    ..moveTo(0, -w * .01)
    ..cubicTo(-w * .1, -w * .06, -w * .2, -w * .04, -w * .27, w * .03)
    ..cubicTo(-w * .2, 0, -w * .1, w * .03, 0, w * .02)
    ..cubicTo(w * .1, w * .03, w * .2, 0, w * .27, w * .03)
    ..cubicTo(w * .2, -w * .04, w * .1, -w * .06, 0, -w * .01)
    ..close();
  c.drawPath(path, fp(const Color(0xFF2B1B14)));
  c.restore();
}

final List<Stk> moreStickers = [
  Stk('Heart Eyes', 'Love', heartEyes),
  Stk('Heart Ring', 'Love', heartRing),
  Stk('Star Ring', 'Sparkle', starRing),
  Stk('Sparkle Cheeks', 'Sparkle', sparkleCheeks),
  Stk('Jhumka', 'Bridal', jhumka),
  Stk('Pearl Necklace', 'Bridal', pearlNecklace),
  Stk('Maang Tikka', 'Bridal', maangTikka),
  Stk('Eid Crescent', 'Fun', eidCrescent),
  Stk('Panda Ears', 'Animals', pandaEars),
  Stk('Moustache', 'Fun', moustache),
];
