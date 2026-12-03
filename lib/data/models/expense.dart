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
  final double amount;
  final DateTime date;

  factory Expense.fromMap(Map<String, Object?> map) {
    return Expense(
      id: map['id'] as int?,
      budgetId: map['budgetId'] as int,
      name: map['name'] as String,
      amount: (map['amount'] as num).toDouble(),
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
