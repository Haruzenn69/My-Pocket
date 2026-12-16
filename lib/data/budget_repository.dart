import 'package:sqflite_common/sqlite_api.dart';

import 'models/budget.dart';
import 'models/expense.dart';

/// Remaining money of the active period, ready to be carried over.
class BudgetCarryOver {
  const BudgetCarryOver({required this.amount, required this.fromTitle});

  final int amount;
  final String fromTitle;
}

/// How the import should treat periods that already exist with the same title
/// and date range.
enum BackupConflictStrategy { skip, merge, replace }

/// One period in the backup that matches a period already in the database.
class BackupConflict {
  const BackupConflict({
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.localIncome,
    required this.backupIncome,
    required this.newExpenses,
  });

  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final int localIncome;
  final int backupIncome;

  /// How many expenses in the backup are not present locally (merge count).
  final int newExpenses;

  /// Stable key used to carry the user's income choice back into the import.
  String get key => backupConflictKey(title, startDate, endDate);
}

/// Identity of a period inside a backup: title plus its date range.
String backupConflictKey(String title, DateTime startDate, DateTime endDate) =>
    '${title.trim().toLowerCase()}\u0000'
    '${isoDate(startDate)}\u0000${isoDate(endDate)}';

/// Result of reading a backup before anything is written.
class BackupPreview {
  const BackupPreview({
    required this.totalBudgets,
    required this.newBudgets,
    required this.conflicts,
  });

  final int totalBudgets;
  final int newBudgets;
  final List<BackupConflict> conflicts;

  bool get hasConflicts => conflicts.isNotEmpty;
}

/// How many periods a backup file added to (or skipped because they already
/// existed in) the database.
class BackupImportSummary {
  const BackupImportSummary({
    required this.imported,
    required this.skipped,
    required this.expenses,
    this.merged = 0,
    this.replaced = 0,
  });

  final int imported;
  final int skipped;
  final int expenses;

  /// Conflicting periods whose missing expenses were added.
  final int merged;

  /// Conflicting periods whose expenses were replaced with the backup's.
  final int replaced;
}

/// Version of the portable backup format written by [BudgetRepository.exportData].
const backupFormatVersion = 1;

/// All budget and expense persistence goes through this class.
class BudgetRepository {
  BudgetRepository(this._db);

  final Database _db;

  /// Active periods first, then archived history, newest first inside each.
  Future<List<Budget>> getBudgets() async {
    final rows = await _db.query(
      'budgets',
      orderBy: 'archived ASC, id DESC',
    );
    return rows.map(Budget.fromMap).toList();
  }

