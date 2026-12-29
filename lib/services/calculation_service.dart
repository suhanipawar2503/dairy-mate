import 'dart:math';
import 'package:uuid/uuid.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/models/payment.dart';
import 'package:dairymate/utils/date_utils.dart';

/// Representation of a standard billing period's boundaries.
class BillingPeriodBoundaries {
  final DateTime startDate;
  final DateTime endDate;
  final int periodNumber;

  BillingPeriodBoundaries({
    required this.startDate,
    required this.endDate,
    required this.periodNumber,
  });

  /// Checks if a given date falls within these boundaries (inclusive).
  bool contains(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return !d.isBefore(startDate) && !d.isAfter(endDate);
  }

  /// Returns the total number of days in this period.
  int get daysCount => endDate.difference(startDate).inDays + 1;

  /// Returns a stable unique ID for this specific billing period.
  String get stableId => 'BILL_${startDate.year}_${startDate.month.toString().padLeft(2, '0')}_$periodNumber';
}

class MilkStats {
  final double todayTotal;
  final double monthlyAverage;
  final double periodTotal;
  final double periodAverage;
  final double monthlyCowTotal;
  final double monthlyBuffaloTotal;

  MilkStats({
    required this.todayTotal,
    required this.monthlyAverage,
    required this.periodTotal,
    required this.periodAverage,
    required this.monthlyCowTotal,
    required this.monthlyBuffaloTotal,
  });
}

class PaymentResult {
  final double totalPaid;
  final double pending;
  final double overpayment;
  final PaymentStatus status;

  PaymentResult({
    required this.totalPaid,
    required this.pending,
    required this.overpayment,
    required this.status,
  });
}

class MonthlySummary {
  final double totalAmount;
  final double cowAmount;
  final double buffaloAmount;
  final double totalMilk;
  final double cowMilk;
  final double buffaloMilk;
  final double paidAmount;
  final double pendingAmount;
  final double overpaidAmount;

  MonthlySummary({
    required this.totalAmount,
    required this.cowAmount,
    required this.buffaloAmount,
    required this.totalMilk,
    required this.cowMilk,
    required this.buffaloMilk,
    required this.paidAmount,
    required this.pendingAmount,
    required this.overpaidAmount,
  });
}

class CalculationService {
  // ---------------------------------------------------------------------------
  // BILLING PERIODS (SINGLE SOURCE OF TRUTH)
  // Period 1: 1–10
  // Period 2: 11–20
  // Period 3: 21–Last Day of Month (dynamically handles 28, 29, 30, 31 days)
  // ---------------------------------------------------------------------------

  static const int period1EndDay = 10;
  static const int period2EndDay = 20;
  static const double _epsilon = 0.1; // ₹0.10 tolerance for rounding issues

  /// Returns the number of days in a given month.
  static int getDaysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  /// Returns the canonical billing period index (1, 2, or 3) for a given date.
  /// This serves as the single source of truth for slot indexing.
  static int getBillNumber(DateTime date) {
    if (date.day <= period1EndDay) return 1;
    if (date.day <= period2EndDay) return 2;
    return 3;
  }

  /// Calculates the canonical billing period boundaries for a specific period number in a month.
  /// Period 3 end date is dynamic to handle any month length (28, 29, 30, 31 days).
  static BillingPeriodBoundaries getBillingPeriod(int year, int month, int periodNumber) {
    switch (periodNumber) {
      case 1:
        return BillingPeriodBoundaries(
          startDate: DateTime(year, month, 1),
          endDate: DateTime(year, month, period1EndDay),
          periodNumber: 1,
        );
      case 2:
        return BillingPeriodBoundaries(
          startDate: DateTime(year, month, period1EndDay + 1),
          endDate: DateTime(year, month, period2EndDay),
          periodNumber: 2,
        );
      case 3:
      default:
        return BillingPeriodBoundaries(
          startDate: DateTime(year, month, period2EndDay + 1),
          endDate: DateTime(year, month, getDaysInMonth(year, month)),
          periodNumber: 3,
        );
    }
  }

  /// Calculates the canonical billing period boundaries for any given date.
  static BillingPeriodBoundaries getBillingPeriodForDate(DateTime date) {
    return getBillingPeriod(date.year, date.month, getBillNumber(date));
  }

