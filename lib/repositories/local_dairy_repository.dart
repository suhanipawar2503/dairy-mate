import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/services/database_service.dart';
import 'package:dairymate/repositories/dairy_repository.dart';

class LocalDairyRepository implements DairyRepository {
  final DatabaseService _dbService = DatabaseService();

  @override
  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_name');
  }

  @override
  Future<List<MilkRecord>> getMilkRecords() async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> maps = await db.query('milk_records', orderBy: 'date DESC');
    return List.generate(maps.length, (i) => MilkRecord.fromMap(maps[i]));
  }

  @override
  Future<MilkRecord?> getMilkRecordByDate(DateTime date) async {
    final db = await _dbService.database;
    final dateStr = date.toIso8601String().split('T')[0];
    final List<Map<String, dynamic>> maps = await db.query(
      'milk_records',
      where: 'date = ?',
      whereArgs: [dateStr],
    );
    if (maps.isEmpty) return null;
    return MilkRecord.fromMap(maps.first);
  }

  @override
  Future<void> addMilkRecord(MilkRecord record) async {
    final db = await _dbService.database;
    await db.insert(
      'milk_records',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateMilkRecord(MilkRecord record) async {
    final db = await _dbService.database;
    await db.update(
      'milk_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  @override
  Future<void> deleteMilkRecord(String id) async {
    final db = await _dbService.database;
    await db.delete(
      'milk_records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<MilkRecord>> getMilkRecordsByDateRange(DateTime start, DateTime end) async {
    final db = await _dbService.database;
    final startStr = start.toIso8601String().split('T')[0];
    final endStr = end.toIso8601String().split('T')[0];
    final List<Map<String, dynamic>> maps = await db.query(
      'milk_records',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [startStr, endStr],
      orderBy: 'date ASC',
    );
    return List.generate(maps.length, (i) => MilkRecord.fromMap(maps[i]));
  }

  @override
  Future<List<BreedingRecord>> getBreedingRecords() async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> maps = await db.query('breeding_records', orderBy: 'updated_at DESC');
    return List.generate(maps.length, (i) => BreedingRecord.fromMap(maps[i]));
  }

  @override
  Future<void> addBreedingRecord(BreedingRecord record) async {
    final db = await _dbService.database;
    await db.insert('breeding_records', record.toMap());
  }

  @override
  Future<void> updateBreedingRecord(BreedingRecord record) async {
    final db = await _dbService.database;
    await db.update(
      'breeding_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  @override
  Future<void> deleteBreedingRecord(String id) async {
    final db = await _dbService.database;
    await db.delete(
      'breeding_records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<BillingPeriod>> getBillingPeriods() async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> maps = await db.query('billing_periods', orderBy: 'start_date DESC');
    return List.generate(maps.length, (i) => BillingPeriod.fromMap(maps[i]));
  }

  @override
  Future<BillingPeriod?> getBillingPeriod(String id) async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'billing_periods',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return BillingPeriod.fromMap(maps.first);
  }

  @override
  Future<void> saveBillingPeriod(BillingPeriod period) async {
    final db = await _dbService.database;
    await db.insert(
      'billing_periods',
      period.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteBillingPeriod(String id) async {
    final db = await _dbService.database;
    await db.delete(
      'billing_periods',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<AppSettings> getSettings() async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> maps = await db.query('app_settings', where: 'id = 1');
    if (maps.isEmpty) return AppSettings();
    return AppSettings.fromMap(maps.first);
  }

  @override
  Future<void> updateSettings(AppSettings settings) async {
    final db = await _dbService.database;
    await db.update(
      'app_settings',
      settings.toMap(),
      where: 'id = 1',
    );
  }

  @override
  Future<void> deleteAllData() async {
    final db = await _dbService.database;
    await db.transaction((txn) async {
      await txn.delete('milk_records');
      await txn.delete('breeding_records');
      await txn.delete('billing_periods');
    });
  }

  @override
  Future<void> clearLocalCache() async {
    // For local SQLite, we could just clear tables, but this method
    // is intended for Firebase persistence clearing.
    // In local context, we'll just return as it's already "local only".
  }
}
