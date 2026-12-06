import 'dart:typed_data';

import 'file_downloader_stub.dart'
    if (dart.library.js_interop) 'file_downloader_web.dart'
    as impl;

/// Saves downloaded file bytes to the user's device/browser.
Future<void> saveDownloadedFile({
  required Uint8List bytes,
  required String filename,
  required String contentType,
}) {
  return impl.saveDownloadedFile(
    bytes: bytes,
    filename: filename,
    contentType: contentType,
  );
}
