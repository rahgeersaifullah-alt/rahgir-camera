# Rahgeer Camera

Rahgeer Camera is an Android-first Flutter camera and photo-editing app. APKs are built by GitHub Actions.

- Latest release page: https://github.com/rahgeersaifullah-alt/rahgir-camera/releases/tag/latest
- Build history: https://github.com/rahgeersaifullah-alt/rahgir-camera/actions

## Working photo features

- Photo capture, front/back camera, flash modes, timer, pinch zoom, exposure, tap-to-focus and AF/AE lock (device dependent).
- Night capture using a four-frame software average. This reduces random noise but does not yet align moving frames.
- Burst capture (3, 5 or 10) and Best Shot selection.
- Grid and level guide, selfie mirror options, crop ratios and resolution selection.
- 138+ colour filters, intensity, favourites and recent filters. The same colour-matrix processing is used for the saved photo.
- Beauty adjustments and presets; face-aware retouching through ML Kit for supported faces.
- Glow, Looks and Effects studios; these process saved photos. Some simple colour/overlay previews are shown in the camera preview.
- Photo enhancement, crop, rotate, flip, text, sharpness and before/after editor.
- Gallery, image/video viewer, delete confirmation and video playback speed controls.
- Settings such as filter, beauty levels, favourites, capture preferences and resolution are saved between app launches.

## Video behaviour (important)

Video capture, pause/resume, recording timer, saving to the gallery and playback work. The current camera plugin records the native camera feed: photo filters, face retouching, Glow/Looks effects are **not baked into recorded video**. The video preview therefore does not pretend those photo-only effects are active while recording.

## Not yet implemented

These require native camera/media pipelines or additional models and are not advertised as working:
- True optical/electronic video stabilisation and live GPU video filters/beauty.
- Applying filters or face retouching to recorded video.
- Portrait background segmentation/blur.
- Hardware multi-exposure HDR, RAW/DNG, manual ISO/shutter control and panorama.
- Perspective-based document auto-crop and QR scanning.
- Cloud AI enhancement.

## Build and quality

The workflow pins Java 17 for the Android Gradle build, runs Flutter analysis and tests, builds a release APK, and uploads it as a workflow artifact. A green CI build confirms compilation and automated tests; real-device camera behaviour still needs phone testing.

## Architecture

- `lib/main.dart`: photo processing, filter definitions, shared app settings and core screens.
- `lib/lux.dart`: camera screen, camera controls and photo pipeline integration.
- `lib/face.dart`: ML Kit face detection and still-photo retouching.
- `lib/fx.dart`: skin, lighting and overlay effects.
- `lib/glow.dart`, `lib/looks.dart`: Glow and Looks studios.
- `test/`: automated image-processing regression tests.

## Project rules

1. Preserve existing features and settings when adding features.
2. Keep photo preview maths consistent with saved-photo processing.
3. Do not present a placeholder as a working feature.
4. Keep CI green and test changes before release.
