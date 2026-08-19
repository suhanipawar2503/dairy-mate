import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';

abstract class DairyRepository {
  // USER
  Future<String?> getUserName();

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
  Future<List<BillingPeriod>> getBillingPeriods();
  Future<BillingPeriod?> getBillingPeriod(String id);
  Future<void> saveBillingPeriod(BillingPeriod period);
  Future<void> deleteBillingPeriod(String id);

  // SETTINGS
  Future<AppSettings> getSettings();
  Future<void> updateSettings(AppSettings settings);

  // DATA MANAGEMENT
  Future<void> deleteAllData();
  Future<void> clearLocalCache();
}
