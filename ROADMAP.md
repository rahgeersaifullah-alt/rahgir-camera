# Roadmap (never-ending loop)

Each cycle: pick the top item -> implement in one small commit -> CI green -> run benchmark tests -> check on a real phone -> update CHANGELOG -> release.

## P0 Foundation
- M1 Split main.dart into modules (core, filters, pipeline, ui). Pure move, no behaviour change.
- M2 Save user settings (shared_preferences).
- M3 More benchmark tests: sharpness, skin-tone drift, banding check on gradients.

## P1 Pixel/iPhone-style imaging
- Q1 Frame alignment before night stacking (reduces ghosting from hand shake).
- Q2 Multi-exposure HDR merge (under/normal/over frames, weighted blend).
- Q3 Natural colour pass: skin-tone protection, highlight roll-off.
- Q4 Face detection (Google ML Kit): teeth, eyes, blemish, slimming, portrait background blur.

## P2 Video
- V1 Apply any filter to a recorded video with FFmpeg (same colour matrix as photos).
- V2 Native CameraX bridge: real stabilisation, 4K/60 where supported, live GPU filters.
- V3 Video beauty after recording.

## P3 Pro and extras
- Manual ISO / shutter / focus / white balance (Camera2 via native bridge); RAW/DNG where supported.
- Panorama, document auto-crop, QR scanner, gallery albums/favourites/share.
- Custom filter saving, new filter packs every release.

## P4 Cloud AI (optional)
- Small server running an enhancement model (denoise, upscale, face restore).
- App uploads photo, shows progress, saves result as a copy. Needs: hosting account, API key, privacy note, cost limit.
- Interface first (CloudEnhancer), model swappable later.

## Quality benchmarks to track
Noise (adjacent-pixel difference), mean brightness drift, skin tone drift, processing time per photo at 3000 px, APK size.
