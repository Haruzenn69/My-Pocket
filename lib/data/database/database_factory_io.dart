import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database_location.dart';

/// Picks the sqflite plugin on Android/iOS/macOS and the FFI implementation
/// (bundled SQLite) on Windows/Linux.
Future<DatabaseLocation> resolveDatabaseLocation(String databaseName) async {
  if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
    final directory = await sqflite.getDatabasesPath();
    return DatabaseLocation(
      sqflite.databaseFactorySqflitePlugin,
      p.join(directory, databaseName),
    );
  }

  sqfliteFfiInit();
  final supportDirectory = await getApplicationSupportDirectory();
  final directory = Directory(p.join(supportDirectory.path, 'MyPocket'));
  if (!await directory.exists()) {
    await directory.create(recursive: true);
  }
  return DatabaseLocation(
    databaseFactoryFfi,
    p.join(directory.path, databaseName),
  );
}
