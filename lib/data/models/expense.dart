import 'budget.dart' show isoDate;

/// A single expense belonging to a [Budget] (budgetId).
class Expense {
  const Expense({
    this.id,
    required this.budgetId,
    required this.name,
    required this.amount,
    required this.date,
  });

  final int? id;
  final int budgetId;
  final String name;

  /// Whole Rupiah, so totals never drift.
  final int amount;
  final DateTime date;

  factory Expense.fromMap(Map<String, Object?> map) {
    return Expense(
      id: map['id'] as int?,
      budgetId: map['budgetId'] as int,
      name: map['name'] as String,
      // Legacy rows may be stored as REAL; round them to whole Rupiah.
      amount: (map['amount'] as num).round(),
      date: DateTime.parse(map['date'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'budgetId': budgetId,
      'name': name,
      'amount': amount,
      'date': isoDate(date),
    };
  }
}
