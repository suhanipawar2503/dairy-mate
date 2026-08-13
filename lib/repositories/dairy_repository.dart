import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/weekly_bill.dart';
import 'package:dairymate/models/app_settings.dart';

abstract class DairyRepository {
  // MILK
  Future<List<MilkRecord>> getMilkRecords();
  Future<MilkRecord?> getMilkRecordByDate(DateTime date);
  Future<void> addMilkRecord(MilkRecord record);
  Future<void> updateMilkRecord(MilkRecord record);
  Future<void> deleteMilkRecord(String id);
  Future<List<MilkRecord>> getMilkRecordsByDateRange(DateTime start, DateTime end);

  // BREEDING
  Future<List<BreedingRecord>> getBreedingRecords();
  Future<void> addBreedingRecord(BreedingRecord record);
  Future<void> updateBreedingRecord(BreedingRecord record);
  Future<void> deleteBreedingRecord(String id);

  // BILLS
  Future<List<WeeklyBill>> getWeeklyBills();
  Future<WeeklyBill?> getWeeklyBill(String id);
  Future<void> saveWeeklyBill(WeeklyBill bill);
  Future<void> deleteWeeklyBill(String id);

  // SETTINGS
  Future<AppSettings> getSettings();
  Future<void> updateSettings(AppSettings settings);
}
