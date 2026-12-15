import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import 'package:image/image.dart' as img;
import 'face.dart';

const bool segInstalled = true;

double _ss(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0).toDouble();
  return t * t * (3 - 2 * t);
}

Future<Uint8List?> segBlur(Uint8List bytes, double amt) async {
  final small = await compute(normalizeBytes, {'bytes': bytes, 'max': 960});
  final dir = await Directory.systemTemp.createTemp('sg');
  final file = File('${dir.path}/s.jpg');
  await file.writeAsBytes(small);
  final seg = SelfieSegmenter(
      mode: SegmenterMode.single, enableRawSizeMask: true);
  SegmentationMask? mask;
  try {
    mask = await seg.processImage(InputImage.fromFilePath(file.path));
  } catch (_) {}
  try {
    await seg.close();
  } catch (_) {}
  try {
    await dir.delete(recursive: true);
  } catch (_) {}
  if (mask == null) return null;
  return compute(blendSeg, {
    'bytes': bytes,
    'mw': mask.width,
    'mh': mask.height,
    'conf': Float32List.fromList(mask.confidences),
    'amt': amt,
  });
}

Uint8List blendSeg(Map<String, dynamic> a) {
  final im = img.decodeImage(a['bytes'] as Uint8List)!;
  final w = im.width, h = im.height;
  final mw = a['mw'] as int, mh = a['mh'] as int;
  final conf = a['conf'] as Float32List;
  final amt = (a['amt'] as num).toDouble();
  final m0 = img.Image(width: mw, height: mh);
  for (int y = 0; y < mh; y++) {
    for (int x = 0; x < mw; x++) {
      final v = (conf[y * mw + x] * 255).clamp(0.0, 255.0).toDouble();
      final p = m0.getPixel(x, y);
      p.r = v;
      p.g = v;
      p.b = v;
    }
  }
  final mm = img.copyResize(img.gaussianBlur(m0, radius: 2),
      width: w, height: h, interpolation: img.Interpolation.linear);
  final sm = img.copyResize(im,
      width: math.max(64, w ~/ 3), interpolation: img.Interpolation.average);
  final bl = img.copyResize(
      img.gaussianBlur(sm, radius: (5 + 9 * amt).round()),
      width: w,
      height: h,
      interpolation: img.Interpolation.linear);
  for (final p in im) {
    final m = _ss(0.3, 0.7, mm.getPixel(p.x, p.y).r / 255.0);
    if (m >= 0.999) continue;
    final q = bl.getPixel(p.x, p.y);
    p.r = p.r * m + q.r * (1 - m);
    p.g = p.g * m + q.g * (1 - m);
    p.b = p.b * m + q.b * (1 - m);
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 96));
}
