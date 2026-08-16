import 'package:uuid/uuid.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/utils/date_utils.dart';

class MilkStats {
  final double todayTotal;
  final double monthlyAverage;

  MilkStats({
    required this.todayTotal,
    required this.monthlyAverage,
  });
}

class CalculationService {
  // -----------------------------
  // Milk Calculations
  // -----------------------------

  static double calculateCowTotal(MilkRecord record) =>
      record.cowDay + record.cowNight;

  static double calculateBuffaloTotal(MilkRecord record) =>
      record.buffaloDay + record.buffaloNight;

  static double calculateTotalMilk(MilkRecord record) =>
      calculateCowTotal(record) + calculateBuffaloTotal(record);

  static Map<String, double> calculateQuantities(List<MilkRecord> records) {
    double cowDay = 0;
    double cowNight = 0;
    double buffaloDay = 0;
    double buffaloNight = 0;

    for (final r in records) {
      cowDay += r.cowDay;
      cowNight += r.cowNight;
      buffaloDay += r.buffaloDay;
      buffaloNight += r.buffaloNight;
    }

    return {
      'cowDay': cowDay,
      'cowNight': cowNight,
      'cowTotal': cowDay + cowNight,
      'buffaloDay': buffaloDay,
      'buffaloNight': buffaloNight,
      'buffaloTotal': buffaloDay + buffaloNight,
      'total': cowDay + cowNight + buffaloDay + buffaloNight,
    };
  }

  static MilkStats calculateMilkStats(List<MilkRecord> records) {
    if (records.isEmpty) {
      return MilkStats(todayTotal: 0, monthlyAverage: 0);
    }

    final todayIso = AppDateUtils.formatDateToIso(DateTime.now());

    double todayTotal = 0;

    try {
      final todayRecord = records.firstWhere(
            (r) => AppDateUtils.formatDateToIso(r.date) == todayIso,
      );
      todayTotal = todayRecord.totalMilk;
    } catch (_) {}

    final now = DateTime.now();

    final monthRecords = records.where((r) {
      return r.date.year == now.year && r.date.month == now.month;
    }).toList();

    double monthlyAverage = 0;

    if (monthRecords.isNotEmpty) {
      final total = monthRecords.fold<double>(
        0,
            (sum, r) => sum + r.totalMilk,
      );

      monthlyAverage = total / monthRecords.length;
    }

    return MilkStats(
      todayTotal: todayTotal,
      monthlyAverage: monthlyAverage,
    );
  }

  // -----------------------------
  // Phase 6.7 - 10-Day Billing
  // -----------------------------

  static Map<String, dynamic> getBillingPeriodForDate(DateTime date) {
    final year = date.year;
    final month = date.month;

    if (date.day <= 10) {
      return {
        'startDate': DateTime(year, month, 1),
        'endDate': DateTime(year, month, 10),
        'periodNumber': 1,
      };
    }

    if (date.day <= 20) {
      return {
        'startDate': DateTime(year, month, 11),
        'endDate': DateTime(year, month, 20),
        'periodNumber': 2,
      };
    }

    return {
      'startDate': DateTime(year, month, 21),
      'endDate': DateTime(year, month + 1, 0), // Last day
      'periodNumber': 3,
    };
  }

  static Map<String, dynamic> getCurrentBillingPeriod() {
    return getBillingPeriodForDate(DateTime.now());
  }

  static String getBillingPeriodTitle(DateTime start, DateTime end) {
    return "${AppDateUtils.formatShortDate(start)} - ${AppDateUtils.formatShortDate(end)}";
  }

  static int getBillNumber(DateTime startDate) {
    if (startDate.day == 1) return 1;
    if (startDate.day == 11) return 2;
    return 3;
  }

  static BillingPeriod calculatePeriodBill({
    required List<MilkRecord> records,
    required DateTime startDate,
    required DateTime endDate,
    required double cowRate,
    required double buffaloRate,
    BillStatus status = BillStatus.draft,
  }) {
    // Sort records to find the actual first entry date
    final sortedRecords = List<MilkRecord>.from(records)..sort((a, b) => a.date.compareTo(b.date));

    // Adjust startDate to the first record date if it's after the provided standard startDate
    DateTime actualStart = startDate;
    if (sortedRecords.isNotEmpty) {
      final firstRecordDate = sortedRecords.first.date;
      final simplifiedFirstDate = DateTime(firstRecordDate.year, firstRecordDate.month, firstRecordDate.day);
      // "ignore leading days with no milk records"
      if (simplifiedFirstDate.isAfter(startDate)) {
        actualStart = simplifiedFirstDate;
      }
    }

    final qty = calculateQuantities(records);

    final cowAmount = qty['cowTotal']! * cowRate;
    final buffaloAmount = qty['buffaloTotal']! * buffaloRate;

    return BillingPeriod(
      id: const Uuid().v4(),
      startDate: actualStart,
      endDate: endDate,
      cowDayQuantity: qty['cowDay']!,
      cowNightQuantity: qty['cowNight']!,
      cowQuantity: qty['cowTotal']!,
      buffaloDayQuantity: qty['buffaloDay']!,
      buffaloNightQuantity: qty['buffaloNight']!,
      buffaloQuantity: qty['buffaloTotal']!,
      cowRate: cowRate,
      buffaloRate: buffaloRate,
      cowAmount: cowAmount,
      buffaloAmount: buffaloAmount,
      totalAmount: cowAmount + buffaloAmount,
      dailyRecords: sortedRecords,
      status: status,
    );
  }

  // -----------------------------
  // Statistics
  // -----------------------------

  static double calculateAverageDailyMilk(List<MilkRecord> records) {
    if (records.isEmpty) return 0;

    final total = records.fold<double>(
      0,
          (sum, r) => sum + r.totalMilk,
    );

    return total / records.length;
  }

  // -----------------------------
  // Breeding
  // -----------------------------

  static DateTime calculateExpectedCalvingDate(
      DateTime breedingDate,
      String category,
      AppSettings settings,
      ) {
    final days = category.toLowerCase() == 'cow' ? 283 : 310;

    return breedingDate.add(Duration(days: days));
  }
}
