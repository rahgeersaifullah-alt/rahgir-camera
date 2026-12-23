import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'lux.dart';

const navy = Color(0xFF0A1128);
const panel = Color(0xFF111C3D);
const blue = Color(0xFF2E7BFF);
const gold = Color(0xFFFFC107);

late List<CameraDescription> cams;
late Directory store;
final ValueNotifier<int> galleryTick = ValueNotifier(0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.loadPreferences();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Camera enumeration can fail on devices with a temporarily unavailable
  // camera service. Keep the app launchable and let the camera screen report
  // the unavailable hardware instead of crashing before runApp().
  try {
    cams = await availableCameras();
  } on PlatformException catch (e) {
    cams = <CameraDescription>[];
    debugPrint('Camera discovery unavailable: ${e.code}: ${e.message}');
  } catch (e) {
    cams = <CameraDescription>[];
    debugPrint('Camera discovery failed: $e');
  }
  final docs = await getApplicationDocumentsDirectory();
  store = Directory('${docs.path}/rahgeer');
  await store.create(recursive: true);
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Rahgeer Camera',
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: navy,
      colorScheme: const ColorScheme.dark(primary: blue, secondary: gold),
      appBarTheme: const AppBarTheme(backgroundColor: panel),
    ),
    home: const Splash(),
  ));
}

double cl(double v) => v < 0 ? 0.0 : (v > 255 ? 255.0 : v);
int ci(double v) {
  final r = v.round();
  return r < 0 ? 0 : (r > 255 ? 255 : r);
}

double rng(double v, double lo, double hi, double soft) {
  if (v >= lo && v <= hi) return 1.0;
  final d = v < lo ? lo - v : v - hi;
  return d >= soft ? 0.0 : 1 - d / soft;
}

// ---------- भाषा: English / اردو / हिन्दी ----------
const Map<String, List<String>> tr = {
  'camera': ['Camera', 'کیمرہ', 'कैमरा'],
  'beauty': ['Beauty', 'بیوٹی', 'ब्यूटी'],
  'filters': ['Filters', 'فلٹرز', 'फ़िल्टर'],
  'gallery': ['Gallery', 'گیلری', 'गैलरी'],
  'settings': ['Settings', 'سیٹنگز', 'सेटिंग्स'],
  'photo': ['PHOTO', 'تصویر', 'फ़ोटो'],
  'night': ['NIGHT', 'رات', 'नाइट'],
  'video': ['VIDEO', 'ویڈیو', 'वीडियो'],
  'enhance': ['Enhance', 'بہتر بنائیں', 'सुधारें'],
  'edit': ['Edit Photo', 'ایڈٹ', 'एडिट'],
  'saved': ['Photo saved', 'تصویر محفوظ ہو گئی', 'फ़ोटो सेव हो गई'],
  'busy': ['Processing, please wait...', 'پروسیسنگ ہو رہی ہے...', 'प्रोसेस हो रही है, रुकिए...'],
  'steady': ['Steady', 'مستحکم', 'स्थिर'],
  'shaky': ['Shaking', 'ہل رہا ہے', 'हिल रहा है'],
  'language': ['Language', 'زبان', 'भाषा'],
  'quality': ['Photo Quality', 'تصویر کا معیار', 'फ़ोटो क्वालिटी'],
  'camset': ['Camera', 'کیمرہ', 'कैमरा'],
  'reset': ['Reset', 'ری سیٹ', 'रीसेट'],
};

String tx(String k) {
  final i = app.lang == 'en' ? 0 : (app.lang == 'ur' ? 1 : 2);
  return tr[k]![i];
}

// ---------- सुंदर शीर्षक और पैनल ----------
Widget gtitle(String t) => ShaderMask(
      shaderCallback: (r) =>
          const LinearGradient(colors: [Colors.white, gold]).createShader(r),
      child: Text(t,
          style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Colors.white)),
    );

