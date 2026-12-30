import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/models/payment.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';

enum MainTab { home, milk, bills, breeding }
enum MilkFilter { today, thisPeriod, thisMonth, custom, all }

class DairyProvider extends ChangeNotifier {
  final DairyRepository _repository;
  final String _uid;

  StreamSubscription? _milkSub;
  StreamSubscription? _billingPeriodsSub;
  StreamSubscription? _paymentsSub;
  StreamSubscription? _breedingSub;
  StreamSubscription? _settingsSub;
  StreamSubscription? _userSub;

  DairyProvider(this._repository, [this._uid = '']) {
    _init();
  }

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  MainTab _currentTab = MainTab.home;
  MainTab get currentTab => _currentTab;

  String? _userName;
  String? get userName => _userName;

  List<MilkRecord> _milkRecords = [];
  List<MilkRecord> get milkRecords => _milkRecords;

  List<BillingPeriod> _billingPeriods = [];
  List<BillingPeriod> get billingPeriods => _billingPeriods;

  List<Payment> _allPayments = [];
  List<Payment> get allPayments => _allPayments;

  List<DateTime> _missingMilkDatesCurrentPeriod = [];
  List<DateTime> get missingMilkDatesCurrentPeriod => _missingMilkDatesCurrentPeriod;

  DateTime? _pendingMilkDate;
  DateTime? get pendingMilkDate => _pendingMilkDate;

  MilkFilter _milkFilter = MilkFilter.all;
  MilkFilter get milkFilter => _milkFilter;

  DateTime? _customFilterStart;
  DateTime? get customFilterStart => _customFilterStart;
  DateTime? _customFilterEnd;
  DateTime? get customFilterEnd => _customFilterEnd;

  List<BreedingRecord> _breedingRecords = [];
  List<BreedingRecord> get breedingRecords => _breedingRecords;

  AppSettings _settings = AppSettings();
  AppSettings get settings => _settings;

  bool _isSyncing = false;
  bool _isConsolidating = false;

