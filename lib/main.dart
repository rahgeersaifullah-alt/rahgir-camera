import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

late List<CameraDescription> cams;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cams = await availableCameras();
  runApp(const MaterialApp(home: Cam()));
}

class Cam extends StatefulWidget {
  const Cam({super.key});
  @override
  State<Cam> createState() => _CamState();
}

class _CamState extends State<Cam> {
  CameraController? c;
  int idx = 0;
  ResolutionPreset res = ResolutionPreset.max;
  double zoom = 1, minZ = 1, maxZ = 1;
  bool rec = false;

  @override
  void initState() { super.initState(); start(); }

  Future<void> start() async {
    await c?.dispose();
    c = CameraController(cams[idx], res);
    await c!.initialize();
    minZ = await c!.getMinZoomLevel();
    maxZ = await c!.getMaxZoomLevel();
    zoom = minZ;
    if (mounted) setState(() {});
  }

  void msg(String t) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(t)));

  @override
  Widget build(BuildContext context) {
    if (c == null || !c!.value.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          Expanded(child: CameraPreview(c!)),
          Slider(
            value: zoom, min: minZ, max: maxZ,
            onChanged: (v) { setState(() => zoom = v); c!.setZoomLevel(v); },
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            DropdownButton<ResolutionPreset>(
              value: res, dropdownColor: Colors.black,
              style: const TextStyle(color: Colors.white),
              items: ResolutionPreset.values.map((r) =>
                DropdownMenuItem(value: r, child: Text(r.name))).toList(),
              onChanged: (r) { res = r!; start(); },
            ),
            IconButton(
              icon: const Icon(Icons.camera, color: Colors.white, size: 48),
              onPressed: () async {
                final f = await c!.takePicture();
                msg('Saved: ${f.path}');
              },
            ),
            IconButton(
              icon: Icon(rec ? Icons.stop : Icons.videocam,
                  color: Colors.red, size: 40),
              onPressed: () async {
                if (rec) {
                  final f = await c!.stopVideoRecording();
                  msg('Saved: ${f.path}');
                } else {
                  await c!.startVideoRecording();
                }
                setState(() => rec = !rec);
              },
            ),
            IconButton(
              icon: const Icon(Icons.cameraswitch, color: Colors.white),
              onPressed: () { idx = (idx + 1) % cams.length; start(); },
            ),
          ]),
        ]),
      ),
    );
  }
}
