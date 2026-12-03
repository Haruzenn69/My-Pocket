import 'package:sqflite_common/sqlite_api.dart';

import 'models/budget.dart';
import 'models/expense.dart';

/// Remaining money of the active period, ready to be carried over.
class BudgetCarryOver {
  const BudgetCarryOver({required this.amount, required this.fromTitle});

  final double amount;
  final String fromTitle;
}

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

  Future<double> _totalExpenses(DatabaseExecutor db, int budgetId) async {
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total '
      'FROM expenses WHERE budgetId = ?',
      [budgetId],
    );
    return (rows.first['total'] as num).toDouble();
  }
}