Widget glass(Widget child) => Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient:
            const LinearGradient(colors: [Color(0xFF14224A), Color(0xFF0D1631)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x442E7BFF)),
      ),
      child: child,
    );

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const LuxHome()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              colors: [Color(0xFF0A1128), Color(0xFF16307A)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter),
        ),
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            builder: (_, v, child) => Opacity(opacity: v, child: child),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.camera, size: 96, color: gold),
              const SizedBox(height: 16),
              ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                    colors: [Colors.white, gold]).createShader(r),
                child: const Text('Rahgeer Camera',
                    style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
              ),
              const SizedBox(height: 8),
              const Text('Capture More... Get Better...',
                  style: TextStyle(color: Colors.white70, letterSpacing: 1)),
            ]),
          ),
        ),
      ),
    );
  }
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
  // Beauty
  FDef('Crystal', 'Beauty', b: .09, c: .97, s: .95, w: .05, f: .02),
  FDef('Fair Bright', 'Beauty', b: .12, c: .92, s: .9, w: .04),
  FDef('Radiant', 'Beauty', b: .08, c: 1.02, s: 1.05, w: .1),
  FDef('Silk', 'Beauty', b: .06, c: .9, s: .92, w: .08, f: .04),
  FDef('Soft Skin', 'Beauty', b: .05, c: .95, s: 1.05, w: .1),
  FDef('Rosy', 'Beauty', b: .04, s: 1.1, w: .25, t: -.1),
  FDef('Porcelain', 'Beauty', b: .08, c: .92, s: .9, w: -.05),
  FDef('Glow', 'Beauty', b: .1, c: .9, s: 1.1, w: .15),
  FDef('Baby Skin', 'Beauty', b: .09, c: .9, s: .95, w: .12),
  FDef('Peach', 'Beauty', b: .05, s: 1.1, w: .3, t: -.05),
  FDef('Milky', 'Beauty', b: .1, c: .88, s: .85, f: .05),
  FDef('Doll', 'Beauty', b: .07, c: .92, s: 1.15, w: .05, t: -.08),
  FDef('Glass Skin', 'Beauty', b: .07, c: .93, s: .92, w: .06, f: .03),
  FDef('Sun Kissed', 'Beauty', b: .04, s: 1.15, w: .35, t: .05),
  // Natural
  FDef('Natural', 'Natural', b: .02, s: 1.05),
  FDef('Fresh', 'Natural', b: .04, c: 1.05, s: 1.15, w: -.05),
  FDef('Clear', 'Natural', c: 1.1, s: 1.1),
  FDef('Daylight', 'Natural', b: .02, c: 1.05, s: 1.1, w: .05),
  FDef('True Color', 'Natural', c: 1.03, s: 1.02),
  FDef('Breeze', 'Natural', b: .03, s: 1.1, w: -.1),
  FDef('Pure', 'Natural', b: .01, c: 1.04),
  // Portrait
  FDef('Portrait', 'Portrait', c: 1.08, s: 1.05, w: .1),
  FDef('Studio', 'Portrait', b: .03, c: 1.15, s: .95),
  FDef('Crisp', 'Portrait', c: 1.2, s: 1.1),
  FDef('Skin Pro', 'Portrait', b: .02, c: 1.05, s: .98, w: .08),
  FDef('Headshot', 'Portrait', b: .02, c: 1.12, s: .92),
  FDef('Soft Focus', 'Portrait', b: .04, c: .9, f: .05),
  FDef('Bokeh Tone', 'Portrait', b: .02, c: 1.1, s: 1.1, w: .05),
  FDef('Studio Soft', 'Portrait', b: .05, c: .98, s: .95),
  // Cinematic
  FDef('Cine Teal', 'Cinematic', c: 1.2, s: 1.1, w: -.3, t: -.1, f: .05),
  FDef('Cine Warm', 'Cinematic', c: 1.15, s: .95, w: .3, f: .08),
  FDef('Drama', 'Cinematic', b: -.04, c: 1.35, s: .85),
  FDef('Blockbuster', 'Cinematic', c: 1.3, s: 1.15, w: -.2, t: -.05),
  FDef('Noir Teal', 'Cinematic', b: -.05, c: 1.25, s: .7, w: -.35),
  FDef('Epic Gold', 'Cinematic', b: -.03, c: 1.2, s: 1.2, w: .35),
  FDef('Teal Orange', 'Cinematic', c: 1.25, s: 1.2, w: .15, t: -.15),
  FDef('Dark Fantasy', 'Cinematic', b: -.08, c: 1.4, s: .8, w: -.2),
  FDef('Vintage Cine', 'Cinematic', c: 1.1, s: .85, w: .25, f: .12),
  // Vintage
  FDef('Vintage', 'Vintage', c: .9, s: .7, w: .3, f: .15),
  FDef('Old Photo', 'Vintage', c: .85, s: .4, w: .45, f: .2),
  FDef('Faded', 'Vintage', c: .8, s: .8, f: .25),
  FDef('Sepia Tone', 'Vintage', c: .95, s: .35, w: .55, f: .1),
  FDef('Aged', 'Vintage', b: -.02, c: .8, s: .55, w: .35, f: .25),
  FDef('Rustic', 'Vintage', c: .9, s: .75, w: .4, t: .05, f: .15),
  // Retro
  FDef('Retro', 'Retro', c: 1.1, s: .9, w: .35, t: .1, f: .1),
  FDef('70s', 'Retro', s: 1.2, w: .4, t: .15),
  FDef('Polaroid', 'Retro', b: .05, c: .9, s: 1.1, w: .2, f: .12),
  FDef('VHS', 'Retro', c: 1.05, s: 1.3, w: -.1, t: .08, f: .12),
  FDef('Disco', 'Retro', c: 1.1, s: 1.6, w: -.15, t: -.2),
  // Film
  FDef('Kodak', 'Film', c: 1.1, s: 1.2, w: .2, f: .05),
  FDef('Fuji', 'Film', c: 1.05, s: 1.1, w: -.1, t: .12, f: .06),
  FDef('Matte', 'Film', c: .85, s: .9, f: .2),
  FDef('Portra', 'Film', b: .03, c: .95, s: .95, w: .12, f: .1),
  FDef('Cinestill', 'Film', c: 1.15, s: 1.1, w: -.25, t: -.05, f: .04),
  FDef('Agfa', 'Film', c: 1.1, s: 1.15, w: .15, t: .1, f: .06),
  FDef('Lomo', 'Film', b: -.03, c: 1.4, s: 1.4, w: .1, f: .05),
  // Romantic
  FDef('Romance', 'Romantic', b: .05, s: 1.1, w: .15, t: -.15),
  FDef('Blush', 'Romantic', b: .06, s: 1.05, w: .1, t: -.1),
  FDef('Love', 'Romantic', b: .04, s: 1.2, w: .2, t: -.2),
  FDef('Rose Gold', 'Romantic', b: .05, w: .3, t: -.12, f: .05),
  FDef('Sweetheart', 'Romantic', b: .06, s: 1.15, w: .1, t: -.18),
  // Warm
  FDef('Warm', 'Warm', w: .35),
  FDef('Cozy', 'Warm', b: .03, s: 1.05, w: .5),
  FDef('Amber', 'Warm', c: 1.05, w: .6),
  FDef('Toasty', 'Warm', c: 1.05, s: 1.1, w: .4),
  FDef('Desert', 'Warm', c: 1.08, s: .9, w: .55),
  FDef('Cinnamon', 'Warm', c: 1.05, s: .95, w: .45, f: .05),
  // Cool
  FDef('Cool', 'Cool', w: -.35),
  FDef('Ice', 'Cool', b: .03, s: .9, w: -.55),
  FDef('Moody Blue', 'Cool', b: -.04, c: 1.15, w: -.4),
  FDef('Arctic', 'Cool', b: .04, c: 1.05, w: -.6),
  FDef('Steel', 'Cool', c: 1.15, s: .6, w: -.3),
  FDef('Frost', 'Cool', b: .05, s: .85, w: -.5, f: .05),
  FDef('Mint', 'Cool', b: .04, w: -.2, t: .15),
  // Sunset
  FDef('Sunset', 'Sunset', c: 1.1, s: 1.3, w: .6, t: .15),
  FDef('Dusk', 'Sunset', b: -.05, s: 1.1, w: .4, t: .25),
  FDef('Afterglow', 'Sunset', b: -.03, s: 1.2, w: .5, t: .2, f: .04),
  FDef('Crimson', 'Sunset', c: 1.1, s: 1.4, w: .7, t: -.1),
  FDef('Blood Orange', 'Sunset', c: 1.15, s: 1.4, w: .8, t: .05),
  // Golden Hour
  FDef('Golden Hour', 'Golden Hour', b: .04, c: 1.05, s: 1.25, w: .55),
  FDef('Honey', 'Golden Hour', s: 1.15, w: .45, f: .05),
  FDef('Sunbeam', 'Golden Hour', b: .05, s: 1.3, w: .5),
  FDef('Marigold', 'Golden Hour', s: 1.35, w: .6, t: .1),
  FDef('Amber Hour', 'Golden Hour', b: .02, s: 1.2, w: .5, f: .04),
  // Night
  FDef('Night', 'Night', b: -.1, c: 1.2, s: .9, w: -.3),
  FDef('Neon Night', 'Night', b: -.06, c: 1.3, s: 1.5, w: -.2, t: .2),
  FDef('City Lights', 'Night', b: -.05, c: 1.25, s: 1.3, w: -.15),
  FDef('Moonlight', 'Night', b: -.08, c: 1.1, s: .8, w: -.45),
  FDef('Midnight', 'Night', b: -.12, c: 1.15, s: .85, w: -.5),
  // Wedding
  FDef('Wedding', 'Wedding', b: .08, c: .9, s: .9, w: .1, f: .05),
  FDef('Bridal', 'Wedding', b: .1, c: .88, s: .85, w: .08),
  FDef('Ivory', 'Wedding', b: .08, s: .8, w: .2, f: .05),
  FDef('Lace', 'Wedding', b: .09, c: .85, s: .75, f: .08),
  // Fashion
  FDef('Fashion', 'Fashion', b: .02, c: 1.2, s: .85),
  FDef('Editorial', 'Fashion', c: 1.25, s: .75),
  FDef('Runway', 'Fashion', b: -.02, c: 1.3, s: .9, w: -.05),
  FDef('Vogue', 'Fashion', b: .02, c: 1.3, s: .8, w: -.03),
  // Artistic
  FDef('Artistic', 'Artistic', c: 1.3, s: 1.4, t: .1, f: .1),
  FDef('Pastel', 'Artistic', b: .08, c: .8, s: 1.2, f: .1),
  FDef('Poster', 'Artistic', c: 1.5, s: 1.5),
  FDef('Comic', 'Artistic', c: 1.6, s: 1.6),
  FDef('Watercolor', 'Artistic', b: .06, c: .75, s: 1.1, f: .15),
  // Black & White
  FDef('B&W', 'Black & White', s: 0),
  FDef('Noir', 'Black & White', b: -.05, c: 1.4, s: 0),
  FDef('Silver', 'Black & White', b: .05, c: .9, s: 0, f: .1),
  FDef('High Key', 'Black & White', b: .12, c: 1.05, s: 0),
  FDef('Grain Mono', 'Black & White', c: 1.25, s: 0, f: .08),
  FDef('Charcoal', 'Black & White', b: -.1, c: 1.5, s: 0),
  FDef('Soft Mono', 'Black & White', b: .05, c: .85, s: 0, f: .05),
  // Dreamy
  FDef('Dreamy', 'Dreamy', b: .08, c: .85, s: 1.1, w: .1, f: .1),
  FDef('Cloud', 'Dreamy', b: .1, c: .8, s: .95, f: .12),
  FDef('Haze', 'Dreamy', b: .06, c: .78, w: .08, f: .18),
  FDef('Fairy', 'Dreamy', b: .08, c: .8, s: 1.1, w: .05, t: -.1, f: .12),
  // Soft Glow
  FDef('Soft Glow', 'Soft Glow', b: .1, c: .88, s: 1.05, w: .08, f: .06),
  // Colorful
  FDef('Vivid', 'Colorful', c: 1.1, s: 1.5),
  FDef('Pop', 'Colorful', c: 1.15, s: 1.8),
  FDef('Candy', 'Colorful', b: .05, s: 1.4, t: -.15),
  FDef('Rainbow', 'Colorful', c: 1.1, s: 2.0),
  FDef('Tropical', 'Colorful', s: 1.6, w: .1, t: .1),
  FDef('Fiesta', 'Colorful', c: 1.1, s: 1.7, w: .15),
  FDef('Jelly', 'Colorful', b: .05, s: 1.5, t: -.1),
  // Travel
  FDef('Travel', 'Travel', c: 1.1, s: 1.2, w: .1),
  FDef('Explorer', 'Travel', c: 1.15, s: 1.15, w: .15, f: .04),
  FDef('Coastal', 'Travel', b: .02, c: 1.05, s: 1.2, w: -.2),
  FDef('Roadtrip', 'Travel', c: 1.12, s: 1.1, w: .2, f: .06),
  FDef('Alpine', 'Travel', c: 1.1, s: 1.15, w: -.15),
  // Nature
  FDef('Forest', 'Nature', c: 1.1, s: 1.25, w: -.1, t: .2),
  FDef('Meadow', 'Nature', b: .02, s: 1.3, w: .05, t: .15),
  FDef('Autumn', 'Nature', s: 1.3, w: .45, t: .05),
  FDef('Spring', 'Nature', b: .03, s: 1.25, w: -.05, t: .12),
  FDef('Moss', 'Nature', b: -.02, c: 1.05, s: 1.1, w: .05, t: .2),
  // Social Media
  FDef('Insta', 'Social Media', c: 1.1, s: 1.2, w: .15, f: .05),
  FDef('Trendy', 'Social Media', b: .04, c: 1.05, s: 1.3, w: .1),
  FDef('Clean Feed', 'Social Media', b: .03, c: 1.08, s: 1.1),
  FDef('Story', 'Social Media', c: 1.15, s: 1.3, w: .1, f: .03),
  FDef('Glow Up', 'Social Media', b: .06, c: 1.05, s: 1.2, w: .1),
  FDef('Aesthetic', 'Social Media', c: .95, s: .9, w: .12, f: .1),
  // Creator / selfie looks (same matrix is used by live preview and saved photos).
  FDef('K-Beauty', 'Beauty', b: .08, c: .92, s: .98, w: .06, f: .03),
  FDef('Soft Glam', 'Beauty', b: .06, c: .96, s: 1.08, w: .12),
  FDef('Peach Glow', 'Beauty', b: .06, c: .94, s: 1.08, w: .2, t: -.06),
  FDef('Dewy Skin', 'Beauty', b: .07, c: .9, s: .95, w: .08, f: .05),
  FDef('Clean Girl', 'Beauty', b: .04, c: 1.02, s: 1.02, w: .04),
  FDef('Blossom', 'Beauty', b: .06, c: .94, s: 1.12, w: .12, t: -.12),
  FDef('Creamy', 'Beauty', b: .08, c: .88, s: .9, w: .12, f: .06),
  FDef('Honey Glow', 'Beauty', b: .05, c: .98, s: 1.12, w: .32),
  FDef('Blush Pop', 'Beauty', b: .04, c: 1.02, s: 1.22, w: .16, t: -.12),
  FDef('Warm Portrait', 'Portrait', b: .03, c: 1.08, s: 1.02, w: .22),
  FDef('Cool Portrait', 'Portrait', b: .02, c: 1.08, s: .96, w: -.2),
  FDef('Mocha', 'Portrait', b: -.02, c: 1.12, s: .88, w: .28),
  FDef('Lavender', 'Romantic', b: .05, c: .94, s: 1.08, w: -.04, t: -.22),
  FDef('Cherry', 'Romantic', b: .02, c: 1.08, s: 1.22, w: .12, t: -.18),
  FDef('Sunset Rose', 'Sunset', b: .03, c: 1.08, s: 1.18, w: .34, t: -.12),
  FDef('Creator Glow', 'Social Media', b: .06, c: 1.06, s: 1.16, w: .12, f: .03),
  FDef('Cafe', 'Vintage', b: .02, c: .96, s: .88, w: .32, f: .08),
  FDef('Dream Skin', 'Dreamy', b: .08, c: .88, s: 1.02, w: .08, f: .08),
  FDef('Pastel Dream', 'Dreamy', b: .1, c: .82, s: 1.12, w: .05, t: -.08, f: .12),
  FDef('Natural Pro', 'Natural', b: .02, c: 1.08, s: 1.04, w: .03),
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

