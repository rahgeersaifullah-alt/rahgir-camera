import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';

late List<CameraDescription> cams;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cams = await availableCameras();
  runApp(const MaterialApp(
      debugShowCheckedModeBanner: false, home: Cam()));
}

final Map<String, List<double>> filters = {
  'Normal': [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0],
  'B&W': [0.33, 0.59, 0.11, 0, 0, 0.33, 0.59, 0.11, 0, 0, 0.33, 0.59, 0.11, 0, 0, 0, 0, 0, 1, 0],
  'Sepia': [0.393, 0.769, 0.189, 0, 0, 0.349, 0.686, 0.168, 0, 0, 0.272, 0.534, 0.131, 0, 0, 0, 0, 0, 1, 0],
  'Warm': [1.2, 0, 0, 0, 10, 0, 1.05, 0, 0, 0, 0, 0, 0.85, 0, 0, 0, 0, 0, 1, 0],
  'Cool': [0.85, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1.2, 0, 10, 0, 0, 0, 1, 0],
  'Vivid': [1.4, -0.2, -0.2, 0, 0, -0.2, 1.4, -0.2, 0, 0, -0.2, -0.2, 1.4, 0, 0, 0, 0, 0, 1, 0],
  'Invert': [-1, 0, 0, 0, 255, 0, -1, 0, 0, 255, 0, 0, -1, 0, 255, 0, 0, 0, 1, 0],
};

class Cam extends StatefulWidget {
  const Cam({super.key});
  @override
  State<Cam> createState() => _CamState();
}

class _CamState extends State<Cam> {
  CameraController? c;
  int idx = 0;
  ResolutionPreset res = ResolutionPreset.max;
  double zoom = 1, minZ = 1, maxZ = 1, baseZ = 1;
  double exp = 0, minE = 0, maxE = 0;
  bool rec = false, grid = false;
  FlashMode flash = FlashMode.off;
  String filter = 'Normal';
  int timer = 0, count = 0;

  @override
  void initState() {
    super.initState();
    start();
  }

  @override
  void dispose() {
    c?.dispose();
    super.dispose();
  }

  Future<void> start() async {
    await c?.dispose();
    c = CameraController(cams[idx], res, enableAudio: true);
    try {
      await c!.initialize();
      minZ = await c!.getMinZoomLevel();
      maxZ = await c!.getMaxZoomLevel();
      minE = await c!.getMinExposureOffset();
      maxE = await c!.getMaxExposureOffset();
      zoom = minZ;
      exp = 0;
      flash = FlashMode.off;
      await c!.setFlashMode(flash);
    } catch (e) {
      msg('कैमरा एरर: $e');
    }
    if (mounted) setState(() {});
  }

  void msg(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> shoot() async {
    try {
      if (timer > 0) {
        for (var i = timer; i > 0; i--) {
          setState(() => count = i);
          await Future.delayed(const Duration(seconds: 1));
        }
        setState(() => count = 0);
      }
      final f = await c!.takePicture();
      await Gal.putImage(f.path);
      msg('फ़ोटो गैलरी में सेव हो गई');
    } catch (e) {
      msg('एरर: $e');
    }
  }

  Future<void> toggleRec() async {
    try {
      if (rec) {
        final f = await c!.stopVideoRecording();
        await Gal.putVideo(f.path);
        msg('वीडियो गैलरी में सेव हो गई');
      } else {
        await c!.startVideoRecording();
      }
      setState(() => rec = !rec);
    } catch (e) {
      msg('एरर: $e');
    }
  }

  Future<void> cycleFlash() async {
    const order = [
      FlashMode.off,
      FlashMode.auto,
      FlashMode.always,
      FlashMode.torch
    ];
    flash = order[(order.indexOf(flash) + 1) % order.length];
    await c!.setFlashMode(flash);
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
    if (c == null || !c!.value.isInitialized) {
      return const Scaffold(
          backgroundColor: Colors.black,
          body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: LayoutBuilder(builder: (ctx, box) {
              return GestureDetector(
                onScaleStart: (_) => baseZ = zoom,
                onScaleUpdate: (d) {
                  final z = (baseZ * d.scale).clamp(minZ, maxZ).toDouble();
                  setState(() => zoom = z);
                  c!.setZoomLevel(z);
                },
                onTapUp: (d) {
                  final p = Offset(d.localPosition.dx / box.maxWidth,
                      d.localPosition.dy / box.maxHeight);
                  c!.setFocusPoint(p);
                  c!.setExposurePoint(p);
                },
                child: Stack(alignment: Alignment.center, children: [
                  ColorFiltered(
                    colorFilter: ColorFilter.matrix(filters[filter]!),
                    child: Center(child: CameraPreview(c!)),
                  ),
                  if (grid)
                    IgnorePointer(
                        child: CustomPaint(
                            size: Size.infinite, painter: GridPainter())),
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
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: filters.keys
                  .map((k) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(k),
                          selected: filter == k,
                          onSelected: (_) => setState(() => filter = k),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Row(children: [
            const Icon(Icons.brightness_6, color: Colors.white, size: 20),
            Expanded(
              child: Slider(
                value: exp.clamp(minE, maxE).toDouble(),
                min: minE,
                max: maxE == minE ? minE + 1 : maxE,
                onChanged: (v) {
                  setState(() => exp = v);
                  c!.setExposureOffset(v);
                },
              ),
            ),
          ]),
          Row(children: [
            const Icon(Icons.zoom_in, color: Colors.white, size: 20),
            Expanded(
              child: Slider(
                value: zoom.clamp(minZ, maxZ).toDouble(),
                min: minZ,
                max: maxZ == minZ ? minZ + 1 : maxZ,
                onChanged: (v) {
                  setState(() => zoom = v);
                  c!.setZoomLevel(v);
                },
              ),
            ),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            IconButton(
                icon: Icon(flashIcon(), color: Colors.white),
                onPressed: cycleFlash),
            TextButton(
                onPressed: () => setState(
                    () => timer = timer == 0 ? 3 : (timer == 3 ? 10 : 0)),
                child: Text(timer == 0 ? 'Timer' : '${timer}s',
                    style: const TextStyle(color: Colors.white))),
            IconButton(
                icon: Icon(Icons.grid_on,
                    color: grid ? Colors.amber : Colors.white),
                onPressed: () => setState(() => grid = !grid)),
            DropdownButton<ResolutionPreset>(
              value: res,
              dropdownColor: Colors.black,
              style: const TextStyle(color: Colors.white),
              items: ResolutionPreset.values
                  .map((r) =>
                      DropdownMenuItem(value: r, child: Text(r.name)))
                  .toList(),
              onChanged: (r) {
                res = r!;
                start();
              },
            ),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            IconButton(
                icon: const Icon(Icons.camera,
                    color: Colors.white, size: 56),
                onPressed: shoot),
            IconButton(
                icon: Icon(rec ? Icons.stop_circle : Icons.videocam,
                    color: Colors.red, size: 48),
                onPressed: toggleRec),
            IconButton(
                icon: const Icon(Icons.cameraswitch,
                    color: Colors.white, size: 36),
                onPressed: () {
                  idx = (idx + 1) % cams.length;
                  start();
                }),
          ]),
          const SizedBox(height: 6),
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
    for (var i = 1; i < 3; i++) {
      canvas.drawLine(
          Offset(s.width * i / 3, 0), Offset(s.width * i / 3, s.height), p);
      canvas.drawLine(
          Offset(0, s.height * i / 3), Offset(s.width, s.height * i / 3), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
