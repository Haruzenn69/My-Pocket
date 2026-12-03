/// A budgeting period: an income for a date range, with expenses recorded
/// against it.
class Budget {
  const Budget({
    this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.income,
    this.archived = false,
  });

  final int? id;
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final double income;

  /// Archived periods are kept for history and cannot be edited.
  final bool archived;

  factory Budget.fromMap(Map<String, Object?> map) {
    return Budget(
      id: map['id'] as int?,
      title: map['title'] as String,
      startDate: DateTime.parse(map['startDate'] as String),
      endDate: DateTime.parse(map['endDate'] as String),
      income: (map['income'] as num).toDouble(),
      archived: (map['archived'] as int? ?? 0) == 1,
    );
  }

  /// Only the dates are serialized as ISO strings (yyyy-MM-dd); the id is
  /// omitted so inserts let SQLite assign it.
  Map<String, Object?> toMap() {
    return {
      'title': title,
      'startDate': isoDate(startDate),
      'endDate': isoDate(endDate),
      'income': income,
      'archived': archived ? 1 : 0,
    };
  }
}

String isoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
