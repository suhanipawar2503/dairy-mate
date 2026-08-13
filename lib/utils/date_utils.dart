import 'package:intl/intl.dart';

class AppDateUtils {
  static final DateFormat isoFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat displayFormat = DateFormat('dd MMM yyyy');
  static final DateFormat displayFormatWithDay = DateFormat('EEEE, dd MMM yyyy');
  static final DateFormat monthYearFormat = DateFormat('MMMM yyyy');
  static final DateFormat shortMonthFormat = DateFormat('MMM yyyy');

  static String getTodayIso() {
    return isoFormat.format(DateTime.now());
  }

  static String formatIsoToDisplay(String isoDate) {
    try {
      final date = isoFormat.parse(isoDate);
      return displayFormat.format(date);
    } catch (e) {
      return isoDate;
    }
  }

  static String formatDateToIso(DateTime date) {
    return isoFormat.format(date);
  }

  static String getAdjacentIsoDate(String isoDate, int daysToAdd) {
    try {
      final date = isoFormat.parse(isoDate);
      final newDate = date.add(Duration(days: daysToAdd));
      return isoFormat.format(newDate);
    } catch (e) {
      return isoDate;
    }
  }

  static int getDaysDifferenceFromToday(String targetIsoDate) {
    try {
      final targetDate = isoFormat.parse(targetIsoDate);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
      return target.difference(today).inDays;
    } catch (e) {
      return 0;
    }
  }

  static bool isDateInPast(String targetIsoDate) {
    return getDaysDifferenceFromToday(targetIsoDate) < 0;
  }

  static Map<String, String> getWeekRangeForDate(String isoDate, {bool weekStartsWithMonday = true}) {
    try {
      final date = isoFormat.parse(isoDate);
      int weekday = date.weekday; // Monday = 1, Sunday = 7
      
      int daysToSubtract;
      if (weekStartsWithMonday) {
        daysToSubtract = weekday - 1;
      } else {
        daysToSubtract = weekday % 7;
      }

      final startDate = date.subtract(Duration(days: daysToSubtract));
      final endDate = startDate.add(const Duration(days: 6));

      return {
        'start': isoFormat.format(startDate),
        'end': isoFormat.format(endDate),
      };
    } catch (e) {
      return {'start': isoDate, 'end': isoDate};
    }
  }

  static String formatWeekRangeDisplay(String startIso, String endIso) {
    try {
      final startDate = isoFormat.parse(startIso);
      final endDate = isoFormat.parse(endIso);
      final fmtShort = DateFormat('dd MMM');
      final fmtYear = DateFormat('dd MMM yyyy');
      return '${fmtShort.format(startDate)} - ${fmtYear.format(endDate)}';
    } catch (e) {
      return '$startIso - $endIso';
    }
  }

  static String formatCurrency(double amount) {
    final formatter = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    return formatter.format(amount);
  }

  static String formatQuantity(double liters) {
    if (liters % 1.0 == 0.0) {
      return '${liters.toStringAsFixed(0)} L';
    } else {
      return '${liters.toStringAsFixed(1)} L';
    }
  }
}