const Map<String, double> cropRatios = {
  '1:1': 1.0,
  '4:5': 0.8,
  '3:4': 0.75,
  '16:9': 16 / 9,
  '9:16': 9 / 16,
};

// ---------- एन्हांस मोड ----------
class EMode {
  final String name, desc;
  final FDef d;
  final double smooth, bright, tone, glow, even, shadow;
  final int clean;
  final bool up;
  const EMode(this.name, this.desc, this.d, this.smooth, this.bright, this.tone,
      this.glow, this.even, this.shadow, this.clean, this.up);
}

const List<EMode> modes = [
  EMode('Crystal Skin', 'साफ़, उजली, शीशे जैसी चमकती त्वचा',
      FDef('x', 'x', b: .05, c: .98, s: 1.02, w: .06),
      .6, .45, .12, .45, .65, .5, 1, false),
  EMode('Soft Baby', 'त्वचा नरम, गोरी और प्यारी',
      FDef('x', 'x', b: .05, c: .95, s: 1.05, w: .1),
      .7, .4, .2, .4, .6, .4, 1, false),
  EMode('Fill Light', 'साया और अंधेरा कम करें',
      FDef('x', 'x', b: .03, s: 1.05),
      0, .1, 0, 0, .35, .85, 1, false),
  EMode('Clear HD', 'साफ़, शार्प, कम नॉइज़',
      FDef('x', 'x', c: 1.08, s: 1.1), 0, 0, 0, 0, 0, 0, 2, false),
  EMode('Portrait Pro', 'हल्की स्मूदिंग और शार्प',
      FDef('x', 'x', c: 1.06, s: 1.05),
      .4, .15, .05, .15, .3, .2, 1, false),
  EMode('HD Upscale 2x', 'छोटी फ़ोटो को बड़ा और साफ़ करें',
      FDef('x', 'x'), 0, 0, 0, 0, 0, 0, 2, true),
  EMode('Night Boost', 'अंधेरी फ़ोटो को रोशन और साफ़ करें',
      FDef('x', 'x', b: .08, c: 1.1, s: 1.1),
      0, 0, 0, 0, .2, .7, 2, false),
  EMode('Scan Document', 'कागज़ जैसा साफ़ स्कैन (सफ़ेद-काला)',
      FDef('x', 'x', b: .08, c: 1.7, s: 0), 0, 0, 0, 0, 0, 0, 2, false),
  EMode('Auto Fix', 'रंग और रोशनी सुधारें',
      FDef('x', 'x', b: .03, c: 1.1, s: 1.15),
      0, 0, 0, .1, 0, .25, 1, false),
];

