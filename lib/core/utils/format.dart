import 'package:intl/intl.dart';

String money(int paise) => NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: paise % 100 == 0 ? 0 : 2,
).format(paise / 100);
String dayLabel(DateTime date) => DateFormat('EEE, d MMM').format(date);
String timeLabel(DateTime date) => DateFormat('h:mm a').format(date);
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
int? parseMoney(String input) {
  if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(input.trim())) return null;
  final parts = input.trim().split('.');
  return int.parse(parts.first) * 100 +
      (parts.length == 2 ? int.parse(parts.last.padRight(2, '0')) : 0);
}
