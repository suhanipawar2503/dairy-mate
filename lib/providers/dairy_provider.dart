import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';

enum MainTab { home, milk, bills, breeding }
enum MilkFilter { today, thisPeriod, thisMonth, custom, all }

class DairyProvider extends ChangeNotifier {
  final DairyRepository _repository;

  StreamSubscription? _milkSub;
  StreamSubscription? _billingPeriodsSub;
  StreamSubscription? _breedingSub;
  StreamSubscription? _settingsSub;
  StreamSubscription? _userSub;

  DairyProvider(this._repository) {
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

  MilkFilter _milkFilter = MilkFilter.all;
  MilkFilter get milkFilter => _milkFilter;

  DateTime? _customFilterStart;
  DateTime? get customFilterStart => _customFilterStart;
  DateTime? _customFilterEnd;
  DateTime? get customFilterEnd => _customFilterEnd;

  List<BreedingRecord> _breedingRecords = [];
  List<BreedingRecord> get breedingRecords => _breedingRecords;

  List<BillingPeriod> _billingPeriods = [];
  List<BillingPeriod> get billingPeriods => _billingPeriods;

  AppSettings _settings = AppSettings();
  AppSettings get settings => _settings;

  bool _isSyncing = false;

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

    await _cancelSubs();

    try {
      final results = await Future.wait([
        _repository.getMilkRecords(),
        _repository.getBillingPeriods(),
        _repository.getBreedingRecords(),
        _repository.getSettings(),
        _repository.getUserName(),
      ]);

      _milkRecords = results[0] as List<MilkRecord>;
      _billingPeriods = results[1] as List<BillingPeriod>;
      _breedingRecords = results[2] as List<BreedingRecord>;
      _settings = results[3] as AppSettings;
      _userName = results[4] as String?;

      // Auto-finalize/sync any missing or out-of-sync historical billing cycles
      await _syncHistoricalBills();

      _setupListeners();
      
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
    }
  }

