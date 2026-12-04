import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';

/// Reads and writes the portable `.json` backup of all periods.
class BackupFiles {
  BackupFiles._();

  static const String extension = 'json';

  /// e.g. "rekap-mypocket-2026-12-03.json"
  static String defaultFileName([DateTime? now]) {
    final date = now ?? DateTime.now();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return 'rekap-mypocket-${date.year}-$month-$day';
  }

  /// Strips path separators and characters the file system rejects. An empty
  /// result falls back to the default name, so the field can be cleared.
  static String sanitizeFileName(String input, {DateTime? now}) {
    var name = input.trim();
    if (name.toLowerCase().endsWith('.$extension')) {
      name = name.substring(0, name.length - 1 - extension.length);
    }
    name = name.replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001f]'), '-');
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    return name.isEmpty ? defaultFileName(now) : name;
  }

  /// Writes [data] as pretty-printed JSON into the shared Downloads folder and
  /// returns the location of the new file (a content URI on Android).
  static Future<String> saveToDownloads({
    required String fileName,
    required Map<String, Object?> data,
  }) async {
    final json = const JsonEncoder.withIndent('  ').convert(data);
    final location = await FileSaver.instance.saveToDownloads(
      name: sanitizeFileName(fileName),
      bytes: utf8.encode(json),
      fileExtension: extension,
      mimeType: MimeType.json,
    );
    if (location == null || location.isEmpty) {
      throw StateError('File tidak berhasil disimpan.');
    }
    return location;
  }

  /// Lets the user pick a `.json` backup. Returns null when the picker is
  /// cancelled; throws [FormatException] when the file cannot be read as JSON.
  static Future<Map<String, Object?>?> pickBackup() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Pilih file rekap (.json)',
      type: FileType.custom,
      allowedExtensions: const [extension],
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const FormatException('File bukan JSON yang valid.');
    }

    if (decoded is Map<String, Object?>) return decoded;
    if (decoded is Map) return decoded.cast<String, Object?>();
    throw const FormatException('Isi file bukan data rekap My Pocket.');
  }
}
