import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rahgir_camera/main.dart' hide main;

const identity = [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];

double lum(img.Image im, int x, int y) =>
    im.getPixel(x, y).luminance.toDouble();

double noiseMetric(img.Image im) {
  double s = 0;
  int n = 0;
  for (int y = 0; y < im.height; y++) {
    for (int x = 0; x < im.width - 1; x++) {
      s += (lum(im, x, y) - lum(im, x + 1, y)).abs();
      n++;
    }
  }
  return s / n;
}

double meanLum(img.Image im) {
  double s = 0;
  for (int y = 0; y < im.height; y++) {
    for (int x = 0; x < im.width; x++) {
      s += lum(im, x, y);
    }
  }
  return s / (im.width * im.height);
}

String writePng(img.Image im) {
  final dir = Directory.systemTemp.createTempSync('rc_test');
  final f = File('${dir.path}/in.png');
  f.writeAsBytesSync(img.encodePng(im));
  return f.path;
}

void main() {
  test('Original filter is the identity matrix', () {
    final m = buildMatrix(allFilters[0], 1);
    for (int i = 0; i < 20; i++) {
      expect(m[i], closeTo(identity[i].toDouble(), 1e-9));
    }
  });

  test('intensity 0 is identity for every filter', () {
    for (final d in allFilters) {
      final m = buildMatrix(d, 0);
      for (int i = 0; i < 20; i++) {
        expect(m[i], closeTo(identity[i].toDouble(), 1e-9), reason: d.name);
      }
    }
  });

  test('100+ filters, unique names, valid matrices', () {
    expect(allFilters.length, greaterThan(100));
    expect(allFilters.map((e) => e.name).toSet().length, allFilters.length);
    for (final d in allFilters) {
      final m = buildMatrix(d, 1);
      expect(m.length, 20);
      expect(m.every((v) => v.isFinite), true, reason: d.name);
      expect(m.sublist(15), [0, 0, 0, 1, 0], reason: d.name);
    }
  });

  test('Clean & Sharp lowers noise and keeps brightness', () {
    final rnd = math.Random(7);
    final im = img.Image(width: 160, height: 160);
    for (int y = 0; y < 160; y++) {
      for (int x = 0; x < 160; x++) {
        final base = 90 + x * 0.5 + y * 0.3;
        im.setPixelRgb(x, y, base + rnd.nextInt(13) - 6,
            base + rnd.nextInt(13) - 6, base + rnd.nextInt(13) - 6);
      }
    }
    final path = writePng(im);
    final job = {...baseJob(path), 'clean': 1, 'cap': 0};
    final out = img.decodeImage(processPhoto(job))!;
    expect(out.width, 160);
    expect(noiseMetric(out), lessThan(noiseMetric(im) * 0.92));
    expect((meanLum(out) - meanLum(im)).abs(), lessThan(3));
  });

  test('Crystal Skin brightens skin tones and keeps size', () {
    final im = img.Image(width: 120, height: 120);
    for (int y = 0; y < 120; y++) {
      for (int x = 0; x < 120; x++) {
        im.setPixelRgb(x, y, 205, 150, 125);
      }
    }
    final path = writePng(im);
    final mode = modes.firstWhere((m) => m.name == 'Crystal Skin');
    final out = img.decodeImage(processPhoto(enhanceJob(path, mode)))!;
    expect(out.width, 120);
    expect(out.height, 120);
    expect(meanLum(out), greaterThan(meanLum(im) + 5));
  });
}
