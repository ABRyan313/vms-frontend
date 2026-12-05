import 'dart:typed_data';

Future<void> saveDownloadedFile({
  required Uint8List bytes,
  required String filename,
  required String contentType,
}) {
  throw UnsupportedError(
    'Direct file download is currently supported on web builds.',
  );
}
