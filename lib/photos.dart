import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_selector/file_selector.dart' show openFiles;
import 'package:image/image.dart' as img;

import 'heif.dart' if (dart.library.js_interop) 'heif_web.dart';

// Best-effort metadata and provenance check before any format conversion.
// These indicators cannot establish authenticity when absent.
bool syntheticMarker(Uint8List bytes) {
  const flags = [
    'trainedalgorithmicmedia',
    'compositesynthetic',
    'ai-generated',
    'ai generated',
    'stable diffusion',
    'midjourney',
    'openai image',
    'dall-e',
    'dall·e',
    'comfyui',
    'adobe firefly',
    'c2pa.created.ai',
  ];
  for (int start = 0; start < bytes.length; start += 65536) {
    final end = (start + 65664).clamp(0, bytes.length);
    final block = latin1.decode(bytes.sublist(start, end)).toLowerCase();
    if (flags.any(block.contains)) return true;
  }
  return false;
}

Uint8List? fallback(Uint8List data) {
  final pic = img.decodeImage(data);
  if (pic == null) return null;
  var oriented = img.bakeOrientation(pic);
  if (oriented.width > 2000 || oriented.height > 2000) {
    oriented = oriented.width > oriented.height
        ? img.copyResize(oriented, width: 2000)
        : img.copyResize(oriented, height: 2000);
  }
  return img.encodeJpg(oriented, quality: 88);
}

Future<Uint8List> normalise(Uint8List data) async {
  try {
    bool resized = false;
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(data),
      getTargetSize: (w, h) {
        final max = w > h ? w : h;
        resized = max > 2000;
        return max <= 2000
            ? ui.TargetImageSize(width: w, height: h)
            : ui.TargetImageSize(
                width: (w * 2000 / max).round().clamp(1, 2000),
                height: (h * 2000 / max).round().clamp(1, 2000),
              );
      },
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final png = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (png == null) throw const FormatException();
        final small =
            !resized &&
            data.length >= 3 &&
            data[0] == 255 &&
            data[1] == 216 &&
            data.length < png.lengthInBytes;
        return small ? data : png.buffer.asUint8List();
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  } catch (_) {
    if (data.length > 12 &&
        String.fromCharCodes(data.sublist(4, 8)) == 'ftyp') {
      final jpeg = await convertHeif(data);
      if (jpeg != null) return jpeg;
    }
    final alt = await compute(fallback, data);
    if (alt == null) throw const FormatException();
    return alt;
  }
}

class PhotoPanel extends StatefulWidget {
  final Box box;
  final List<String> paths;
  final ValueChanged<bool> onBusy;
  const PhotoPanel({
    super.key,
    required this.paths,
    required this.box,
    required this.onBusy,
  });
  @override
  State<PhotoPanel> createState() => _PhotoPanelState();
}

class _PhotoPanelState extends State<PhotoPanel> {
  String error = '';
  Future<void> pick(bool camera) async {
    final busy = widget.onBusy;
    busy(true);
    setState(() => error = '');
    try {
      final files = <XFile>[];
      if (camera) {
        final shot = await ImagePicker().pickImage(source: ImageSource.camera);
        if (shot != null) files.add(shot);
      } else if (!kIsWeb &&
          [
            TargetPlatform.iOS,
            TargetPlatform.android,
          ].contains(defaultTargetPlatform)) {
        files.addAll(await ImagePicker().pickMultiImage());
      } else {
        files.addAll(await openFiles());
      }
      await add(files);
    } catch (_) {
      error = 'Could not open the picker. Allow photo access or choose Files.';
    } finally {
      if (mounted) {
        setState(() {});
        busy(false);
      }
    }
  }

  Future<void> add(List<XFile> files) async {
    for (final f in files) {
      if (widget.paths.length >= 5) {
        error = 'Add up to five photos. Remove one to add another.';
        break;
      }
      Uint8List bytes;
      try {
        final raw = await f.readAsBytes();
        if (syntheticMarker(raw)) {
          error =
              'This photo contains AI generation indicators. Choose an original photo.';
          continue;
        }
        bytes = await normalise(raw);
      } catch (_) {
        error =
            'Cannot read ${f.name} as a photo on this device. Try exporting it as JPEG.';
        continue;
      }
      final key =
          'photo-${DateTime.now().microsecondsSinceEpoch}-${widget.paths.length}';
      try {
        await widget.box.put(key, bytes);
        widget.paths.add(key);
      } catch (_) {
        error = 'Not enough local storage. Try a smaller photo.';
        break;
      }
    }
  }

  Future<void> files() async {
    widget.onBusy(true);
    try {
      error = '';
      await add(await openFiles());
    } catch (_) {
      error = 'Could not open Files.';
    } finally {
      if (mounted) {
        setState(() {});
        widget.onBusy(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final native =
        !kIsWeb &&
        [
          TargetPlatform.iOS,
          TargetPlatform.android,
        ].contains(defaultTargetPlatform);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.paths.isEmpty)
          Material(
            color: const Color(0xffe6efe5),
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => pick(false),
              child: const SizedBox(
                height: 190,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 48,
                      color: Color(0xff006344),
                    ),
                    Text(
                      'Add photos',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text('Up to 5 · portrait or landscape'),
                  ],
                ),
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text(
            'Use original photos of the issue or repair.',
            textAlign: TextAlign.center,
          ),
        ),
        PhotoView(
          widget.box,
          widget.paths,
          remove: (s) async {
            setState(() => widget.paths.remove(s));
            await widget.box.delete(s);
          },
        ),
        if (widget.paths.length < 5)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => pick(true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Camera'),
              ),
              OutlinedButton.icon(
                onPressed: files,
                icon: const Icon(Icons.folder_open_outlined),
                label: const Text('Files'),
              ),
              if (native)
                TextButton(
                  onPressed: () => pick(false),
                  child: const Text('Gallery'),
                ),
            ],
          ),
        if (error.isNotEmpty)
          Text(error, style: TextStyle(color: Colors.red.shade900)),
      ],
    );
  }
}

class PhotoView extends StatelessWidget {
  final Box box;
  final List<String> paths;
  final ValueChanged<String>? remove;
  const PhotoView(this.box, this.paths, {super.key, this.remove});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final path in paths)
        if (box.containsKey(path))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Stack(
              children: [
                Material(
                  color: const Color(0xffe6efe5),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (c) => Dialog.fullscreen(
                        backgroundColor: Colors.black,
                        child: SafeArea(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: InteractiveViewer(
                                  maxScale: 6,
                                  child: Image.memory(
                                    box.get(path),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              Align(
                                alignment: Alignment.topRight,
                                child: IconButton.filled(
                                  tooltip: 'Close',
                                  onPressed: () => Navigator.pop(c),
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.memory(
                        box.get(path),
                        width: double.infinity,
                        height: (MediaQuery.sizeOf(context).height * .45).clamp(
                          210,
                          530,
                        ),
                        fit: BoxFit.contain,
                        semanticLabel: 'Open full photo',
                      ),
                    ),
                  ),
                ),
                if (remove != null)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton.filled(
                      tooltip: 'Remove photo',
                      onPressed: () => remove!(path),
                      icon: const Icon(Icons.close),
                    ),
                  ),
              ],
            ),
          ),
    ],
  );
}
