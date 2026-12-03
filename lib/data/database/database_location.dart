import 'package:sqflite_common/sqlite_api.dart';

/// Where a database should be opened: the platform [factory] and its [path].
class DatabaseLocation {
  const DatabaseLocation(this.factory, this.path);

  final DatabaseFactory factory;
  final String path;
}
