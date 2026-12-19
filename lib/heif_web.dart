import 'dart:js_interop';
import 'dart:typed_data';

@JS('decodeHeif')
external JSPromise<JSUint8Array> decodeHeif(JSUint8Array data);
Future<Uint8List?> convertHeif(Uint8List bytes) async =>
    (await decodeHeif(bytes.toJS).toDart).toDart;
