/// Converts a date to the 'yyyy-MM-dd' text stored in the database.
/// This format sorts correctly as plain text, which keeps date queries simple.
String toDbDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Converts a 'yyyy-MM-dd' database date back to a DateTime.
DateTime fromDbDate(String text) => DateTime.parse(text);