  /// Gets the boundaries for a live billing draft (e.g., "Till Today").
  /// Start: Canonical start of the current period (1st, 11th, or 21st).
  /// End: The current date (capped at today for live progress preview).
  static BillingPeriodBoundaries getDraftBoundaries() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final period = getBillingPeriodForDate(today);
    
    return BillingPeriodBoundaries(
      startDate: period.startDate,
      endDate: today,
      periodNumber: period.periodNumber,
    );
  }

  // ---------------------------------------------------------------------------
  // BILLING CALCULATIONS
  // ---------------------------------------------------------------------------

  /// Generates a BillingPeriod object from milk records and rates.
  static BillingPeriod calculatePeriodBill({
    required List<MilkRecord> records,
    required DateTime startDate,
    required DateTime endDate,
    required double cowRate,
    required double buffaloRate,
    BillStatus status = BillStatus.draft,
    String? id,
    double paidAmount = 0.0,
  }) {
    // Sort records chronologically
    final sortedRecords = List<MilkRecord>.from(records)..sort((a, b) => a.date.compareTo(b.date));

    final qty = calculateQuantities(records);

    final cowAmount = qty['cowTotal']! * cowRate;
    final buffaloAmount = qty['buffaloTotal']! * buffaloRate;

    return BillingPeriod(
      id: id ?? const Uuid().v4(),
      startDate: startDate,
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
      paidAmount: paidAmount,
      dailyRecords: sortedRecords,
      status: status,
    );
  }

  /// Recalculates a billing period with new rates.
  static BillingPeriod recalculateBillWithRates(BillingPeriod period, double cowRate, double buffaloRate) {
    final cowAmount = period.cowQuantity * cowRate;
    final buffaloAmount = period.buffaloQuantity * buffaloRate;

    return period.copyWith(
      cowRate: cowRate,
      buffaloRate: buffaloRate,
      cowAmount: cowAmount,
      buffaloAmount: buffaloAmount,
      totalAmount: cowAmount + buffaloAmount,
    );
  }

  /// Recalculates a billing period's quantities using the latest records, keeping its current rates and paid amount.
  static BillingPeriod recalculateBillQuantities(BillingPeriod period, List<MilkRecord> records, {double? paidAmount}) {
    return calculatePeriodBill(
      records: records,
      startDate: period.startDate,
      endDate: period.endDate,
      cowRate: period.cowRate,
      buffaloRate: period.buffaloRate,
      status: period.status,
      id: period.id,
      paidAmount: paidAmount ?? period.paidAmount,
    ).copyWith(
      createdAt: period.createdAt,
    );
  }

  // ---------------------------------------------------------------------------
  // PAYMENT CALCULATIONS (ONE SOURCE OF TRUTH)
  // ---------------------------------------------------------------------------

  static double calculateTotalPaid(List<Payment> payments) {
    return payments.fold<double>(0, (sum, p) => sum + p.amount);
  }

  static PaymentResult calculatePaymentResult(double totalAmount, double paidAmount) {
    final pending = max(0.0, totalAmount - paidAmount);
    final overpayment = max(0.0, paidAmount - totalAmount);

    PaymentStatus status;
    if (paidAmount < _epsilon) {
      status = PaymentStatus.unpaid;
    } else if (paidAmount < totalAmount - _epsilon) {
      status = PaymentStatus.partiallyPaid;
    } else if (paidAmount > totalAmount + _epsilon) {
      status = PaymentStatus.overpaid;
    } else {
      status = PaymentStatus.paid;
    }

    return PaymentResult(
      totalPaid: paidAmount,
      pending: pending,
      overpayment: overpayment,
      status: status,
    );
  }

  // ---------------------------------------------------------------------------
  // MILK & ANALYTICS
  // ---------------------------------------------------------------------------

  /// Calculates real-time milk stats for today, current period (Till Today), and current month (Till Today).
  static MilkStats calculateMilkStats(List<MilkRecord> records) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    // Period boundaries strictly capped at today
    final draft = getDraftBoundaries();
    
    double todayTotal = 0;
    List<MilkRecord> monthRecords = [];
    List<MilkRecord> periodRecords = [];
    double monthlyCowTotal = 0;
    double monthlyBuffaloTotal = 0;

    for (final r in records) {
      final recordDate = DateTime(r.date.year, r.date.month, r.date.day);
      
      // Today's total
      if (AppDateUtils.isSameDay(r.date, today)) {
        todayTotal += r.totalMilk;
      }
      
      // Period stats: Start Date -> Today
      if (draft.contains(r.date)) {
        periodRecords.add(r);
      }
      
      // Monthly stats: 1st -> Today
      if (r.date.year == today.year && r.date.month == today.month && !recordDate.isAfter(today)) {
        monthRecords.add(r);
        monthlyCowTotal += r.cowTotal;
        monthlyBuffaloTotal += r.buffaloTotal;
      }
    }

    return MilkStats(
      todayTotal: todayTotal,
      monthlyAverage: calculateAverageDailyMilk(monthRecords, today.day),
      periodTotal: periodRecords.fold<double>(0, (sum, r) => sum + r.totalMilk),
      periodAverage: calculateAverageDailyMilk(periodRecords, draft.daysCount),
      monthlyCowTotal: monthlyCowTotal,
      monthlyBuffaloTotal: monthlyBuffaloTotal,
    );
  }

  /// Calculates monthly summary from FINAL bills plus current live draft.
  static MonthlySummary calculateMonthlySummary({
    required List<BillingPeriod> bills,
    required BillingPeriod? liveDraft,
    required DateTime month,
  }) {
    final finalizedBills = bills.where((b) =>
        b.status == BillStatus.finalized &&
        b.startDate.year == month.year &&
        b.startDate.month == month.month);

    double totalAmt = liveDraft?.totalAmount ?? 0.0;
    double cowAmt = liveDraft?.cowAmount ?? 0.0;
    double buffaloAmt = liveDraft?.buffaloAmount ?? 0.0;
    
    double totalMilk = liveDraft?.totalMilk ?? 0.0;
    double cowMilk = liveDraft?.cowQuantity ?? 0.0;
    double buffaloMilk = liveDraft?.buffaloQuantity ?? 0.0;

    double totalPaid = 0.0;
    double totalPending = liveDraft?.totalAmount ?? 0.0;
    double totalOverpaid = 0.0;

    for (var b in finalizedBills) {
      totalAmt += b.totalAmount;
      cowAmt += b.cowAmount;
      buffaloAmt += b.buffaloAmount;
      
      totalMilk += b.totalMilk;
      cowMilk += b.cowQuantity;
      buffaloMilk += b.buffaloQuantity;

      final res = calculatePaymentResult(b.totalAmount, b.paidAmount);
      totalPaid += res.totalPaid;
      totalPending += res.pending;
      totalOverpaid += res.overpayment;
    }

    return MonthlySummary(
      totalAmount: totalAmt,
      cowAmount: cowAmt,
      buffaloAmount: buffaloAmt,
      totalMilk: totalMilk,
      cowMilk: cowMilk,
      buffaloMilk: buffaloMilk,
      paidAmount: totalPaid,
      pendingAmount: totalPending,
      overpaidAmount: totalOverpaid,
    );
  }

  static Map<String, double> calculateQuantities(List<MilkRecord> records) {
    double cowDay = 0, cowNight = 0, buffaloDay = 0, buffaloNight = 0;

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

  /// Calculates daily average. If divisor is provided, it calculates average over that time span.
  static double calculateAverageDailyMilk(List<MilkRecord> records, [int? divisor]) {
    if (records.isEmpty) return 0;
    final total = records.fold<double>(0, (sum, r) => sum + r.totalMilk);
    return total / (divisor ?? records.length);
  }

  // ---------------------------------------------------------------------------
  // BREEDING
  // ---------------------------------------------------------------------------

  /// Calculates expected calving date using standard gestation periods.
  /// Cow: ~283 days, Buffalo: ~310 days.
  /// This correctly accounts for months of varying lengths (28, 29, 30, 31 days).
  static DateTime calculateExpectedCalvingDate(DateTime breedingDate, String category, AppSettings settings) {
    final isCow = category.toLowerCase() == 'cow';
    final daysToAdd = isCow ? 283 : 310;
    return breedingDate.add(Duration(days: daysToAdd));
  }
}
