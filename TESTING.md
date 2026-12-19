# Naadu test notes

Checked using Flutter 3.50.3 and Dart 3.14.3 on Linux.

- Release web compilation succeeded with local CanvasKit resources.
- Flutter tests in test/widget_test.dart cover counting independent profiles, excluding duplicates, threshold changes, notifications, Hive persistence, the illustrated home and report form, linking an existing complaint, and assignment through closure.
- Layout tests use logical sizes 320×568, 390×844, 768×1024, 1024×768, 1366×768, 3440×1440 and 3840×2160. They check the home and form render and navigation. They do not certify every device, zoom, keyboard and orientation.
- Browser checks in Playwright Chromium and WebKit used a local HTTP server. Both accepted a 450×950 portrait JPEG, square WebP and landscape PNG in one Files selection. Chromium linked the files to the sample complaint, showed Critical, then reloaded the page and found all three images in My reports. WebKit at 390×844 also rendered the home artwork. A cold launch can briefly show empty space as the picture decodes.
- Physical camera, HEIC/RAW variants, large-file stress, signed builds, Apple Safari on an iPhone, Android installations, CI workflow, and hosting platforms were not tested. Android SDK and Apple Xcode were unavailable here.
- No cloud sync or push. Demo profiles provide no privacy boundary. Sample reports, staff routing, acknowledgement and repair estimates are simulated locally. Back up any images independently.