  Future<void> backgroundRefresh() async {
    try {
      final results = await Future.wait([
        _repository.getMilkRecords(),
        _repository.getBillingPeriods(),
        _repository.getBreedingRecords(),
        _repository.getSettings(),
        _repository.getUserName(),
      ]);

      _milkRecords = results[0] as List<MilkRecord>;
      _billingPeriods = results[1] as List<BillingPeriod>;
      _breedingRecords = results[2] as List<BreedingRecord>;
      _settings = results[3] as AppSettings;
      _userName = results[4] as String?;

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> _cancelSubs() async {
    await _milkSub?.cancel();
    await _billingPeriodsSub?.cancel();
    await _breedingSub?.cancel();
    await _settingsSub?.cancel();
    await _userSub?.cancel();
    _milkSub = null;
    _billingPeriodsSub = null;
    _breedingSub = null;
    _settingsSub = null;
    _userSub = null;
  }

  void _init() {
    _isLoading = true;
    _setupListeners();
  }

  void _setupListeners() {
    _milkSub = _repository.watchMilkRecords().listen(
      (records) {
        _milkRecords = records;
        notifyListeners();
        _syncHistoricalBills();
      },
      onError: (e) {
        _error = "Milk Records Error: $e";
        notifyListeners();
      },
    );

    _billingPeriodsSub = _repository.watchBillingPeriods().listen(
      (periods) {
        _billingPeriods = periods;
        if (_isLoading) _isLoading = false;
        notifyListeners();
        _syncHistoricalBills();
      },
      onError: (e) {
        _error = "Billing Error: $e";
        notifyListeners();
      },
    );

    _breedingSub = _repository.watchBreedingRecords().listen(
      (records) {
        _breedingRecords = records;
        notifyListeners();
      },
      onError: (e) {
        _error = "Breeding Error: $e";
        notifyListeners();
      },
    );

    _settingsSub = _repository.watchSettings().listen(
      (settings) {
        _settings = settings;
        notifyListeners();
      },
      onError: (e) {
        _error = "Settings Error: $e";
        notifyListeners();
      },
    );

    _userSub = _repository.watchUserName().listen(
      (name) {
        _userName = name;
        notifyListeners();
      },
      onError: (e) {
        _error = "User Profile Error: $e";
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _cancelSubs();
    super.dispose();
  }

  /// Automatically identifies and finalizes missing historical billing cycles,
  /// and synchronizes existing FINAL bills with potentially changed milk records.
  Future<void> _syncHistoricalBills() async {
    if (_isSyncing || (_milkRecords.isEmpty && _billingPeriods.isEmpty)) return;
    _isSyncing = true;

    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final currentPeriod = CalculationService.getBillingPeriodForDate(today);

      // 1. Identify all periods that SHOULD have a finalized bill
      final Set<String> historicalPeriodIds = {};
      for (final record in _milkRecords) {
        final period = CalculationService.getBillingPeriodForDate(record.date);
        // Only finalize periods strictly before the current ongoing one
        if (period.startDate.isBefore(currentPeriod.startDate)) {
          historicalPeriodIds.add(period.stableId);
        }
      }
      
      // Also include any bills that are already finalized in Firestore
      for (final bill in _billingPeriods) {
        if (bill.status == BillStatus.finalized) {
          historicalPeriodIds.add(bill.id);
        }
      }

      final Map<String, BillingPeriod> existingBillsMap = {
        for (var b in _billingPeriods) b.id: b
      };

      // 2. Sync loop: Create missing or Update out-of-sync bills
      for (final periodId in historicalPeriodIds) {
        final parts = periodId.split('_');
        if (parts.length < 4) continue;
        
        final year = int.tryParse(parts[1]);
        final month = int.tryParse(parts[2]);
        final periodNum = int.tryParse(parts[3]);
        
        if (year == null || month == null || periodNum == null) continue;

        final boundaries = CalculationService.getBillingPeriod(year, month, periodNum);
        final periodRecords = _milkRecords.where((r) => boundaries.contains(r.date)).toList();

        final existingBill = existingBillsMap[periodId];

        if (existingBill == null) {
          // Missing bill: Generate new FINAL bill
          if (periodRecords.isNotEmpty) {
            final finalizedBill = CalculationService.calculatePeriodBill(
              records: periodRecords,
              startDate: boundaries.startDate,
              endDate: boundaries.endDate,
              cowRate: latestCowRate,
              buffaloRate: latestBuffaloRate,
              status: BillStatus.finalized,
              id: periodId,
            );
            await _repository.saveBillingPeriod(finalizedBill);
          }
        } else if (existingBill.status == BillStatus.finalized) {
          // Existing bill: Synchronize quantities while preserving historical rates
          final syncedBill = CalculationService.recalculateBillQuantities(existingBill, periodRecords);

          // Deep comparison to avoid redundant Firestore writes
          final bool hasChanged = (syncedBill.totalMilk - existingBill.totalMilk).abs() > 0.001 ||
                                (syncedBill.totalAmount - existingBill.totalAmount).abs() > 0.001 ||
                                syncedBill.dailyRecords.length != existingBill.dailyRecords.length;

          if (hasChanged) {
            await _repository.saveBillingPeriod(syncedBill);
          }
        }
      }
    } catch (e) {
      debugPrint("DairyProvider: Billing sync failed: $e");
    } finally {
      _isSyncing = false;
    }
  }

  BillingPeriod? get currentPeriodDraft {
    final boundaries = CalculationService.getDraftBoundaries();

    final isAlreadyFinalized = _billingPeriods.any((b) =>
        b.status == BillStatus.finalized &&
        AppDateUtils.isSameDay(b.startDate, boundaries.startDate));
    
    if (isAlreadyFinalized) return null;

    final periodRecords = _milkRecords.where((r) => boundaries.contains(r.date)).toList();

    return CalculationService.calculatePeriodBill(
      records: periodRecords,
      startDate: boundaries.startDate,
      endDate: boundaries.endDate,
      cowRate: latestCowRate,
      buffaloRate: latestBuffaloRate,
      status: BillStatus.draft,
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
    
    final summary = CalculationService.calculateMonthlySummary(
      bills: _billingPeriods,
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
        return _milkRecords.where((r) => 
          !r.date.isBefore(_customFilterStart!) && !r.date.isAfter(_customFilterEnd!)
        ).toList();
      case MilkFilter.all:
        return _milkRecords;
    }
  }

  Future<MilkRecord?> getMilkRecordByDate(DateTime date) async {
    return await _repository.getMilkRecordByDate(date);
  }

  Future<void> addMilkRecord(MilkRecord record) async {
    await _repository.addMilkRecord(record);
    // Let stream listeners handle the local update and synchronization
  }

  Future<void> updateMilkRecord(MilkRecord record) async {
    await _repository.updateMilkRecord(record);
    // Let stream listeners handle the local update and synchronization
  }

  Future<void> deleteMilkRecord(String id) async {
    await _repository.deleteMilkRecord(id);
    // Let stream listeners handle the local update and synchronization
  }

  Future<void> addBreedingRecord(BreedingRecord record) async {
    await _repository.addBreedingRecord(record);
  }

  Future<void> updateBreedingRecord(BreedingRecord record) async {
    await _repository.updateBreedingRecord(record);
  }

  Future<void> deleteBreedingRecord(String id) async {
    await _repository.deleteBreedingRecord(id);
  }

  Future<void> updateAnimal(String oldName, String newName, String category) async {
    await _repository.updateAnimal(oldName, newName, category);
  }

  Future<void> deleteAnimal(String animalName) async {
    await _repository.deleteAnimal(animalName);
  }

  Future<void> saveBillingPeriod(BillingPeriod period) async {
    await _repository.saveBillingPeriod(period);
  }

  Future<void> updateBillingPeriodRates(BillingPeriod period) async {
    await _repository.updateBillingPeriodRates(period);
  }

  Future<void> deleteBillingPeriod(String id) async {
    await _repository.deleteBillingPeriod(id);
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    await _repository.updateSettings(newSettings);
  }

  Future<void> updateDefaultRates(double cowRate, double buffaloRate) async {
    final newSettings = _settings.copyWith(
      defaultCowRate: cowRate,
      defaultBuffaloRate: buffaloRate,
    );
    await _repository.updateSettings(newSettings);
  }

  Future<void> resetAllData() async {
    await _repository.deleteAllData();
  }
}
