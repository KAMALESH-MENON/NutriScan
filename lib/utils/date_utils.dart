import 'package:intl/intl.dart';

class DateUtilsX {
  static String dateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  static String prettyDay(DateTime date) {
    final today = DateTime.now();
    final todayKey = dateKey(today);
    final selectedKey = dateKey(date);

    if (todayKey == selectedKey) {
      return 'Today';
    }
    if (dateKey(today.subtract(const Duration(days: 1))) == selectedKey) {
      return 'Yesterday';
    }

    return DateFormat('EEE, MMM d').format(date);
  }
}
