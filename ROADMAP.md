# Rahgeer Camera roadmap

Each feature is complete only after implementation, automated tests, a green release build and real-device verification.

## Completed in the current app

- Camera photo/video capture, camera switching, flash, timer, zoom, exposure and focus controls.
- Photo filters, beauty pipeline, ML Kit face-aware still-photo retouching, Glow, Looks and Effects.
- Photo editor, enhancement modes, gallery, burst, Best Shot and four-frame night averaging.
- Video recording, pause/resume, timer, gallery save and playback-speed controls.
- Persistent app preferences (filter, beauty, capture and gallery settings).
- CI uses Java 17 with the compatible Gradle wrapper and produces a release APK artifact.
- Temporary photo captures (including Night/Burst/Best Shot source frames) and temporary video recordings are cleaned after the saved gallery copy is secured.

## P0 — reliability and device verification

- Verify camera permissions, flash availability, front/back switching, all supported resolutions and gallery write access on multiple Android devices.
- Add regression tests for settings restoration, night-frame averaging, image orientation and editor transformations.
- Add translation coverage for every visible label in English, Urdu and Hindi.
- [x] Clean up temporary photo/video capture files after processing or gallery save.
- Add recovery/cleanup for interrupted recordings left by process termination.

## P1 — imaging pipeline

- Align night frames before stacking to reduce ghosting from hand movement.
- Add multi-exposure HDR merge with highlight/shadow weighting; current Smart HDR is software tone mapping only.
- Add portrait background segmentation and blur using a tested on-device segmentation model.
- Add document edge detection, perspective correction and auto-crop.
- Benchmark sharpness, skin-tone drift, banding and processing time.

## P2 — video pipeline

- Apply selected filters and beauty adjustments to recorded video using a maintained native media pipeline.
- Add genuine video stabilisation only through supported CameraX/device capabilities.
- Add post-recording trim and export with progress, cancellation and safe temporary-file cleanup.
- Do not label photo-only effects as live video effects until the encoded output is verified.

## P3 — pro camera and formats

- Native Camera2 bridge for manual ISO, shutter speed, focus and white balance where supported.
- RAW/DNG capture where the sensor and device API support it.
- Panorama capture and stitching.
- QR scanner and gallery albums/favourites/share.

## P4 — optional cloud AI

- Only after selecting a model, hosting provider, privacy terms and cost limit.
- Keep cloud processing opt-in and preserve the original photo.
