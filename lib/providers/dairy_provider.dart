import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/services/calculation_service.dart';

enum MainTab { home, milk, bills, breeding }

enum MilkFilter { today, thisPeriod, thisMonth, custom, all }

class DairyProvider extends ChangeNotifier {
  final DairyRepository _repository;

  DairyProvider(this._repository) {
    _init();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  MainTab _currentTab = MainTab.home;
  MainTab get currentTab => _currentTab;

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

  List<BillingPeriod> _weeklyBills = [];
  List<BillingPeriod> get weeklyBills => _weeklyBills;

  AppSettings _settings = AppSettings();
  AppSettings get settings => _settings;

  Future<void> _init() async {
    await loadSettings();
    await _seedSampleDataIfNeeded();
    await refreshAll();
    // On app startup, generate any missing Final bills or finalize Drafts
    await _checkAndGenerateMissedBills();
  }

  void setTab(MainTab tab) {
    _currentTab = tab;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    _setLoading(true);
    try {
      await Future.wait([
        loadMilkRecords(),
        loadBreedingRecords(),
        loadWeeklyBills(),
      ]);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // --- MILK ---
  Future<void> loadMilkRecords() async {
    _milkRecords = await _repository.getMilkRecords();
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
        return _milkRecords.where((r) => 
          r.date.year == today.year && 
          r.date.month == today.month && 
          r.date.day == today.day
        ).toList();
      case MilkFilter.thisPeriod:
        final period = AppDateUtils.getBillingPeriodForDate(now);
        final start = period['startDate'] as DateTime;
        final end = period['endDate'] as DateTime;
        return _milkRecords.where((r) => 
          r.date.isAfter(start.subtract(const Duration(seconds: 1))) && 
          r.date.isBefore(end.add(const Duration(days: 1)))
        ).toList();
      case MilkFilter.thisMonth:
        return _milkRecords.where((r) => 
          r.date.year == today.year && 
          r.date.month == today.month
        ).toList();
      case MilkFilter.custom:
        if (_customFilterStart == null || _customFilterEnd == null) return _milkRecords;
        return _milkRecords.where((r) => 
          r.date.isAfter(_customFilterStart!.subtract(const Duration(seconds: 1))) && 
          r.date.isBefore(_customFilterEnd!.add(const Duration(days: 1)))
        ).toList();
      case MilkFilter.all:
        return _milkRecords;
    }
  }

  Future<void> addMilkRecord(MilkRecord record) async {
    await _repository.addMilkRecord(record);
    await loadMilkRecords();
    await _checkAndGenerateMissedBills();
  }

  Future<void> updateMilkRecord(MilkRecord record) async {
    await _repository.updateMilkRecord(record);
    await loadMilkRecords();
    await _checkAndGenerateMissedBills();
  }

  Future<void> deleteMilkRecord(String id) async {
    await _repository.deleteMilkRecord(id);
    await loadMilkRecords();
  }

  Future<MilkRecord?> getMilkRecordByDate(DateTime date) async {
    return await _repository.getMilkRecordByDate(date);
  }

  // --- BREEDING ---
  Future<void> loadBreedingRecords() async {
    _breedingRecords = await _repository.getBreedingRecords();
    notifyListeners();
  }

  Future<void> addBreedingRecord(BreedingRecord record) async {
    await _repository.addBreedingRecord(record);
    await loadBreedingRecords();
  }

  Future<void> updateBreedingRecord(BreedingRecord record) async {
    await _repository.updateBreedingRecord(record);
    await loadBreedingRecords();
  }

  Future<void> deleteBreedingRecord(String id) async {
    await _repository.deleteBreedingRecord(id);
    await loadBreedingRecords();
  }

  // --- BILLS ---
  Future<void> loadWeeklyBills() async {
    _weeklyBills = await _repository.getBillingPeriods();
    notifyListeners();
  }

  Future<void> saveWeeklyBill(BillingPeriod period) async {
    await _repository.saveBillingPeriod(period);
    await loadWeeklyBills();
  }

  Future<void> deleteWeeklyBill(String id) async {
    await _repository.deleteBillingPeriod(id);
    await loadWeeklyBills();
  }

  // --- SETTINGS ---
  Future<void> loadSettings() async {
    _settings = await _repository.getSettings();
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    await _repository.updateSettings(newSettings);
    _settings = newSettings;
    notifyListeners();
  }

  // --- DATA MANAGEMENT ---
  Future<void> resetAllData() async {
    _setLoading(true);
    try {
      await _repository.deleteAllData();
      await refreshAll();
    } finally {
      _setLoading(false);
    }
  }

  // --- AUTO-GENERATION ---
  Future<void> _checkAndGenerateMissedBills() async {
    if (_milkRecords.isEmpty) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Sort records to find the earliest starting point
    final sortedRecords = List<MilkRecord>.from(_milkRecords)
      ..sort((a, b) => a.date.compareTo(b.date));
    
    DateTime checkDate = sortedRecords.first.date;
    bool anyChanged = false;

    while (true) {
      final period = CalculationService.getBillingPeriodForDate(checkDate);
      final DateTime standardStart = period['startDate'];
      final DateTime standardEnd = period['endDate'];

      // Only process periods that have fully completed
      if (!standardEnd.isBefore(today)) break;

      // Duplicate Check: Look for an existing FINAL bill that belongs to this period
      final finalizedExists = _weeklyBills.any((b) =>
          b.status == BillStatus.finalized &&
          !b.startDate.isBefore(standardStart) &&
          !b.startDate.isAfter(standardEnd));

      if (!finalizedExists) {
        // Search for any existing DRAFT bill that belongs to this period
        final existingDraft = _weeklyBills.where((b) =>
          b.status == BillStatus.draft &&
          !b.startDate.isBefore(standardStart) &&
          !b.startDate.isAfter(standardEnd)
        ).firstOrNull;

        // Collect all milk records for this standard 10-day period
        final periodRecords = _milkRecords.where((r) {
          final d = DateTime(r.date.year, r.date.month, r.date.day);
          return (d.isAfter(standardStart.subtract(const Duration(seconds: 1))) &&
              d.isBefore(standardEnd.add(const Duration(days: 1))));
        }).toList();

        // Skip periods with no milk records
        if (periodRecords.isNotEmpty) {
          if (existingDraft != null) {
            // Update DRAFT into FINAL bill and extend range
            final updatedBill = CalculationService.calculatePeriodBill(
              records: periodRecords,
              startDate: standardStart,
              endDate: standardEnd,
              cowRate: existingDraft.cowRate,
              buffaloRate: existingDraft.buffaloRate,
              status: BillStatus.finalized,
            ).copyWith(id: existingDraft.id);
            
            await _repository.saveBillingPeriod(updatedBill);
            anyChanged = true;
          } else {
            // Generate missing Final bills for completed periods
            final newBill = CalculationService.calculatePeriodBill(
              records: periodRecords,
              startDate: standardStart,
              endDate: standardEnd,
              cowRate: 42.0,
              buffaloRate: 60.0,
              status: BillStatus.finalized,
            );
            await _repository.saveBillingPeriod(newBill);
            anyChanged = true;
          }
        }
      }

      // Move to the next potential billing period in the timeline
      checkDate = standardEnd.add(const Duration(days: 1));
    }

    if (anyChanged) {
      await loadWeeklyBills();
    }
  }

  // --- SEEDING ---
  Future<void> _seedSampleDataIfNeeded() async {
    final milk = await _repository.getMilkRecords();
    if (milk.isNotEmpty) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final uuid = const Uuid();

    // 7 Milk Records
    for (int i = 0; i < 7; i++) {
      final date = today.subtract(Duration(days: i));
      await _repository.addMilkRecord(MilkRecord(
        id: uuid.v4(),
        date: date,
        cowDay: 10.0 + i,
        cowNight: 8.0 + i,
        buffaloDay: 12.0 + i,
        buffaloNight: 11.0 + i,
      ));
    }

    // 3 Breeding Records
    await _repository.addBreedingRecord(BreedingRecord(
      id: uuid.v4(),
      animalName: 'Lakshmi',
      category: AnimalCategory.cow,
      breedingDate: today.subtract(const Duration(days: 30)),
      expectedCalvingDate: today.add(const Duration(days: 253)),
      status: BreedingStatus.active,
    ));

    await _repository.addBreedingRecord(BreedingRecord(
      id: uuid.v4(),
      animalName: 'Gauri',
      category: AnimalCategory.buffalo,
      breedingDate: today.subtract(const Duration(days: 320)),
      expectedCalvingDate: today.subtract(const Duration(days: 10)),
      actualCalvingDate: today.subtract(const Duration(days: 5)),
      status: BreedingStatus.calved,
    ));

    await _repository.addBreedingRecord(BreedingRecord(
      id: uuid.v4(),
      animalName: 'Shanti',
      category: AnimalCategory.cow,
      breedingDate: today.subtract(const Duration(days: 100)),
      expectedCalvingDate: today.add(const Duration(days: 183)),
      status: BreedingStatus.active,
    ));
  }
}
