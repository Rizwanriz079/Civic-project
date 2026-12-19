# Verification

Run from the project root with the Flutter SDK.

    flutter pub get
    dart analyze lib test
    flutter test
    flutter build web --release --no-web-resources-cdn --no-wasm-dry-run

The suite checks empty initialization, manager-first creation, password verification, approval, local persistence, report routing, duplicate support, priority thresholds, notifications and photo metadata markers. Widget tests exercise startup and reporting layouts at seven sizes from 320×568 through 3840×2160.

## Manual release checks

- Serve site/ over localhost or HTTPS. Start in a clean browser profile, create the first manager and sign out. Create a citizen for the same service area and send a Roads report. Sign back in as the manager and check the inbox and bell against the report ID.
- Check that an uncovered service cannot receive a report. Add a second manager, approve the account, then repeat.
- Check portrait and landscape previews, image replacement, and a marked synthetic file. Unmarked synthetic images require human review.
- On a phone, test camera, photo library, Google Maps link return, English and Malayalam dictation, permission denial, keyboard, rotation, and restart. Run the Android and iOS builds on their respective platforms before distribution.