  void _setLoading(bool value) {
    if (_isLoading == value) return;
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    _setLoading(true);
    _error = null;

    try {
      final results = await Future.wait([
        _repository.getMilkRecords(),
        _repository.getBillingPeriods(),
        _repository.getAllPayments(),
        _repository.getBreedingRecords(),
        _repository.getSettings(),
        _repository.getUserName(),
      ]);

      _milkRecords = results[0] as List<MilkRecord>;
      _billingPeriods = results[1] as List<BillingPeriod>;
      _allPayments = results[2] as List<Payment>;
      _breedingRecords = results[3] as List<BreedingRecord>;
      _settings = results[4] as AppSettings;
      _userName = results[5] as String?;

      _detectMissingMilkDates();
      await _syncHistoricalBills();
      await _consolidateAllPayments();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUserName() async {
    try {
      _userName = await _repository.getUserName();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> backgroundRefresh() async {
    try {
      final results = await Future.wait([
        _repository.getMilkRecords(),
        _repository.getBillingPeriods(),
        _repository.getAllPayments(),
        _repository.getBreedingRecords(),
        _repository.getSettings(),
        _repository.getUserName(),
      ]);

      _milkRecords = results[0] as List<MilkRecord>;
      _billingPeriods = results[1] as List<BillingPeriod>;
      _allPayments = results[2] as List<Payment>;
      _breedingRecords = results[3] as List<BreedingRecord>;
      _settings = results[4] as AppSettings;
      _userName = results[5] as String?;

      _detectMissingMilkDates();
      await _syncHistoricalBills();
      await _consolidateAllPayments();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> _cancelSubs() async {
    await _milkSub?.cancel();
    await _billingPeriodsSub?.cancel();
    await _paymentsSub?.cancel();
    await _breedingSub?.cancel();
    await _settingsSub?.cancel();
    await _userSub?.cancel();
  }

  void _init() {
    _isLoading = true;
    _setupListeners();
  }

  void _setupListeners() {
    _milkSub = _repository.watchMilkRecords().listen(
      (records) {
        _milkRecords = records;
        _detectMissingMilkDates();
        _syncHistoricalBills();
        notifyListeners();
      },
      onError: (e) => debugPrint("Milk Sub Error: $e"),
    );

    _billingPeriodsSub = _repository.watchBillingPeriods().listen(
      (periods) {
        _billingPeriods = periods;
        if (_isLoading) _isLoading = false;
        _syncHistoricalBills();
        notifyListeners();
      },
      onError: (e) => debugPrint("Billing Sub Error: $e"),
    );

    _paymentsSub = _repository.watchAllPayments().listen(
      (payments) {
        _allPayments = payments;
        
        // Cleanup check: If multiple records exist for any bill, or records have non-deterministic IDs, trigger consolidation.
        bool needsConsolidation = false;
        final Set<String> billIds = {};
        for (var p in _allPayments) {
          if (billIds.contains(p.billId) || !p.id.startsWith('pay_')) {
            needsConsolidation = true;
            break;
          }
          billIds.add(p.billId);
        }
        
        if (needsConsolidation) {
           _consolidateAllPayments();
        }
        notifyListeners();
      },
      onError: (e) => debugPrint("Payments Sub Error: $e"),
    );

    _breedingSub = _repository.watchBreedingRecords().listen(
      (records) {
        _breedingRecords = records;
        notifyListeners();
      },
      onError: (e) => debugPrint("Breeding Sub Error: $e"),
    );

    _settingsSub = _repository.watchSettings().listen(
      (settings) {
        _settings = settings;
        notifyListeners();
      },
      onError: (e) => debugPrint("Settings Sub Error: $e"),
    );

    _userSub = _repository.watchUserName().listen(
      (name) {
        _userName = name;
        notifyListeners();
      },
      onError: (e) => debugPrint("User Sub Error: $e"),
    );
  }

  @override
  void dispose() {
    _cancelSubs();
    super.dispose();
  }

  void _detectMissingMilkDates() {
    final now = DateTime.now();
    final todayNormalized = DateTime(now.year, now.month, now.day);
    final currentPeriod = CalculationService.getBillingPeriodForDate(todayNormalized);
    _missingMilkDatesCurrentPeriod = _getMissingDatesInRange(currentPeriod.startDate, todayNormalized);
  }

  List<DateTime> _getMissingDatesInRange(DateTime start, DateTime end, {bool ignoreTodayLimit = false}) {
    final Set<String> existingDates = _milkRecords
        .map((r) => AppDateUtils.formatDateToIso(r.date))
        .toSet();

    final List<DateTime> missing = [];
    DateTime current = DateTime(start.year, start.month, start.day);
    
    DateTime effectiveEnd;
    if (ignoreTodayLimit) {
      effectiveEnd = DateTime(end.year, end.month, end.day);
    } else {
      final now = DateTime.now();
      final todayNormalized = DateTime(now.year, now.month, now.day);
      effectiveEnd = end.isAfter(todayNormalized) ? todayNormalized : end;
    }
    
    while (!current.isAfter(effectiveEnd)) {
      final currentIso = AppDateUtils.formatDateToIso(current);
      if (!existingDates.contains(currentIso)) {
        missing.add(current);
      }
      current = current.add(const Duration(days: 1));
    }
    return missing..sort((a, b) => a.compareTo(b));
  }

  List<DateTime> getMissingMilkDatesForMonth(DateTime month) {
    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0);
    return _getMissingDatesInRange(startOfMonth, endOfMonth);
  }

  /// Synchronizes billing periods based on milk records.
  /// Finalizes periods that are either historical (ended before today)
  /// OR "complete" (all days in the period have milk records).
  Future<void> _syncHistoricalBills() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final now = DateTime.now();
      final todayNormalized = DateTime(now.year, now.month, now.day);

      // Map existing finalized bills by their start date for safer lookup than ID
      final Map<String, BillingPeriod> finalizedByStart = {
        for (var b in _billingPeriods.where((b) => b.status == BillStatus.finalized))
          AppDateUtils.formatDateToIso(b.startDate): b
      };

      // Identify all periods that have at least one milk record
      final Map<String, BillingPeriodBoundaries> potentialPeriods = {};
      for (final record in _milkRecords) {
        final period = CalculationService.getBillingPeriodForDate(record.date);
        potentialPeriods[period.stableId] = period;
      }
      
      for (final boundaries in potentialPeriods.values) {
        final startDateIso = AppDateUtils.formatDateToIso(boundaries.startDate);
        
        // Skip if this period is already finalized (checked by start date)
        if (finalizedByStart.containsKey(startDateIso)) continue;

        final periodRecords = _milkRecords.where((r) => boundaries.contains(r.date)).toList();
        if (periodRecords.isEmpty) continue;

        bool shouldFinalize = false;
        
        // Condition 1: Period has ended (Historical)
        if (boundaries.endDate.isBefore(todayNormalized)) {
          shouldFinalize = true;
        } 
        // Condition 2: Period is full (Automatic generation after all dates entered)
        else {
          final missing = _getMissingDatesInRange(
            boundaries.startDate, 
            boundaries.endDate, 
            ignoreTodayLimit: true,
          );
          if (missing.isEmpty) {
            shouldFinalize = true;
          }
        }

        if (shouldFinalize) {
          final finalizedBill = CalculationService.calculatePeriodBill(
            records: periodRecords,
            startDate: boundaries.startDate,
            endDate: boundaries.endDate,
            cowRate: latestCowRate,
            buffaloRate: latestBuffaloRate,
            status: BillStatus.finalized,
            id: boundaries.stableId,
          );
          await _repository.saveBillingPeriod(finalizedBill);
        }
      }
    } catch (e) {
      debugPrint("Sync Bills Error: $e");
    } finally {
      _isSyncing = false;
    }
  }

  BillingPeriod getComputedBill(BillingPeriod baseBill) {
    final periodRecords = _milkRecords.where((r) {
      final date = DateTime(r.date.year, r.date.month, r.date.day);
      return !date.isBefore(baseBill.startDate) && !date.isAfter(baseBill.endDate);
    }).toList();

    final periodPayments = _allPayments.where((p) => p.billId == baseBill.id).toList();
    final totalPaid = CalculationService.calculateTotalPaid(periodPayments);

    return CalculationService.calculatePeriodBill(
      records: periodRecords,
      startDate: baseBill.startDate,
      endDate: baseBill.endDate,
      cowRate: baseBill.cowRate,
      buffaloRate: baseBill.buffaloRate,
      status: baseBill.status,
      paidAmount: totalPaid,
      id: baseBill.id,
    ).copyWith(
      createdAt: baseBill.createdAt,
    );
  }

  BillingPeriod? get currentPeriodDraft {
    final boundaries = CalculationService.getDraftBoundaries();
    final isAlreadyFinalized = _billingPeriods.any((b) =>
        b.status == BillStatus.finalized &&
        AppDateUtils.isSameDay(b.startDate, boundaries.startDate));
    
    if (isAlreadyFinalized) return null;

    final periodRecords = _milkRecords.where((r) => boundaries.contains(r.date)).toList();
    final periodPayments = _allPayments.where((p) => p.billId == boundaries.stableId).toList();
    final totalPaid = CalculationService.calculateTotalPaid(periodPayments);

    return CalculationService.calculatePeriodBill(
      records: periodRecords,
      startDate: boundaries.startDate,
      endDate: boundaries.endDate,
      cowRate: latestCowRate,
      buffaloRate: latestBuffaloRate,
      status: BillStatus.draft,
      id: boundaries.stableId,
      paidAmount: totalPaid,
    );
  }

  Map<String, dynamic> getMonthlyOverview(DateTime month) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isCurrent = month.year == now.year && month.month == now.month;

    final monthRecords = _milkRecords.where((r) =>
        r.date.year == month.year && r.date.month == month.month).toList();
    
    final effectiveRecords = isCurrent 
        ? monthRecords.where((r) => !DateTime(r.date.year, r.date.month, r.date.day).isAfter(today)).toList()
        : monthRecords;

    final draft = isCurrent ? currentPeriodDraft : null;
    
    final finalizedMonthBills = _billingPeriods
        .where((b) => b.status == BillStatus.finalized && b.startDate.year == month.year && b.startDate.month == month.month)
        .map((b) => getComputedBill(b))
        .toList();
    
    final summary = CalculationService.calculateMonthlySummary(
      bills: finalizedMonthBills,
      liveDraft: draft,
      month: month,
    );

    final divisor = isCurrent ? now.day : CalculationService.getDaysInMonth(month.year, month.month);

    return {
      'totalMilk': summary.totalMilk,
      'cowMilk': summary.cowMilk,
      'buffaloMilk': summary.buffaloMilk,
      'totalAmount': summary.totalAmount,
      'cowAmount': summary.cowAmount,
      'buffaloAmount': summary.buffaloAmount,
      'avgDaily': CalculationService.calculateAverageDailyMilk(effectiveRecords, divisor),
      'activeDays': monthRecords.length,
      'draft': draft,
      'records': monthRecords,
      'totalPaid': summary.paidAmount,
      'totalPending': summary.pendingAmount,
      'totalOverpaid': summary.overpaidAmount,
    };
  }

  double get latestCowRate => _settings.defaultCowRate;
  double get latestBuffaloRate => _settings.defaultBuffaloRate;

  void setTab(MainTab tab) {
    if (_currentTab == tab) return;
    _currentTab = tab;
    notifyListeners();
  }

  void setMilkFilter(MilkFilter filter, {DateTime? start, DateTime? end}) {
    _milkFilter = filter;
    _customFilterStart = start;
    _customFilterEnd = end;
    notifyListeners();
  }

  List<MilkRecord> get filteredMilkRecords {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_milkFilter) {
      case MilkFilter.today:
        return _milkRecords.where((r) => AppDateUtils.isSameDay(r.date, today)).toList();
      case MilkFilter.thisPeriod:
        final boundaries = CalculationService.getBillingPeriodForDate(today);
        return _milkRecords.where((r) => boundaries.contains(r.date)).toList();
      case MilkFilter.thisMonth:
        return _milkRecords.where((r) => r.date.year == today.year && r.date.month == today.month).toList();
      case MilkFilter.custom:
        if (_customFilterStart == null || _customFilterEnd == null) return _milkRecords;
        final start = DateTime(_customFilterStart!.year, _customFilterStart!.month, _customFilterStart!.day);
        final end = DateTime(_customFilterEnd!.year, _customFilterEnd!.month, _customFilterEnd!.day, 23, 59, 59, 999);
        return _milkRecords.where((r) => 
          !r.date.isBefore(start) && !r.date.isAfter(end)
        ).toList();
      case MilkFilter.all:
        return _milkRecords;
    }
  }

  Future<void> addMilkRecord(MilkRecord record) async {
    await _repository.addMilkRecord(record);
  }

  Future<void> updateMilkRecord(MilkRecord record) async {
    await _repository.updateMilkRecord(record);
  }

  Future<void> deleteMilkRecord(String id) async {
    await _repository.deleteMilkRecord(id);
  }

  Future<void> addBreedingRecord(BreedingRecord record) async => await _repository.addBreedingRecord(record);
  Future<void> updateBreedingRecord(BreedingRecord record) async => await _repository.updateBreedingRecord(record);
  Future<void> deleteBreedingRecord(String id) async => await _repository.deleteBreedingRecord(id);

  Future<void> updateAnimal(String oldName, String newName, String category) async => await _repository.updateAnimal(oldName, newName, category);
  Future<void> deleteAnimal(String animalName) async => await _repository.deleteAnimal(animalName);

  Future<void> saveBillingPeriod(BillingPeriod period) async => await _repository.saveBillingPeriod(period);
  Future<void> updateBillingPeriodRates(BillingPeriod period) async => await _repository.updateBillingPeriodRates(period);
  Future<void> deleteBillingPeriod(String id) async => await _repository.deleteBillingPeriod(id);

  Stream<List<Payment>> watchPayments(String billId) => _repository.watchPayments(billId);

  /// Automatically consolidates multiple payment records for the same bill into a single deterministic document.
  Future<void> _consolidateAllPayments() async {
    if (_isConsolidating || _allPayments.isEmpty) return;
    _isConsolidating = true;
    try {
      final Set<String> billIdsWithPayments = _allPayments.map((p) => p.billId).toSet();

      for (var billId in billIdsWithPayments) {
        final paymentsForBill = _allPayments.where((p) => p.billId == billId).toList();
        final deterministicId = 'pay_$billId';
        
        // Merge if multiple records OR the only record has a random UUID
        if (paymentsForBill.length > 1 || (paymentsForBill.length == 1 && paymentsForBill.first.id != deterministicId)) {
          await _consolidatePaymentsForBill(billId);
        }
      }
    } finally {
      _isConsolidating = false;
    }
  }

  Future<void> addPayment(Payment payment) async {
    try {
      // Append the new payment details into the consolidated single record
      await _consolidatePaymentsForBill(
        payment.billId, 
        incomingExtraAmount: payment.amount, 
        incomingNotes: payment.notes, 
        incomingDate: payment.date,
      );
      await backgroundRefresh();
    } catch (e) {
      debugPrint("Add Consolidated Payment Error: $e");
      rethrow;
    }
  }

  Future<void> updatePayment(Payment payment) async {
    try {
      // Treat the edited payment as the source of truth and merge any others into it
      await _consolidatePaymentsForBill(payment.billId, incomingUpdate: payment);
      await backgroundRefresh();
    } catch (e) {
      debugPrint("Update Consolidated Payment Error: $e");
      rethrow;
    }
  }

  /// Robust helper to ensure only ONE payment record exists for a bill by merging all data into one deterministic ID.
  Future<void> _consolidatePaymentsForBill(
    String billId, {
    Payment? incomingUpdate,
    double? incomingExtraAmount,
    String? incomingNotes,
    DateTime? incomingDate,
  }) async {
    final deterministicId = 'pay_$billId';
    
    // Always fetch latest from DB to ensure accurate state before merging
    final currentInDb = await _repository.getPayments(billId);

    double totalAmount = 0;
    Set<String> notesSet = {};
    DateTime latestDate = DateTime(2000);

    // 1. Incorporate incoming UI parameters (if any)
    if (incomingExtraAmount != null) {
      totalAmount += incomingExtraAmount;
    }
    if (incomingNotes != null && incomingNotes.trim().isNotEmpty) {
      notesSet.add(incomingNotes.trim());
    }
    if (incomingDate != null && incomingDate.isAfter(latestDate)) {
      latestDate = incomingDate;
    }

    if (incomingUpdate != null) {
      totalAmount += incomingUpdate.amount;
      if (incomingUpdate.notes.trim().isNotEmpty) {
        notesSet.add(incomingUpdate.notes.trim());
      }
      if (incomingUpdate.date.isAfter(latestDate)) {
        latestDate = incomingUpdate.date;
      }
    }

    // 2. Incorporate existing database records, merging them into our totals
    for (var p in currentInDb) {
      // If we are currently "editing" a specific record (incomingUpdate), don't add its old database version to our sum
      if (incomingUpdate != null && p.id == incomingUpdate.id) continue;
      
      // Prevent double counting deterministic doc if we already started with its potential extra amount
      if (p.id == deterministicId && incomingExtraAmount != null) {
         totalAmount += p.amount;
      } else if (p.id == deterministicId && incomingUpdate == null && incomingExtraAmount == null) {
         totalAmount += p.amount;
      } else if (p.id != deterministicId) {
         totalAmount += p.amount;
      }

      if (p.notes.trim().isNotEmpty) {
        // Support splitting previously consolidated notes
        notesSet.addAll(p.notes.split(", ").map((e) => e.trim()).where((e) => e.isNotEmpty));
      }
      if (p.date.isAfter(latestDate)) latestDate = p.date;
    }

    // Safety fallback for date
    if (latestDate.year < 2010) {
       latestDate = DateTime.now();
    }

    final consolidated = Payment(
      id: deterministicId,
      billId: billId,
      userId: _uid,
      amount: totalAmount,
      date: latestDate,
      notes: notesSet.join(", "),
    );

    // Save/Overwrite the master document
    await _repository.addPayment(consolidated);

    // Clean up: Delete all other payment documents for this bill that don't match our deterministic ID
    for (var p in currentInDb) {
      if (p.id != deterministicId) {
        await _repository.deletePayment(p.id, billId);
      }
    }
  }

  Future<void> deletePayment(String paymentId, String billId) async => await _repository.deletePayment(paymentId, billId);

  Future<void> updateSettings(AppSettings newSettings) async => await _repository.updateSettings(newSettings);
  Future<void> updateDefaultRates(double cowRate, double buffaloRate) async {
    final newSettings = _settings.copyWith(defaultCowRate: cowRate, defaultBuffaloRate: buffaloRate);
    await _repository.updateSettings(newSettings);
  }

  Future<void> resetAllData() async => await _repository.deleteAllData();
  
  void setPendingMilkDate(DateTime date) {
    _pendingMilkDate = date;
    setTab(MainTab.milk);
    notifyListeners();
  }

  void clearPendingMilkDate() {
    _pendingMilkDate = null;
    notifyListeners();
  }
}
