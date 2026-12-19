# Naadu

Local Flutter demo with Android, iOS and web targets. The included test accounts share data in one browser profile or one installation. No login security or real public service integration is provided. Use sample data and images. Never collect real complaints with this prototype.

## Run

Use Flutter 3.50.3 and Dart 3.14.3 or a compatible later version. The source includes pubspec.lock and the native platforms.

    flutter pub get
    flutter test
    flutter run -d chrome

For Android use an Android SDK and a paired device or emulator. Run flutter run -d DEVICE_ID or flutter build apk --debug. For iOS use macOS with Xcode, run flutter build ios --simulator --debug or set up signing in ios/Runner.xcworkspace for an iPhone. A manual GitHub Actions workflow under .github/workflows/mobile.yml provides optional build checks for both platforms. This workflow has not been executed.

## Deploy the web version

The site/ directory contains the compiled Flutter web app. Vercel and Netlify configuration at the repository root selects site/ as the published folder. Serve from the folder containing index.html at the domain root. Do not double-click index.html. To test the extracted folder locally run the following command and open http://localhost:8080.

    python3 -m http.server 8080

For Netlify, drag the extracted web folder to the manual deploy screen. For Vercel, import the extracted web folder as a static project using the included vercel.json. No Flutter installation or build command is needed for this web folder. Use HTTPS. On iPhone open the hosted site in Safari and use Share → Add to Home Screen. On Android use the browser's install or home screen menu. The website needs a network connection to load. Local data persists independently of network delivery.

To rebuild, run the following command from the source folder. Replace site/ with the contents of build/web after each rebuild. The committed site/ snapshot does not recompile automatically. Native code and test files should stay outside the web root.

    flutter build web --release --no-web-resources-cdn

## Try it

1. Start as Riz in Kallai. Tap Report an issue. Use Files for one to five photos or Camera where supported. Add Roads, Kallai Bridge and Pothole.
2. Continue suggests open issues in the selected area and category, ordering exact landmark matches first. Confirm the match manually. The illustrated home stays free of report lists. Choose Different issue for a separate ticket.
3. The sample ticket has nine reporters. Joining makes ten. Each demo identity counts once. Priorities use 1–4 Medium, 5–9 High and 10+ Critical. These are popularity thresholds only. They are unsuitable for emergency triage.
4. Switch via the top-right profile circle. Citizen 2 can see the notification, Manager assigns a target date, Employee starts work and adds repair evidence, and a reporter can confirm or reopen. Admin can review local registrations. The generic staff profiles cover all departments, approved registered staff have an area and category filter. All team names and routing rules are examples.
5. Profile → My reports opens your history. The bell opens on-device activity. There is no cross-device sync or background push. Clearing application or site data removes the records. Use a single tab for editing.

## Photos and design

Photos keep their proportions. Select a preview to zoom. Five files per submission. There is no fixed byte cutoff. Native codecs, a Dart image fallback and an extra HEIF decoder on web support a range of formats. Decoding depends on available memory, the device and the codec. Large images may be resized. Animated files use a still frame. RAW and every HEIC variant are not guaranteed. Images are not guaranteed to have location metadata removed. The camera button on some web browsers opens a file picker. If a format fails, export a JPEG copy. Entries and photo bytes are stored with Hive CE locally. The application is not an evidence archive.

Artwork and success animation are included. Outfit and Noto Sans Malayalam licenses accompany the fonts. For web HEIF decoding, libheif-js 1.23.7 is bundled separately from the app. Licenses are under web. Source and build information are at https://github.com/catdad-experiments/libheif-js and https://github.com/strukturag/libheif. The demo's interface is in English. Malayalam can be entered into report fields.
