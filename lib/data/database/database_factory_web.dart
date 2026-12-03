import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database_location.dart';

/// On the web the database lives in IndexedDB, so the path is just its name.
Future<DatabaseLocation> resolveDatabaseLocation(String databaseName) async {
  return DatabaseLocation(databaseFactoryFfiWeb, databaseName);
}