Map<String, dynamic> baseJob(String path) => {
      'path': path,
      'matrix': buildMatrix(allFilters[0], 1),
      'smooth': 0.0,
      'bright': 0.0,
      'tone': 0.0,
      'glow': 0.0,
      'even': 0.0,
      'shadow': 0.0,
      'stamp': false,
      'text': '',
      'clean': 0,
      'cap': 4000,
      'up': false,
      'auto': false,
      'rot': 0,
      'flip': false,
      'crop': '',
      'over': '',
      'extra': <String>[],
    };

Map<String, dynamic> enhanceJob(String path, EMode m) => {
      ...baseJob(path),
      'matrix': buildMatrix(m.d, 1),
      'smooth': m.smooth,
      'bright': m.bright,
      'tone': m.tone,
      'glow': m.glow,
      'even': m.even,
      'shadow': m.shadow,
      'clean': m.clean,
      'up': m.up,
      'auto': true,
    };

// ---------- साझा स्टेट ----------
const List<String> bKeys = ['smooth', 'bright', 'tone', 'glow', 'even', 'shadow'];

class AppState extends ChangeNotifier {
  String filter = 'Original';
  double intensity = 1;
  String preset = 'Natural';
  String lang = 'en';
  final Map<String, double> beauty = {
    'smooth': 25,
    'bright': 10,
    'tone': 10,
    'glow': 10,
    'even': 25,
    'shadow': 15,
  };
  final Map<String, bool> on = {
    'smooth': true,
    'bright': true,
    'tone': true,
    'glow': true,
    'even': true,
    'shadow': true,
  };
  final Set<String> fav = {};
  final List<String> recent = [];
  bool grid = true, square = false, stamp = false, burst = false, best = false;
  bool steady = false, autoTone = false, keepOrig = false;
  int timer = 0;
  int burstCount = 5;
  bool galleryOldestFirst = false;
  int clean = 1; // 0 बंद, 1 हल्का, 2 तेज़
  int cap = 3000; // फ़ोटो प्रोसेसिंग साइज़ (0 = असली साइज़)
  ResolutionPreset res = ResolutionPreset.max;
  Timer? _saveTimer;
  bool _restoring = false;

