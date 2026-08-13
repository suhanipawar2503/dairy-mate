import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/weekly_bill.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/repositories/dairy_repository.dart';

enum MainTab { home, milk, bills, breeding }

enum MilkFilter { today, thisWeek, thisMonth, custom, all }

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

  List<WeeklyBill> _weeklyBills = [];
  List<WeeklyBill> get weeklyBills => _weeklyBills;

  AppSettings _settings = AppSettings();
  AppSettings get settings => _settings;

  Future<void> _init() async {
    await loadSettings();
    await _seedSampleDataIfNeeded();
    await refreshAll();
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
      case MilkFilter.thisWeek:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        final sunday = monday.add(const Duration(days: 6));
        return _milkRecords.where((r) => 
          r.date.isAfter(monday.subtract(const Duration(seconds: 1))) && 
          r.date.isBefore(sunday.add(const Duration(days: 1)))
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
  }

  Future<void> updateMilkRecord(MilkRecord record) async {
    await _repository.updateMilkRecord(record);
    await loadMilkRecords();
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
    _weeklyBills = await _repository.getWeeklyBills();
    notifyListeners();
  }

  Future<void> saveWeeklyBill(WeeklyBill bill) async {
    await _repository.saveWeeklyBill(bill);
    await loadWeeklyBills();
  }

  Future<void> deleteWeeklyBill(String id) async {
    await _repository.deleteWeeklyBill(id);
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
