# Naadu

A Flutter app for reporting Roads, Water and Transport issues. It starts with an empty workspace. Accounts, photos, reports and in-app notifications share one Hive CE database per app installation or browser origin and profile. Use one tab at a time.

[Desktop preview](docs/desktop.png) · [Mobile preview](docs/mobile.png)

## First launch

1. Choose **Create account**. Enter a unique display name, service area, department, email and password. The first manager approves later staff accounts. Choose **All three services** for a single desk.
2. Open Profile → Sign out → Create account and choose Citizen. Select a manager's service area. Additional managers and employees need approval from the first manager.
3. Select **Report an issue**, add a landmark and title, and optionally include photos and a description. For a precise pin, open Google Maps, select the location, copy its share link and paste it into Naadu. The area and department determine delivery. The link does not change routing.
4. Review similar open reports before creating a separate ticket. Each account counts once. Priority is Medium for 1–4 reporters, High for 5–9 and Critical for 10 or more. This measures participation only.
5. Sign back in as the matching manager. Use the inbox and notification bell to review the report, request original photos, set a target date and update progress. Citizens can check My reports and confirm or reopen a repair.

## Data boundaries

The app does not send reports to external authorities or other devices. There is no remote authentication, email verification or background push. Passwords are salted and hashed locally. A person with access to local storage could still read or change data. Use non-sensitive data. Clearing site or app data removes records. The new naadu_workspace_v2 store leaves old naadu1 records separate. Older logins and reports are not imported.

Dictation uses platform speech recognition, which may process audio online. Malayalam and English availability depends on the browser, permissions and installed speech services. Use HTTPS or localhost for microphone access.

## Run

Use Flutter 3.50.3 and Dart 3.14.3 or a compatible later version. The source includes pubspec.lock and the native platforms.

    flutter pub get
    flutter test
    flutter run -d chrome

For Android use an Android SDK and a paired device or emulator. Run flutter run -d DEVICE_ID or flutter build apk --debug. For iOS use macOS with Xcode, run flutter build ios --simulator --debug or set up signing in ios/Runner.xcworkspace for an iPhone. A manual GitHub Actions workflow under .github/workflows/mobile.yml provides optional build checks for both platforms. This workflow has not been executed.

## Deploy the web version

The site/ directory contains the compiled Flutter web app. Vercel and Netlify configuration at the repository root selects site/ as the published folder. Serve from the folder containing index.html at the domain root. Do not double-click index.html. Run from the repository root and open http://localhost:8080.

    python3 -m http.server 8080 --directory site

Import the repository in Vercel or Netlify with the included static configuration. Use HTTPS. For a home screen shortcut on iPhone, open the site in Safari and use Share → Add to Home Screen.

To rebuild, run the following command from the source folder. Replace site/ with the contents of build/web after each rebuild. The committed site/ snapshot does not recompile automatically. Native code and test files should stay outside the web root.

    flutter build web --release --no-web-resources-cdn

## Photos and design

Known AI-generation metadata can trigger rejection before conversion. Metadata can be absent, misleading or stripped. Managers should review attachments before acting and request originals when uncertain.

Photos keep their proportions. Select a preview to zoom. Five files per submission. There is no fixed byte cutoff. Native codecs, a Dart image fallback and an extra HEIF decoder on web support a range of formats. Decoding depends on available memory, the device and the codec. Large images may be resized. Animated files use a still frame. RAW and every HEIC variant are not guaranteed. Images are not guaranteed to have location metadata removed. The camera button on some web browsers opens a file picker. If a format fails, export a JPEG copy. Entries and photo bytes are stored with Hive CE locally. The application is not an evidence archive.

Artwork and success animation are included. Outfit and Noto Sans Malayalam licenses accompany the fonts. For web HEIF decoding, libheif-js 1.23.7 is bundled separately from the app. Licenses are under web. Source and build information are at https://github.com/catdad-experiments/libheif-js and https://github.com/strukturag/libheif. The interface is in English. Malayalam can be entered into report fields.
