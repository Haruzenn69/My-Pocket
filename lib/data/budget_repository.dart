import 'package:sqflite_common/sqlite_api.dart';

import 'models/budget.dart';
import 'models/expense.dart';

/// Remaining money of the active period, ready to be carried over.
class BudgetCarryOver {
  const BudgetCarryOver({required this.amount, required this.fromTitle});

  final double amount;
  final String fromTitle;
}

/// How many periods a backup file added to (or skipped because they already
/// existed in) the database.
class BackupImportSummary {
  const BackupImportSummary({
    required this.imported,
    required this.skipped,
    required this.expenses,
  });

  final int imported;
  final int skipped;
  final int expenses;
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

  /// Adds a top-up income to an active period.
  Future<void> addIncome(int budgetId, double amount) async {
    await _db.rawUpdate(
      'UPDATE budgets SET income = income + ? '
      'WHERE id = ? AND archived = 0',
      [amount, budgetId],
    );
  }

  /// Expenses are removed by the foreign key cascade.
  Future<void> deleteBudget(int id) async {
    await _db.delete('budgets', where: 'id = ?', whereArgs: [id]);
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
    await _db.delete(
      'expenses',
      where: 'id = ? AND budgetId IN '
          '(SELECT id FROM budgets WHERE archived = 0)',
      whereArgs: [id],
    );
  }

  /// Total spent per period, keyed by budget id.
  Future<Map<int, double>> getExpenseTotals() async {
    final rows = await _db.rawQuery(
      'SELECT budgetId, COALESCE(SUM(amount), 0) AS total '
      'FROM expenses GROUP BY budgetId',
    );
    return {
      for (final row in rows)
        row['budgetId'] as int: (row['total'] as num).toDouble(),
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

  /// Adds every period of a backup file. Periods that already exist (same
  /// title and dates) are skipped, so importing the same file twice is safe.
  ///
  /// Imported periods become archives unless the database has no active period
  /// at all — then the archive flags of the file are kept, which makes a
  /// restore on a fresh install behave exactly like the original data.
  Future<BackupImportSummary> importData(Object? raw) async {
    final data = _asMap(raw, 'Isi file');
    final entries = data['budgets'];
    if (entries is! List) {
      throw const FormatException('File tidak berisi daftar rekap.');
    }

    final keepFlags = await getActiveBudget() == null;
    var imported = 0;
    var skipped = 0;
    var insertedExpenses = 0;

    await _db.transaction((txn) async {
      for (final entry in entries) {
        final item = _asMap(entry, 'Rekap');
        final title = _asText(item['title'], 'Nama rekap');
        final startDate = _asDate(item['startDate'], 'Tanggal mulai');
        final endDate = _asDate(item['endDate'], 'Tanggal selesai');
        final income = _asNumber(item['income'], 'Pemasukan');

        final existing = await txn.query(
          'budgets',
          where: 'title = ? AND startDate = ? AND endDate = ?',
          whereArgs: [title, isoDate(startDate), isoDate(endDate)],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          skipped++;
          continue;
        }

        final isArchived = !keepFlags || item['archived'] == 1;
        final budgetId = await txn.insert('budgets', {
          'title': title,
          'startDate': isoDate(startDate),
          'endDate': isoDate(endDate),
          'income': income,
          'archived': isArchived ? 1 : 0,
        });

        final expenses = item['expenses'];
        if (expenses is List) {
          for (final expenseEntry in expenses) {
            final expense = _asMap(expenseEntry, 'Pengeluaran');
            await txn.insert('expenses', {
              'budgetId': budgetId,
              'name': _asText(expense['name'], 'Nama pengeluaran'),
              'amount': _asNumber(expense['amount'], 'Nominal pengeluaran'),
              'date': isoDate(_asDate(expense['date'], 'Tanggal pengeluaran')),
            });
            insertedExpenses++;
          }
        }
        imported++;
      }
    });

    return BackupImportSummary(
      imported: imported,
      skipped: skipped,
      expenses: insertedExpenses,
    );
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

  static double _asNumber(Object? value, String label) {
    if (value is num) return value.toDouble();
    throw FormatException('$label pada file tidak valid.');
  }

  static DateTime _asDate(Object? value, String label) {
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('$label pada file tidak valid.');
  }

  Future<double> _totalExpenses(DatabaseExecutor db, int budgetId) async {
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total '
      'FROM expenses WHERE budgetId = ?',
      [budgetId],
    );
    return (rows.first['total'] as num).toDouble();
  }
}