  Future<void> loadPreferences() async {
    _restoring = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('rahgeer_camera_settings_v1');
      if (raw == null || raw.isEmpty) return;
      final data = jsonDecode(raw);
      if (data is! Map) return;
      final values = Map<String, dynamic>.from(data);
      final savedFilter = values['filter'];
      if (savedFilter is String && allFilters.any((f) => f.name == savedFilter)) {
        filter = savedFilter;
      }
      final savedLang = values['lang'];
      if (savedLang == 'en' || savedLang == 'ur' || savedLang == 'hi') {
        lang = savedLang as String;
      }
      if (values['intensity'] is num) {
        intensity = (values['intensity'] as num).clamp(0.0, 1.0).toDouble();
      }
      if (values['preset'] is String) preset = values['preset'] as String;
      final savedBeauty = values['beauty'];
      if (savedBeauty is Map) {
        for (final key in bKeys) {
          final value = savedBeauty[key];
          if (value is num) beauty[key] = value.clamp(0.0, 100.0).toDouble();
        }
      }
      final savedOn = values['on'];
      if (savedOn is Map) {
        for (final key in bKeys) {
          if (savedOn[key] is bool) on[key] = savedOn[key] as bool;
        }
      }
      fav
        ..clear()
        ..addAll((values['fav'] is List ? values['fav'] as List : const [])
            .whereType<String>()
            .where((name) => allFilters.any((f) => f.name == name)));
      recent
        ..clear()
        ..addAll((values['recent'] is List ? values['recent'] as List : const [])
            .whereType<String>()
            .where((name) => allFilters.any((f) => f.name == name))
            .take(8));
      bool flag(String key, bool fallback) =>
          values[key] is bool ? values[key] as bool : fallback;
      grid = flag('grid', grid);
      square = flag('square', square);
      stamp = flag('stamp', stamp);
      burst = flag('burst', burst);
      best = flag('best', best);
      steady = flag('steady', steady);
      autoTone = flag('autoTone', autoTone);
      keepOrig = flag('keepOrig', keepOrig);
      galleryOldestFirst = flag('galleryOldestFirst', galleryOldestFirst);
      if (values['timer'] is int) timer = (values['timer'] as int).clamp(0, 15).toInt();
      if (values['burstCount'] is int) {
        final count = values['burstCount'] as int;
        if ([3, 5, 10].contains(count)) burstCount = count;
      }
      if (values['clean'] is int) clean = (values['clean'] as int).clamp(0, 2).toInt();
      if (values['cap'] is int) cap = (values['cap'] as int).clamp(0, 6000).toInt();
      final savedRes = values['res'];
      if (savedRes is String) {
        res = ResolutionPreset.values.firstWhere(
          (item) => item.name == savedRes,
          orElse: () => ResolutionPreset.max,
        );
      }
    } catch (_) {
      // A damaged or older settings record must never prevent camera startup.
    } finally {
      _restoring = false;
    }
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (_restoring) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(_persistPreferences());
    });
  }

  Future<void> _persistPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('rahgeer_camera_settings_v1', jsonEncode({
        'filter': filter,
        'intensity': intensity,
        'preset': preset,
        'lang': lang,
        'beauty': beauty,
        'on': on,
        'fav': fav.toList(),
        'recent': recent,
        'grid': grid,
        'square': square,
        'stamp': stamp,
        'burst': burst,
        'best': best,
        'steady': steady,
        'autoTone': autoTone,
        'keepOrig': keepOrig,
        'timer': timer,
        'burstCount': burstCount,
        'galleryOldestFirst': galleryOldestFirst,
        'clean': clean,
        'cap': cap,
        'res': res.name,
      }));
    } catch (_) {
      // Camera use must continue even if the device storage is unavailable.
    }
  }

  void ping() => notifyListeners();
  FDef get def => allFilters.firstWhere((e) => e.name == filter);
  double bv(String k) => on[k]! ? beauty[k]! / 100 : 0.0;
  bool get beautyOn => bKeys.any((k) => bv(k) > 0);
  bool needs(double zoom) =>
      filter != 'Original' ||
      square ||
      stamp ||
      beautyOn ||
      clean > 0 ||
      autoTone ||
      zoom > 2;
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
    for (int i = 0; i < bKeys.length; i++) {
      beauty[bKeys[i]] = v[i];
      on[bKeys[i]] = true;
    }
    notifyListeners();
  }

  Map<String, dynamic> job(String path, double zoom) => {
        ...baseJob(path),
        'matrix': buildMatrix(def, intensity),
        'smooth': bv('smooth'),
        'bright': bv('bright'),
        'tone': bv('tone'),
        'glow': bv('glow'),
        'even': bv('even'),
        'shadow': bv('shadow'),
        'crop': square ? '1:1' : '',
        'stamp': stamp,
        'text': stampText(),
        'clean': zoom > 2 ? math.max(clean, 2) : clean,
        'cap': cap,
        'auto': autoTone,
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
  l.sort((a, b) => app.galleryOldestFirst
      ? a.lastModifiedSync().compareTo(b.lastModifiedSync())
      : b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  return l;
}

File? lastPhoto() {
  final l = galleryFiles().where((f) => f.path.endsWith('.jpg')).toList();
  return l.isEmpty ? null : l.first;
}

// ---------- सबसे साफ़ फ़ोटो चुनने का स्कोर ----------
List<double> sharpScores(List<String> paths) {
  final out = <double>[];
  for (final p in paths) {
    var im = img.decodeImage(File(p).readAsBytesSync())!;
    im = img.copyResize(im, width: 400, interpolation: img.Interpolation.average);
    double s = 0;
    for (int y = 1; y < im.height - 1; y++) {
      for (int x = 1; x < im.width - 1; x++) {
        final c0 = im.getPixel(x, y).luminance.toDouble();
        final r0 = im.getPixel(x + 1, y).luminance.toDouble();
        final d0 = im.getPixel(x, y + 1).luminance.toDouble();
        s += (c0 - r0).abs() + (c0 - d0).abs();
      }
    }
    out.add(s);
  }
  return out;
}

// ---------- नाइट मोड: कई फ़्रेम का औसत ----------
img.Image stackFrames(img.Image base, List<String> paths) {
  final w = base.width, h = base.height;
  final acc = Uint16List(w * h * 3);
  int n = 1;
  int i = 0;
  for (final p in base) {
    acc[i] = p.r.toInt();
    acc[i + 1] = p.g.toInt();
    acc[i + 2] = p.b.toInt();
    i += 3;
  }
  for (final path in paths) {
    var f = img.decodeImage(File(path).readAsBytesSync());
    if (f == null) continue;
    f = img.bakeOrientation(f);
    if (f.width != w || f.height != h) {
      f = img.copyResize(f,
          width: w, height: h, interpolation: img.Interpolation.average);
    }
    int j = 0;
    for (final p in f) {
      acc[j] += p.r.toInt();
      acc[j + 1] += p.g.toInt();
      acc[j + 2] += p.b.toInt();
      j += 3;
    }
    n++;
  }
  int k = 0;
  for (final p in base) {
    p.r = acc[k] / n;
    p.g = acc[k + 1] / n;
    p.b = acc[k + 2] / n;
    k += 3;
  }
  return base;
}

// ---------- फ़ोटो प्रोसेसिंग (अलग थ्रेड में) ----------
Uint8List processPhoto(Map<String, dynamic> a) {
  var im = img.decodeImage(File(a['path'] as String).readAsBytesSync())!;
  im = img.bakeOrientation(im);
  final cap = a['cap'] as int;
  if (cap > 0 && math.max(im.width, im.height) > cap) {
    im = im.width >= im.height
        ? img.copyResize(im, width: cap, interpolation: img.Interpolation.cubic)
        : img.copyResize(im, height: cap, interpolation: img.Interpolation.cubic);
  }
  final extra = (a['extra'] as List).cast<String>();
  if (extra.isNotEmpty) im = stackFrames(im, extra);
  if (a['up'] == true && math.max(im.width, im.height) <= 2600) {
    im = img.copyResize(im,
        width: im.width * 2,
        height: im.height * 2,
        interpolation: img.Interpolation.cubic);
  }
  final rot = a['rot'] as int;
  if (rot != 0) im = img.copyRotate(im, angle: rot * 90);
  if (a['flip'] == true) {
    im = img.flip(im, direction: img.FlipDirection.horizontal);
  }
  final crop = a['crop'] as String;
  if (crop.isNotEmpty) {
    final r = cropRatios[crop]!;
    int cw = im.width, ch = im.height;
    if (cw / ch > r) {
      cw = (ch * r).round();
    } else {
      ch = (cw / r).round();
    }
    im = img.copyCrop(im,
        x: (im.width - cw) ~/ 2, y: (im.height - ch) ~/ 2, width: cw, height: ch);
  }

  final m = (a['matrix'] as List).cast<double>();
  final smooth = (a['smooth'] as num).toDouble();
  final bright = (a['bright'] as num).toDouble();
  final tone = (a['tone'] as num).toDouble();
  final glow = (a['glow'] as num).toDouble();
  final even = (a['even'] as num).toDouble();
  final shadow = (a['shadow'] as num).toDouble();
  final clean = a['clean'] as int;

  // ऑटो टोन: रोशनी का दायरा फैलाना, अंधेरी फ़ोटो उठाना
  Uint8List? lut;
  if (a['auto'] == true) {
    final th = img.copyResize(im,
        width: 160, interpolation: img.Interpolation.average);
    final hist = List<int>.filled(256, 0);
    double sum = 0;
    for (final p in th) {
      final l = ci(0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b);
      hist[l]++;
      sum += l;
    }
    final total = th.width * th.height;
    int lo = 0, hi = 255, cum = 0;
    for (int i = 0; i < 256; i++) {
      cum += hist[i];
      if (cum >= total * 0.005) {
        lo = i;
        break;
      }
    }
    cum = 0;
    for (int i = 0; i < 256; i++) {
      cum += hist[i];
      if (cum >= total * 0.995) {
        hi = i;
        break;
      }
    }
    if (hi - lo < 60) {
      lo = 0;
      hi = 255;
    }
    final mean = sum / total;
    final gamma = mean < 70 ? 0.74 : (mean < 95 ? 0.82 : (mean > 170 ? 1.1 : 1.0));
    lut = Uint8List(256);
    for (int i = 0; i < 256; i++) {
      var v = ((i - lo) / (hi - lo)).clamp(0.0, 1.0).toDouble();
      v = math.pow(v, gamma).toDouble();
      lut[i] = ci(i * 0.4 + v * 255 * 0.6);
    }
  }

  final needMask =
      smooth > 0 || bright > 0 || tone > 0 || even > 0 || shadow > 0;
  final needSmall = needMask || glow > 0;
  img.Image? small4;
  if (needSmall) {
    small4 = img.copyResize(im,
        width: math.max(64, im.width ~/ 4),
        interpolation: img.Interpolation.average);
  }

  // गहरा ब्लर: ग्लो और रंग बराबर करने के लिए
  img.Image? bs;
  if (small4 != null && (glow > 0 || even > 0)) {
    bs = img.copyResize(img.gaussianBlur(small4.clone(), radius: 5),
        width: im.width, height: im.height, interpolation: img.Interpolation.linear);
  }

  // त्वचा का नरम मास्क (YCbCr रंग से, धीरे-धीरे घटता-बढ़ता)
  img.Image? mk;
  if (needMask && small4 != null) {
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
    mk = img.copyResize(img.gaussianBlur(mm, radius: 3),
        width: im.width, height: im.height, interpolation: img.Interpolation.linear);
  }

  // बारीक ब्लर: नॉइज़ हटाने, शार्प और स्मूदिंग के लिए
  img.Image? bf;
  if (clean > 0 || smooth > 0) {
    final half = img.copyResize(im,
        width: im.width ~/ 2,
        height: im.height ~/ 2,
        interpolation: img.Interpolation.average);
    bf = img.copyResize(img.gaussianBlur(half, radius: 2),
        width: im.width, height: im.height, interpolation: img.Interpolation.linear);
  }
  final thr = clean == 1 ? 10.0 : 16.0;
  final dn = clean == 1 ? 0.5 : 0.7;
  final sh = clean == 1 ? 0.5 : 0.9;

  for (final p in im) {
    var r = p.r.toDouble(), g = p.g.toDouble(), b = p.b.toDouble();
    final sw = mk != null ? mk.getPixel(p.x, p.y).r / 255.0 : 0.0;

    if (bf != null) {
      final q = bf.getPixel(p.x, p.y);
      final qr = q.r.toDouble(), qg = q.g.toDouble(), qb = q.b.toDouble();
      final dr = r - qr, dg = g - qg, db = b - qb;
      final dm = (dr.abs() + dg.abs() + db.abs()) / 3;
      if (clean > 0) {
        final flat = 1 - (dm / thr).clamp(0.0, 1.0).toDouble();
        final amt = -dn * flat + sh * 0.6 * (1 - flat);
        r += dr * amt;
        g += dg * amt;
        b += db * amt;
      }
      if (smooth > 0 && sw > 0.02) {
        final e = 1 - (dm / 28).clamp(0.0, 1.0).toDouble();
        final k = smooth * sw * e * 0.9;
        r += (qr - r) * k;
        g += (qg - g) * k;
        b += (qb - b) * k;
      }
    }

    if (even > 0 && sw > 0.02 && bs != null) {
      final q = bs.getPixel(p.x, p.y);
      final qr = q.r.toDouble(), qg = q.g.toDouble(), qb = q.b.toDouble();
      final et = even * sw * 0.85;
      final l0 = 0.299 * r + 0.587 * g + 0.114 * b;
      final lq = 0.299 * qr + 0.587 * qg + 0.114 * qb;
      r = l0 + (r - l0) * (1 - et) + (qr - lq) * et;
      g = l0 + (g - l0) * (1 - et) + (qg - lq) * et;
      b = l0 + (b - l0) * (1 - et) + (qb - lq) * et;
    }

    if (lut != null) {
      r = lut[ci(r)].toDouble();
      g = lut[ci(g)].toDouble();
      b = lut[ci(b)].toDouble();
    }

    if (shadow > 0) {
      final lum = 0.299 * r + 0.587 * g + 0.114 * b;
      final dk = (255 - lum) / 255;
      final lift = shadow * 70 * dk * dk * (1 + sw);
      r += lift;
      g += lift;
      b += lift;
    }

    if (sw > 0.02) {
      final add = bright * 35 * sw;
      r += add + tone * 12 * sw;
      g += add;
      b += add - tone * 12 * sw;
    }

    var nr = m[0] * r + m[1] * g + m[2] * b + m[4];
    var ng = m[5] * r + m[6] * g + m[7] * b + m[9];
    var nb = m[10] * r + m[11] * g + m[12] * b + m[14];

    if (glow > 0 && bs != null) {
      final q = bs.getPixel(p.x, p.y);
      nr += glow * 0.5 * (q.r.toDouble() * (255 - cl(nr)) / 255);
      ng += glow * 0.5 * (q.g.toDouble() * (255 - cl(ng)) / 255);
      nb += glow * 0.5 * (q.b.toDouble() * (255 - cl(nb)) / 255);
    }
    p.r = cl(nr);
    p.g = cl(ng);
    p.b = cl(nb);
  }

  if (a['stamp'] == true) {
    img.drawString(im, a['text'] as String,
        font: img.arial48,
        x: 30,
        y: im.height - 90,
        color: img.ColorRgb8(255, 200, 0));
  }
  final over = a['over'] as String;
  if (over.isNotEmpty) {
    img.drawString(im, over,
        font: img.arial48,
        x: 30,
        y: im.height - 160,
        color: img.ColorRgb8(255, 255, 255));
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 96));
}

