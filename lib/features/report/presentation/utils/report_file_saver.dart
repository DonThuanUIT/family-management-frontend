import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

export 'package:file_saver/file_saver.dart' show MimeType;

/// Saves exported report bytes via [FileSaver] and returns `false` when the
/// plugin reports a failure (null, empty, or `'Something went wrong'`).
Future<bool> saveReportFile({
  required Uint8List bytes,
  required String name,
  required String fileExtension,
  required MimeType mimeType,
}) async {
  final result = kIsWeb
      ? await FileSaver.instance.saveFile(
          name: name,
          bytes: bytes,
          fileExtension: fileExtension,
          mimeType: mimeType,
        )
      : await FileSaver.instance.saveAs(
          name: name,
          bytes: bytes,
          fileExtension: fileExtension,
          mimeType: mimeType,
        );
  return isSuccessfulFileSaveResult(result);
}

/// Checks whether the string returned by [FileSaver] indicates a real save.
bool isSuccessfulFileSaveResult(String? result) {
  if (result == null) return false;
  final trimmed = result.trim();
  if (trimmed.isEmpty) return false;
  return trimmed.toLowerCase() != 'something went wrong';
}
