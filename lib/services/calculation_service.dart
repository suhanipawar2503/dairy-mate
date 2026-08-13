import 'package:uuid/uuid.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/weekly_bill.dart';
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
  static double calculateCowTotal(MilkRecord record) => record.cowDay + record.cowNight;

  static double calculateBuffaloTotal(MilkRecord record) => record.buffaloDay + record.buffaloNight;

  static double calculateTotalMilk(MilkRecord record) => calculateCowTotal(record) + calculateBuffaloTotal(record);

  static Map<String, double> calculateQuantities(List<MilkRecord> records) {
    double cowDay = 0, cowNight = 0, buffaloDay = 0, buffaloNight = 0;
    for (var r in records) {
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
      return MilkStats(todayTotal: 0.0, monthlyAverage: 0.0);
    }

    final today = AppDateUtils.formatDateToIso(DateTime.now());
    double todayTotal = 0.0;
    try {
      final todayRecord = records.firstWhere(
        (r) => AppDateUtils.formatDateToIso(r.date) == today,
      );
      todayTotal = todayRecord.totalMilk;
    } catch (_) {}

    final now = DateTime.now();
    final firstOfMonth = DateTime(now.year, now.month, 1);
    final monthRecords = records.where((r) => r.date.isAfter(firstOfMonth.subtract(const Duration(seconds: 1)))).toList();
    
    double monthlyAverage = 0.0;
    if (monthRecords.isNotEmpty) {
      final total = monthRecords.fold(0.0, (sum, r) => sum + r.totalMilk);
      monthlyAverage = total / monthRecords.length;
    }

    return MilkStats(
      todayTotal: todayTotal,
      monthlyAverage: monthlyAverage,
    );
  }

  static WeeklyBill calculateWeeklyBill({
    required List<MilkRecord> records,
    required DateTime startDate,
    required DateTime endDate,
    required AppSettings settings,
  }) {
    final qty = calculateQuantities(records);
    final cowAmount = qty['cowTotal']! * settings.cowRate;
    final buffaloAmount = qty['buffaloTotal']! * settings.buffaloRate;

    return WeeklyBill(
      id: const Uuid().v4(),
      startDate: startDate,
      endDate: endDate,
      cowDayQuantity: qty['cowDay']!,
      cowNightQuantity: qty['cowNight']!,
      cowQuantity: qty['cowTotal']!,
      buffaloDayQuantity: qty['buffaloDay']!,
      buffaloNightQuantity: qty['buffaloNight']!,
      buffaloQuantity: qty['buffaloTotal']!,
      cowRate: settings.cowRate,
      buffaloRate: settings.buffaloRate,
      cowAmount: cowAmount,
      buffaloAmount: buffaloAmount,
      totalAmount: cowAmount + buffaloAmount,
    );
  }

  static double calculateAverageDailyMilk(List<MilkRecord> records) {
    if (records.isEmpty) return 0.0;
    final total = records.fold(0.0, (sum, r) => sum + r.totalMilk);
    return total / records.length;
  }

  static DateTime calculateExpectedCalvingDate(DateTime breedingDate, String category, AppSettings settings) {
    final days = category.toLowerCase() == 'cow' 
        ? settings.cowGestationDays 
        : settings.buffaloGestationDays;
    return breedingDate.add(Duration(days: days));
  }
}