// ---------- पुराना 5-टैब ढांचा (अब LuxHome इस्तेमाल होता है) ----------
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (_, __) => Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [Color(0xFF0A1128), Color(0xFF060A18)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter),
          ),
          child: IndexedStack(index: tab, children: [
            CameraTab(openGallery: () => setState(() => tab = 3)),
            const BeautyTab(),
            const FiltersTab(),
            const GalleryTab(),
            const SettingsTab(),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          backgroundColor: panel,
          indicatorColor: blue,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.camera_alt), label: tx('camera')),
            NavigationDestination(
                icon: const Icon(Icons.face_retouching_natural),
                label: tx('beauty')),
            NavigationDestination(
                icon: const Icon(Icons.auto_awesome), label: tx('filters')),
            NavigationDestination(
                icon: const Icon(Icons.photo_library), label: tx('gallery')),
            NavigationDestination(
                icon: const Icon(Icons.settings), label: tx('settings')),
          ],
        ),
      ),
    );
  }
}

// ---------- पुराना कैमरा टैब (सुरक्षित रखा गया) ----------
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
  int mode = 0; // 0 फ़ोटो, 1 नाइट, 2 वीडियो
  bool rec = false, busy = false;
  int count = 0;
  FlashMode flash = FlashMode.off;
  Offset? focusPt;

  StreamSubscription<AccelerometerEvent>? sub;
  double motion = 0, px = 0, py = 0, pz = 0, tilt = 0;
  int tick = 0;
  bool get isSteady => motion < 0.3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.addListener(onApp);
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
    start();
  }

  @override
  void dispose() {
    sub?.cancel();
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

  Future<void> waitSteady() async {
    if (!app.steady) return;
    for (int i = 0; i < 15 && motion > 0.3; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> saveShot(String path, double z,
      {List<String> extra = const []}) async {
    final dst = '${store.path}/p_${DateTime.now().microsecondsSinceEpoch}.jpg';
    if (app.keepOrig) {
      try {
        await Gal.putImage(path);
      } catch (_) {}
    }
    if (extra.isEmpty && !app.needs(z)) {
      await File(path).copy(dst);
    } else {
      final job = app.job(path, z);
      if (extra.isNotEmpty) {
        job['extra'] = extra;
        job['clean'] = 2;
      }
      final out = await compute(processPhoto, job);
      await File(dst).writeAsBytes(out);
    }
    await Gal.putImage(dst);
    galleryTick.value++;
  }

  Future<void> shoot() async {
    if (busy || c == null) return;
    busy = true;
    setState(() {});
    for (int i = app.timer; i > 0; i--) {
      setState(() => count = i);
      await Future.delayed(const Duration(seconds: 1));
    }
    setState(() => count = 0);
    final z = zoom;
    try {
      try {
        await c!.setFocusMode(FocusMode.auto);
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 200));
      await waitSteady();
      if (mode == 1) {
        msg('फ़ोन स्थिर रखें, 4 फ़ोटो ली जा रही हैं...');
        final paths = <String>[];
        for (int i = 0; i < 4; i++) {
          final f = await c!.takePicture();
          paths.add(f.path);
          await Future.delayed(const Duration(milliseconds: 150));
        }
        msg(tx('busy'));
        await saveShot(paths.first, z, extra: paths.sublist(1));
        msg(tx('saved'));
      } else if (app.burst) {
        for (int i = 0; i < 5; i++) {
          final f = await c!.takePicture();
          await saveShot(f.path, z);
          await Future.delayed(const Duration(milliseconds: 300));
        }
        msg('5 × ${tx('saved')}');
      } else if (app.best) {
        final paths = <String>[];
        for (int i = 0; i < 3; i++) {
          final f = await c!.takePicture();
          paths.add(f.path);
          if (i < 2) await Future.delayed(const Duration(milliseconds: 150));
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
        final f = await c!.takePicture();
        if (app.needs(z)) msg(tx('busy'));
        await saveShot(f.path, z);
        msg(tx('saved'));
      }
    } catch (e) {
      msg('Error: $e');
    }
    busy = false;
    if (mounted) setState(() {});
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

  Widget modeBtn(String label, int m) => GestureDetector(
        onTap: rec ? null : () => setState(() => mode = m),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: mode == m ? gold : Colors.white54)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cc = c;
    if (cc == null || !cc.value.isInitialized) {
      return const ColoredBox(
          color: Colors.black,
          child: Center(child: CircularProgressIndicator()));
    }
    final video = mode == 2;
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
                icon: Icon(Icons.grid_on, color: app.grid ? gold : Colors.white),
                onPressed: () {
                  app.grid = !app.grid;
                  app.ping();
                }),
            Icon(Icons.circle,
                size: 12, color: isSteady ? Colors.greenAccent : Colors.orange),
            Text(rec ? 'REC' : app.filter,
                style: TextStyle(color: rec ? Colors.red : gold)),
          ]),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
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
                      final z =
                          (baseZoom * d.scale).clamp(minZ, maxZ).toDouble();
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
                      if (app.grid && tilt.abs() < 0.8)
                        IgnorePointer(
                            child: CustomPaint(
                                size: Size(box.maxWidth, box.maxHeight),
                                painter: LevelPainter(tilt))),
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
                        top: 8,
                        child: Text(
                            '${zoom.toStringAsFixed(1)}x   ${isSteady ? tx('steady') : tx('shaky')}',
                            style: TextStyle(
                                color: isSteady
                                    ? Colors.greenAccent
                                    : Colors.orangeAccent,
                                fontSize: 12)),
                      ),
                      if (count > 0)
                        Text('$count',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 96,
                                fontWeight: FontWeight.bold)),
                      if (busy && count == 0)
                        const CircularProgressIndicator(color: gold),
                    ]),
                  );
                }),
              ),
            ),
          ),
          Row(children: [
            const SizedBox(width: 6),
            ...[0.5, 1.0, 2.0, 3.0, 5.0]
                .where((z) => z >= minZ - 0.01 && z <= maxZ + 0.01)
                .map((z) => GestureDetector(
                      onTap: () {
                        setState(() => zoom = z);
                        cc.setZoomLevel(z);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text('${z}x',
                            style: TextStyle(
                                fontSize: 13,
                                color: (zoom - z).abs() < 0.15
                                    ? gold
                                    : Colors.white)),
                      ),
                    )),
            const Spacer(),
            modeBtn(tx('photo'), 0),
            modeBtn(tx('night'), 1),
            modeBtn(tx('video'), 2),
          ]),
          Row(children: [
            const SizedBox(width: 12),
            const Icon(Icons.brightness_6, color: Colors.white, size: 20),
            Expanded(
              child: Slider(
                value: exp.clamp(minE, maxE).toDouble(),
                min: minE,
                max: maxE > minE ? maxE : minE + 0.1,
                onChanged: (v) {
                  setState(() => exp = v);
                  cc.setExposureOffset(v);
                },
              ),
            ),
          ]),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: allFilters
                  .map((d) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ChoiceChip(
                          label: Text(d.name, style: const TextStyle(fontSize: 12)),
                          selected: app.filter == d.name,
                          onSelected: (_) => app.pick(d.name),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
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
                          borderRadius: BorderRadius.circular(10)),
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
                  width: 82,
                  height: 82,
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [gold, blue]),
                    boxShadow: [BoxShadow(color: Color(0x802E7BFF), blurRadius: 16)],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Colors.black),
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

