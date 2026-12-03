import 'package:sqflite_common/sqlite_api.dart';

import 'models/budget.dart';
import 'models/expense.dart';

/// All budget and expense persistence goes through this class.
class BudgetRepository {
  BudgetRepository(this._db);

  final Database _db;

  Future<List<Budget>> getBudgets() async {
    final rows = await _db.query('budgets', orderBy: 'id DESC');
    return rows.map(Budget.fromMap).toList();
  }

  Future<Budget?> getBudget(int id) async {
    final rows = await _db.query('budgets', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Budget.fromMap(rows.first);
  }

  Future<int> createBudget(Budget budget) async {
    return _db.insert('budgets', budget.toMap());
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
    return _db.insert('expenses', expense.toMap());
  }

  Future<void> deleteExpense(int id) async {
    await _db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}
