/// Formats a price in cents as dollars, e.g. 219 -> "$2.19".
String formatCents(int cents) {
  final dollars = cents ~/ 100;
  final remainder = (cents % 100).toString().padLeft(2, '0');
  return '\$$dollars.$remainder';
}

/// Parses text typed by the user (e.g. "15", "15.5", "$15.50") into cents.
/// Returns null if the text is not a valid amount with at most 2 decimals.
int? parseDollarsToCents(String input) {
  final text = input.trim().replaceAll('\$', '');
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;

  final dollars = int.parse(match.group(1)!);
  final cents = int.parse((match.group(2) ?? '').padRight(2, '0'));
  return dollars * 100 + cents;
}