class LevelPainter extends CustomPainter {
  final double tilt;
  LevelPainter(this.tilt);
  @override
  void paint(Canvas canvas, Size s) {
    final ok = tilt.abs() < 0.035;
    final p = Paint()
      ..color = ok ? Colors.greenAccent : Colors.white70
      ..strokeWidth = 2;
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.rotate(-tilt);
    canvas.drawLine(const Offset(-60, 0), const Offset(60, 0), p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LevelPainter old) => old.tilt != tilt;
}

// ---------- ब्यूटी स्टूडियो ----------
class BeautyTab extends StatelessWidget {
  const BeautyTab({super.key});
  static const names = {
    'smooth': 'Skin Smoothness',
    'bright': 'Skin Brightness / Whitening',
    'tone': 'Natural Skin Tone (गर्मी)',
    'glow': 'Soft Glow',
    'even': 'Skin Tone Even (दाग़-धब्बे हल्के)',
    'shadow': 'Shadow Lift (साया/अंधेरा कम)',
  };
  // क्रम: smooth, bright, tone, glow, even, shadow
  static const presets = {
    'Natural': [25.0, 10.0, 10.0, 10.0, 25.0, 15.0],
    'Soft': [40.0, 20.0, 15.0, 30.0, 40.0, 25.0],
    'Glamour': [60.0, 35.0, 25.0, 45.0, 55.0, 35.0],
    'Professional': [35.0, 15.0, 5.0, 15.0, 35.0, 20.0],
    'Crystal Clear': [55.0, 40.0, 10.0, 40.0, 60.0, 45.0],
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          final f = lastPhoto();
          return ListView(padding: const EdgeInsets.all(12), children: [
            Align(alignment: Alignment.centerLeft, child: gtitle('Beauty Studio')),
            const SizedBox(height: 8),
            if (f != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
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
              glass(const Center(
                  child: Text('पहले कैमरा से एक फ़ोटो खींचिए, फिर यहां प्रीव्यू दिखेगा'))),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                  'प्रीव्यू अंदाज़ा है। असली स्मूदिंग और दाग़-धब्बे का असर सेव होने वाली फ़ोटो में त्वचा वाले हिस्सों पर लगता है।',
                  style: TextStyle(fontSize: 12, color: Colors.white54)),
            ),
            glass(Wrap(spacing: 6, children: [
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
            ])),
            glass(Column(children: [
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
                          Text(e.value, style: const TextStyle(fontSize: 13)),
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
                  label: Text(tx('reset')),
                  onPressed: () =>
                      app.setPreset('Custom', [0, 0, 0, 0, 0, 0]),
                ),
              ),
            ])),
            glass(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text(
                  'ये चेहरा पहचानने (face detection) वाले अगले चरण में आएंगे। अभी इनके बटन जानबूझकर नहीं दिए, क्योंकि बिना असर के बटन नहीं रखने हैं:',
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
            ])),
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
            Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: gtitle('${tx('filters')} (${allFilters.length - 1})')),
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
                              borderRadius: BorderRadius.circular(12),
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

  Future<void> enhance(BuildContext context, EMode m) async {
    final nav = Navigator.of(context);
    final sm = ScaffoldMessenger.of(context);
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      final out = await compute(processPhoto, enhanceJob(file.path, m));
      final dst = '${store.path}/p_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(dst).writeAsBytes(out);
      await Gal.putImage(dst);
      galleryTick.value++;
      nav.pop();
      nav.pushReplacement(
          MaterialPageRoute(builder: (_) => Viewer(file: File(dst))));
    } catch (e) {
      nav.pop();
      sm.showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void pickMode(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Enhance — असली फ़ोटो सुरक्षित रहेगी, नई कॉपी बनेगी'),
              ),
              ...modes.map((m) => ListTile(
                    leading: const Icon(Icons.auto_awesome, color: gold),
                    title: Text(m.name),
                    subtitle: Text(m.desc),
                    onTap: () {
                      Navigator.pop(ctx);
                      enhance(context, m);
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
          icon: const Icon(Icons.tune),
          tooltip: tx('edit'),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => EditorPage(file: file))),
        ),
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
          onPressed: () async {
            final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
              title: const Text('Delete this photo?'),
              content: const Text('یہ فائل مستقل طور پر حذف ہو جائے گی۔'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
              ],
            ));
            if (yes == true) {
              await file.delete();
              galleryTick.value++;
              if (context.mounted) Navigator.pop(context);
            }
          },
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => pickMode(context),
        icon: const Icon(Icons.auto_awesome),
        label: Text(tx('enhance')),
        backgroundColor: gold,
        foregroundColor: Colors.black,
      ),
      body: Center(child: InteractiveViewer(child: Image.file(file))),
    );
  }
}

// ---------- फ़ोटो एडिटर ----------
class EditorPage extends StatefulWidget {
  final File file;
  const EditorPage({super.key, required this.file});
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  double bri = 0, con = 1, sat = 1, warm = 0;
  int sharp = 0, rot = 0;
  bool flip = false, orig = false, saving = false;
  String crop = '';
  final tc = TextEditingController();

  @override
  void dispose() {
    tc.dispose();
    super.dispose();
  }

