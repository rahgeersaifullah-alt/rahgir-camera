# Rahgeer Camera

Android camera app (Flutter), built entirely by GitHub Actions.
Latest APK: https://github.com/rahgeersaifullah-alt/rahgir-camera/releases/tag/latest

## Works today
- Camera: photo, night (4-frame average), video, front/back, flash, 0/3/5/10/15s timer, grid + level line, tap focus + haptic, pinch/zoom chips, exposure, max resolution
- Selfies: optional mirrored front preview and saved selfie output; double-tap preview to switch cameras
- Video: pause/resume recording and live recording clock; haptic shutter/focus feedback
- Burst: choose 3, 5, or 10 consecutive photos
- Gallery: newest/oldest sorting and delete confirmation
- Steadiness: accelerometer-gated shutter, Best Shot (sharpest of 3), live steady indicator
- Quality: edge-aware Clean & Sharp, Auto Tone (levels + shadow lift), zoom-aware sharpening
- Beauty: soft skin mask (YCbCr), Smoothness, Brightness, Tone, Glow, Tone Even, Shadow Lift, 5 presets
- 138 filters in 24 categories (one shared 4x5 colour matrix for preview and saved photo), intensity, favourites, recent
- Enhance (one tap, non-destructive copy): Crystal Skin, Soft Baby, Fill Light, Clear HD, Portrait Pro, 2x Upscale, Night Boost, Scan Document, Auto Fix
- Photo editor: crop ratios, rotate, flip, brightness, contrast, saturation, warmth, sharpness, text, before/after
- Gallery, viewer, delete, info; video player with 0.25x-4x speed
- Languages: English, Urdu, Hindi (main labels)

## Not built yet (honest list)
Live beauty on video, filters baked into video, true video stabilisation, face detection
retouching (teeth, eyes, blemish, slimming), portrait blur, RAW/DNG, manual ISO/shutter,
panorama, QR/document auto-crop, cloud AI enhancement. See ROADMAP.md.

## Architecture
Now: lib/main.dart (single file): filters -> app state -> processPhoto (isolate) -> UI tabs.
Planned split (ROADMAP item M1):
lib/core (state, utils) | lib/filters (definitions, matrix) | lib/pipeline (processPhoto, night stack, enhance)
lib/ui (camera, beauty, filters, gallery, editor, settings) | test (benchmarks)

## Rules
1. Never remove a shipped feature; add a test when fixing a bug.
2. Preview and saved output must use the same filter maths.
3. No button without a working effect.
4. CI must stay green; tests in test/ are the quality benchmark.