  Future<Budget?> getBudget(int id) async {
    final rows = await _db.query('budgets', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Budget.fromMap(rows.first);
  }

  /// The newest period that is still open for editing.
  Future<Budget?> getActiveBudget() => _getActiveBudget(_db);

  Future<Budget?> _getActiveBudget(DatabaseExecutor db) async {
    final rows = await db.query(
      'budgets',
      where: 'archived = 0',
      orderBy: 'id DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : Budget.fromMap(rows.first);
  }

  /// The leftover money of the active period, or null when none exists.
  Future<BudgetCarryOver?> getCarryOver() async {
    final budget = await getActiveBudget();
    if (budget == null) return null;
    final spent = await _totalExpenses(_db, budget.id!);
    return BudgetCarryOver(
      amount: budget.income - spent,
      fromTitle: budget.title,
    );
  }

  /// Creates a period. If another period is still active, its leftover money
  /// is added to [budget]'s income and the old period is archived.
  Future<int> createBudget(Budget budget) async {
    return _db.transaction((txn) async {
      var income = budget.income;
      final active = await _getActiveBudget(txn);

      if (active != null) {
        final spent = await _totalExpenses(txn, active.id!);
        income += active.income - spent;
        await txn.update(
          'budgets',
          {'archived': 1},
          where: 'id = ?',
          whereArgs: [active.id],
        );
      }

      return txn.insert(
        'budgets',
        Budget(
          title: budget.title,
          startDate: budget.startDate,
          endDate: budget.endDate,
          income: income,
        ).toMap(),
      );
    });
  }

  /// Edits an active period's title, dates and starting income.
  ///
  /// Archived periods are read-only, so editing one throws [StateError].
  Future<void> updateBudget(Budget budget) async {
    final id = budget.id;
    if (id == null) {
      throw ArgumentError('Rekap harus memiliki id untuk diperbarui.');
    }
    final current = await getBudget(id);
    if (current == null) {
      throw StateError('Rekap tidak ditemukan.');
    }
    if (current.archived) {
      throw StateError('Rekap arsip tidak bisa diubah.');
    }
    await _db.update(
      'budgets',
      {
        'title': budget.title,
        'startDate': isoDate(budget.startDate),
        'endDate': isoDate(budget.endDate),
        'income': budget.income,
      },
      where: 'id = ? AND archived = 0',
      whereArgs: [id],
    );
  }

  /// Adds a top-up income to an active period.
  Future<void> addIncome(int budgetId, int amount) async {
    await _db.rawUpdate(
      'UPDATE budgets SET income = income + ? '
      'WHERE id = ? AND archived = 0',
      [amount, budgetId],
    );
  }

  /// Expenses are removed by the foreign key cascade.
  ///
  /// If the deleted period was active, the most recently archived period is
  /// restored to active so it can be edited again.
  Future<void> deleteBudget(int id) async {
    await _db.transaction((txn) async {
      final rows = await txn.query(
        'budgets',
        columns: ['archived'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final wasActive = rows.isNotEmpty && rows.first['archived'] == 0;

      await txn.delete('budgets', where: 'id = ?', whereArgs: [id]);

      if (!wasActive) return;
      final previous = await txn.query(
        'budgets',
        columns: ['id'],
        where: 'archived = 1',
        orderBy: 'id DESC',
        limit: 1,
      );
      if (previous.isEmpty) return;
      await txn.update(
        'budgets',
        {'archived': 0},
        where: 'id = ?',
        whereArgs: [previous.first['id']],
      );
    });
  }

  Future<List<Expense>> getExpenses(int budgetId) async {
    final rows = await _db.query(
      'expenses',
      where: 'budgetId = ?',
      whereArgs: [budgetId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> createExpense(Expense expense) async {
    final active = await getBudget(expense.budgetId);
    if (active == null || active.archived) {
      throw StateError('Rekap arsip tidak bisa diubah.');
    }
    return _db.insert('expenses', expense.toMap());
  }

  Future<void> deleteExpense(int id) async {
    final rows = await _db.query(
      'expenses',
      columns: ['budgetId'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;

    final budget = await getBudget(rows.first['budgetId'] as int);
    if (budget == null || budget.archived) {
      throw StateError('Rekap arsip tidak bisa diubah.');
    }
    await _db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  /// Total spent per period, keyed by budget id.
  Future<Map<int, int>> getExpenseTotals() async {
    final rows = await _db.rawQuery(
      'SELECT budgetId, COALESCE(SUM(amount), 0) AS total '
      'FROM expenses GROUP BY budgetId',
    );
    return {
      for (final row in rows)
        row['budgetId'] as int: (row['total'] as num).round(),
    };
  }

  /// Everything the app stores, ready to be encoded as JSON.
  Future<Map<String, Object?>> exportData() async {
    final budgets = await _db.query('budgets', orderBy: 'startDate ASC, id ASC');
    final expenses = await _db.query('expenses', orderBy: 'date ASC, id ASC');

    final expensesByBudget = <int, List<Map<String, Object?>>>{};
    for (final expense in expenses) {
      (expensesByBudget[expense['budgetId'] as int] ??= []).add({
        'name': expense['name'],
        'amount': expense['amount'],
        'date': expense['date'],
      });
    }

    return {
      'app': 'my_pocket',
      'version': backupFormatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'budgets': [
        for (final budget in budgets)
          {
            'title': budget['title'],
            'startDate': budget['startDate'],
            'endDate': budget['endDate'],
            'income': budget['income'],
            'archived': budget['archived'],
            'expenses': expensesByBudget[budget['id']] ?? const [],
          },
      ],
    };
  }

  /// Reads a backup and reports which periods conflict with the database,
  /// without writing anything. Used to ask the user how to resolve conflicts.
  Future<BackupPreview> inspectBackup(Object? raw) async {
    final budgets = _parseBackup(raw);
    final conflicts = <BackupConflict>[];
    var newBudgets = 0;

    for (final budget in budgets) {
      final existing = await _findBudget(
        _db,
        budget.title,
        budget.startDate,
        budget.endDate,
      );
      if (existing == null) {
        newBudgets++;
        continue;
      }

      final localExpenses = await _db.query(
        'expenses',
        columns: ['name', 'amount', 'date'],
        where: 'budgetId = ?',
        whereArgs: [existing['id']],
      );
      conflicts.add(
        BackupConflict(
          title: existing['title'] as String,
          startDate: DateTime.parse(existing['startDate'] as String),
          endDate: DateTime.parse(existing['endDate'] as String),
          localIncome: (existing['income'] as num).round(),
          backupIncome: budget.income,
          newExpenses: _countMissingExpenses(localExpenses, budget.expenses),
        ),
      );
    }

    return BackupPreview(
      totalBudgets: budgets.length,
      newBudgets: newBudgets,
      conflicts: conflicts,
    );
  }

  /// Adds every period of a backup file.
  ///
  /// Periods that already exist (same title and dates) are handled according to
  /// [strategy]: skipped, merged (only missing expenses are added) or replaced
  /// (local expenses are swapped for the backup's). With [merge], the income of
  /// the local period is kept unless its [BackupConflict.key] is listed in
  /// [useBackupIncomeFor].
  ///
  /// New periods become archives unless the database has no active period at
  /// all — then the archive flags of the file are kept, which makes a restore on
  /// a fresh install behave exactly like the original data.
  Future<BackupImportSummary> importData(
    Object? raw, {
    BackupConflictStrategy strategy = BackupConflictStrategy.skip,
    Set<String> useBackupIncomeFor = const <String>{},
  }) async {
    final budgets = _parseBackup(raw);
    final keepFlags = await getActiveBudget() == null;
    var imported = 0;
    var skipped = 0;
    var merged = 0;
    var replaced = 0;
    var insertedExpenses = 0;

    await _db.transaction((txn) async {
      for (final budget in budgets) {
        final existing = await _findBudget(
          txn,
          budget.title,
          budget.startDate,
          budget.endDate,
        );

        if (existing != null) {
          final existingId = existing['id'] as int;
          if (strategy == BackupConflictStrategy.skip) {
            skipped++;
            continue;
          }
          if (strategy == BackupConflictStrategy.merge) {
            if (useBackupIncomeFor.contains(budget.key)) {
              await txn.update(
                'budgets',
                {'income': budget.income},
                where: 'id = ?',
                whereArgs: [existingId],
              );
            }
            insertedExpenses += await _mergeExpenses(
              txn,
              existingId,
              budget.expenses,
            );
            merged++;
            continue;
          }

          // replace: keep the local row (and its archived state), swap content.
          await txn.update(
            'budgets',
            {'income': budget.income},
            where: 'id = ?',
            whereArgs: [existingId],
          );
          await txn.delete(
            'expenses',
            where: 'budgetId = ?',
            whereArgs: [existingId],
          );
          for (final expense in budget.expenses) {
            await _insertExpense(txn, existingId, expense);
            insertedExpenses++;
          }
          replaced++;
          continue;
        }

        final isArchived = !keepFlags || budget.archived == 1;
        final budgetId = await txn.insert('budgets', {
          'title': budget.title,
          'startDate': isoDate(budget.startDate),
          'endDate': isoDate(budget.endDate),
          'income': budget.income,
          'archived': isArchived ? 1 : 0,
        });
        for (final expense in budget.expenses) {
          await _insertExpense(txn, budgetId, expense);
          insertedExpenses++;
        }
        imported++;
      }
    });

    return BackupImportSummary(
      imported: imported,
      skipped: skipped,
      expenses: insertedExpenses,
      merged: merged,
      replaced: replaced,
    );
  }

  static List<_ParsedBudget> _parseBackup(Object? raw) {
    final data = _asMap(raw, 'Isi file');
    final entries = data['budgets'];
    if (entries is! List) {
      throw const FormatException('File tidak berisi daftar rekap.');
    }

    final budgets = <_ParsedBudget>[];
    for (final entry in entries) {
      final item = _asMap(entry, 'Rekap');
      final expenses = item['expenses'];
      final parsedExpenses = <_ParsedExpense>[];
      if (expenses is List) {
        for (final expenseEntry in expenses) {
          final expense = _asMap(expenseEntry, 'Pengeluaran');
          parsedExpenses.add(
            _ParsedExpense(
              name: _asText(expense['name'], 'Nama pengeluaran'),
              amount: _asInt(expense['amount'], 'Nominal pengeluaran'),
              date: _asDate(expense['date'], 'Tanggal pengeluaran'),
            ),
          );
        }
      }
      budgets.add(
        _ParsedBudget(
          title: _asText(item['title'], 'Nama rekap'),
          startDate: _asDate(item['startDate'], 'Tanggal mulai'),
          endDate: _asDate(item['endDate'], 'Tanggal selesai'),
          income: _asInt(item['income'], 'Pemasukan'),
          archived: item['archived'] == 1 ? 1 : 0,
          expenses: parsedExpenses,
        ),
      );
    }
    return budgets;
  }

  static Future<Map<String, Object?>?> _findBudget(
    DatabaseExecutor db,
    String title,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final rows = await db.query(
      'budgets',
      where: 'title = ? AND startDate = ? AND endDate = ?',
      whereArgs: [title, isoDate(startDate), isoDate(endDate)],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Number of backup expenses that are not already present locally, taking
  /// duplicate entries into account.
  static int _countMissingExpenses(
    List<Map<String, Object?>> localRows,
    List<_ParsedExpense> backupExpenses,
  ) {
    final remaining = _localExpenseCounts(localRows);
    var missing = 0;
    for (final expense in backupExpenses) {
      final key = _expenseSignature(
        expense.name,
        expense.amount,
        isoDate(expense.date),
      );
      final available = remaining[key] ?? 0;
      if (available > 0) {
        remaining[key] = available - 1;
      } else {
        missing++;
      }
    }
    return missing;
  }

  static Future<int> _mergeExpenses(
    DatabaseExecutor db,
    int budgetId,
    List<_ParsedExpense> expenses,
  ) async {
    final localRows = await db.query(
      'expenses',
      columns: ['name', 'amount', 'date'],
      where: 'budgetId = ?',
      whereArgs: [budgetId],
    );
    final remaining = _localExpenseCounts(localRows);
    var inserted = 0;
    for (final expense in expenses) {
      final key = _expenseSignature(
        expense.name,
        expense.amount,
        isoDate(expense.date),
      );
      final available = remaining[key] ?? 0;
      if (available > 0) {
        remaining[key] = available - 1;
        continue;
      }
      await _insertExpense(db, budgetId, expense);
      inserted++;
    }
    return inserted;
  }

  static Map<String, int> _localExpenseCounts(
    List<Map<String, Object?>> rows,
  ) {
    final counts = <String, int>{};
    for (final row in rows) {
      final key = _expenseSignature(
        row['name'] as String,
        (row['amount'] as num).round(),
        row['date'] as String,
      );
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  static String _expenseSignature(String name, int amount, String isoDate) =>
      '${name.trim().toLowerCase()}\u0000$amount\u0000$isoDate';

  static Future<void> _insertExpense(
    DatabaseExecutor db,
    int budgetId,
    _ParsedExpense expense,
  ) async {
    await db.insert('expenses', {
      'budgetId': budgetId,
      'name': expense.name,
      'amount': expense.amount,
      'date': isoDate(expense.date),
    });
  }

  static Map<String, Object?> _asMap(Object? value, String label) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw FormatException('$label pada file tidak valid.');
  }

  static String _asText(Object? value, String label) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    throw FormatException('$label pada file tidak valid.');
  }

  /// Money is stored as whole Rupiah; fractional imports are rounded.
  static int _asInt(Object? value, String label) {
    if (value is num) return value.round();
    throw FormatException('$label pada file tidak valid.');
  }

  static DateTime _asDate(Object? value, String label) {
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('$label pada file tidak valid.');
  }

  Future<int> _totalExpenses(DatabaseExecutor db, int budgetId) async {
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total '
      'FROM expenses WHERE budgetId = ?',
      [budgetId],
    );
    return (rows.first['total'] as num).round();
  }
}

/// A validated period parsed from a backup file.
class _ParsedBudget {
  const _ParsedBudget({
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.income,
    required this.archived,
    required this.expenses,
  });

  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final int income;
  final int archived;
  final List<_ParsedExpense> expenses;

  String get key => backupConflictKey(title, startDate, endDate);
}

/// A validated expense parsed from a backup file.
class _ParsedExpense {
  const _ParsedExpense({
    required this.name,
    required this.amount,
    required this.date,
  });

  final String name;
  final int amount;
  final DateTime date;
}