  List<double> mat() =>
      buildMatrix(FDef('e', 'e', b: bri, c: con, s: sat, w: warm), 1);

  Widget preview() {
    if (orig) {
      return Center(child: Image.file(widget.file, cacheWidth: 1200));
    }
    Widget im = Image.file(widget.file, cacheWidth: 1200);
    im = RotatedBox(quarterTurns: rot, child: im);
    if (flip) im = Transform.flip(flipX: true, child: im);
    im = ColorFiltered(colorFilter: ColorFilter.matrix(mat()), child: im);
    final box = FittedBox(
        fit: crop.isEmpty ? BoxFit.contain : BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: im);
    if (crop.isEmpty) return box;
    return Center(
        child: AspectRatio(aspectRatio: cropRatios[crop]!, child: box));
  }

  Widget sl(String t, double v, double mn, double mx, void Function(double) f) =>
      Row(children: [
        SizedBox(width: 84, child: Text(t, style: const TextStyle(fontSize: 12))),
        Expanded(
            child: Slider(
                value: v,
                min: mn,
                max: mx,
                onChanged: (x) => setState(() => f(x)))),
      ]);

  Future<void> save() async {
    setState(() => saving = true);
    try {
      final job = {
        ...baseJob(widget.file.path),
        'matrix': mat(),
        'clean': sharp,
        'rot': rot,
        'flip': flip,
        'crop': crop,
        'over': tc.text,
      };
      final out = await compute(processPhoto, job);
      final dst = '${store.path}/p_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(dst).writeAsBytes(out);
      await Gal.putImage(dst);
      galleryTick.value++;
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tx('edit')),
        actions: [
          GestureDetector(
            onTapDown: (_) => setState(() => orig = true),
            onTapUp: (_) => setState(() => orig = false),
            onTapCancel: () => setState(() => orig = false),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Center(child: Text('Before/After (दबाए रखें)')),
            ),
          ),
          saving
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)))
              : IconButton(icon: const Icon(Icons.check, color: gold), onPressed: save),
        ],
      ),
      body: Column(children: [
        Expanded(child: ClipRect(child: preview())),
        SizedBox(
          height: 300,
          child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            Row(children: [
              IconButton(
                  icon: const Icon(Icons.rotate_right),
                  onPressed: () => setState(() => rot = (rot + 1) % 4)),
              IconButton(
                  icon: Icon(Icons.flip, color: flip ? gold : Colors.white),
                  onPressed: () => setState(() => flip = !flip)),
              const SizedBox(width: 6),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final k in ['', '1:1', '4:5', '3:4', '16:9', '9:16'])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ChoiceChip(
                          label: Text(k.isEmpty ? 'Free' : k),
                          selected: crop == k,
                          onSelected: (_) => setState(() => crop = k),
                        ),
                      ),
                  ]),
                ),
              ),
            ]),
            sl('Brightness', bri, -0.3, 0.3, (x) => bri = x),
            sl('Contrast', con, 0.7, 1.5, (x) => con = x),
            sl('Saturation', sat, 0.0, 2.0, (x) => sat = x),
            sl('Warmth', warm, -0.6, 0.6, (x) => warm = x),
            Row(children: [
              const SizedBox(width: 84, child: Text('Sharpness', style: TextStyle(fontSize: 12))),
              for (final e in {0: 'Off', 1: 'Light', 2: 'Strong'}.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: sharp == e.key,
                    onSelected: (_) => setState(() => sharp = e.key),
                  ),
                ),
            ]),
            TextField(
              controller: tc,
              decoration: const InputDecoration(
                  hintText: 'फ़ोटो पर टेक्स्ट (सिर्फ़ अंग्रेज़ी)', isDense: true),
            ),
            const SizedBox(height: 12),
          ]),
        ),
      ]),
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
          return ListView(padding: const EdgeInsets.all(12), children: [
            Align(alignment: Alignment.centerLeft, child: gtitle(tx('settings'))),
            glass(ListTile(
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
            )),
            glass(Column(children: [
              Align(
                  alignment: Alignment.centerLeft,
                  child: Text(tx('quality'),
                      style: const TextStyle(
                          color: gold, fontWeight: FontWeight.bold))),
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
              ListTile(
                title: const Text('Clean & Sharp'),
                subtitle: const Text('नॉइज़ हटाएं, साफ़ करें'),
                trailing: DropdownButton<int>(
                  value: app.clean,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Off')),
                    DropdownMenuItem(value: 1, child: Text('Light')),
                    DropdownMenuItem(value: 2, child: Text('Strong')),
                  ],
                  onChanged: (v) {
                    app.clean = v!;
                    app.ping();
                  },
                ),
              ),
              sw('Steady Shot (हाथ स्थिर होने तक रुकें)', app.steady,
                  (v) => app.steady = v),
              sw('Best Shot (3 में से सबसे साफ़ चुनें)', app.best,
                  (v) { app.best = v; if (v) app.burst = false; }),
              sw('Auto Tone (रोशनी और रंग ख़ुद सुधारें)', app.autoTone,
                  (v) => app.autoTone = v),
              sw('असली फ़ोटो भी गैलरी में रखें', app.keepOrig,
                  (v) => app.keepOrig = v),
              ListTile(
                title: const Text('Photo size (प्रोसेसिंग)'),
                trailing: DropdownButton<int>(
                  value: app.cap,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Original')),
                    DropdownMenuItem(value: 3000, child: Text('3000px')),
                    DropdownMenuItem(value: 1600, child: Text('1600px तेज़')),
                  ],
                  onChanged: (v) {
                    app.cap = v!;
                    app.ping();
                  },
                ),
              ),
            ])),
            glass(Column(children: [
              Align(
                  alignment: Alignment.centerLeft,
                  child: Text(tx('camset'),
                      style: const TextStyle(
                          color: gold, fontWeight: FontWeight.bold))),
              sw('Grid Lines + लेवल लाइन', app.grid, (v) => app.grid = v),
              sw('Mirror Selfie (preview + saved photo)', lux.mirrorSelfie,
                  (v) { lux.mirrorSelfie = v; lux.ping(); }),
              sw('Mirror Front Camera Preview', lux.mirrorPreview,
                  (v) { lux.mirrorPreview = v; lux.ping(); }),
              sw('Gallery: oldest first', app.galleryOldestFirst,
                  (v) => app.galleryOldestFirst = v),
              sw('फ़ोटो पर तारीख़ (Watermark)', app.stamp, (v) => app.stamp = v),
              sw('1:1 चौकोर क्रॉप', app.square, (v) => app.square = v),
              sw('Burst Mode', app.burst, (v) {
                 app.burst = v;
                 if (v) app.best = false;
               }),
              if (app.burst)
                ListTile(
                  title: const Text('Burst count'),
                  trailing: DropdownButton<int>(
                    value: app.burstCount,
                    items: const [3, 5, 10].map((n) => DropdownMenuItem(value: n, child: Text('$n photos'))).toList(),
                    onChanged: (v) { app.burstCount = v!; app.ping(); },
                  ),
                ),
              ListTile(
                title: const Text('Timer'),
                trailing: TextButton(
                  child: Text(app.timer == 0 ? 'Off' : '${app.timer}s'),
                  onPressed: () {
                    const timers = [0, 3, 5, 10, 15];
                    app.timer = timers[(timers.indexOf(app.timer) + 1) % timers.length];
                    app.ping();
                  },
                ),
              ),
            ])),
            glass(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('उपलब्ध कैमरे: ${cams.length}',
                  style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
              ...cams.map((e) => ListTile(
                  dense: true,
                  title: Text(
                      '${e.lensDirection.name} कैमरा, सेंसर ${e.sensorOrientation}°'))),
            ])),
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
