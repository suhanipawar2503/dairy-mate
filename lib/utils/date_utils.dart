import 'package:intl/intl.dart';

class AppDateUtils {
  static final DateFormat isoFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat displayFormat = DateFormat('dd MMM yyyy');
  static final DateFormat displayFormatWithDay = DateFormat('EEEE, dd MMM yyyy');
  static final DateFormat monthYearFormat = DateFormat('MMMM yyyy');
  static final DateFormat shortMonthFormat = DateFormat('MMM yyyy');
  static final DateFormat shortDateFormat = DateFormat('d MMM');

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

  static String formatShortDate(DateTime date) {
    return shortDateFormat.format(date);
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

  /// Phase 6.7: 10-Day Billing Periods
  /// Period 1: 1-10
  /// Period 2: 11-20
  /// Period 3: 21-End of month
  static Map<String, dynamic> getBillingPeriodForDate(DateTime date) {
    final year = date.year;
    final month = date.month;
    final day = date.day;

    DateTime start;
    DateTime end;
    int periodNumber;

    if (day <= 10) {
      start = DateTime(year, month, 1);
      end = DateTime(year, month, 10);
      periodNumber = 1;
    } else if (day <= 20) {
      start = DateTime(year, month, 11);
      end = DateTime(year, month, 20);
      periodNumber = 2;
    } else {
      start = DateTime(year, month, 21);
      // Last day of month
      end = DateTime(year, month + 1, 0);
      periodNumber = 3;
    }

    return {
      'startDate': start,
      'endDate': end,
      'periodNumber': periodNumber,
    };
  }

  static Map<String, dynamic> getCurrentBillingPeriod() {
    return getBillingPeriodForDate(DateTime.now());
  }

  static String formatRangeDisplay(DateTime start, DateTime end) {
    final fmtDayMonth = DateFormat('d MMM');
    final fmtFull = DateFormat('d MMM yyyy');
    
    // If same year, show year only once at the end
    if (start.year == end.year) {
      return '${fmtDayMonth.format(start)} – ${fmtFull.format(end)}';
    }
    return '${fmtFull.format(start)} – ${fmtFull.format(end)}';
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

  // Terminology updated: formatPeriodRangeDisplay
  static String formatPeriodRangeDisplay(String startIso, String endIso) {
    try {
      final startDate = isoFormat.parse(startIso);
      final endDate = isoFormat.parse(endIso);
      return formatRangeDisplay(startDate, endDate);
    } catch (e) {
      return '$startIso - $endIso';
    }
  }
}
