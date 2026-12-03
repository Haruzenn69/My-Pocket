import 'package:sqflite_common/sqlite_api.dart';

import 'database_factory.dart';
import 'database_location.dart';

/// Kept from the original app so existing installs keep their data.
const defaultDatabaseFileName = 'my_pocket_stable.db';

/// Opens and owns the application database.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  /// v2 adds the expenses index, v3 adds the budgets "archived" flag.
  static const int schemaVersion = 3;

  static Future<AppDatabase> open({
    String databaseName = defaultDatabaseFileName,
  }) async {
    final DatabaseLocation location = await resolveDatabaseLocation(
      databaseName,
    );
    return openWith(location.factory, location.path);
  }

  /// Opens a database through an explicit factory, used by tests.
  static Future<AppDatabase> openWith(
    DatabaseFactory factory,
    String path,
  ) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async {
          // sqflite does not enforce foreign keys unless asked to.
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await _createIndexes(db);
          }
          if (oldVersion < 3) {
            await _addArchivedColumn(db);
          }
        },
      ),
    );
    return AppDatabase._(db);
  }

  Future<void> close() => db.close();

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        income REAL NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        budgetId INTEGER NOT NULL,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        FOREIGN KEY (budgetId) REFERENCES budgets (id) ON DELETE CASCADE
      )
    ''');

    await _createIndexes(db);
  }

  static Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_expenses_budget_date '
      'ON expenses (budgetId, date)',
    );
  }

  static Future<void> _addArchivedColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(budgets)');
    final hasArchived = columns.any((row) => row['name'] == 'archived');
    if (!hasArchived) {
      await db.execute(
        'ALTER TABLE budgets '
        'ADD COLUMN archived INTEGER NOT NULL DEFAULT 0',
      );
    }
  }
}
