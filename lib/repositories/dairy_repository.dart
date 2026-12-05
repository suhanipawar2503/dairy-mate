import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';

abstract class DairyRepository {
  // USER
  Future<String?> getUserName();
  Stream<String?> watchUserName();

  // MILK
  Future<List<MilkRecord>> getMilkRecords();
  Stream<List<MilkRecord>> watchMilkRecords();
  Future<MilkRecord?> getMilkRecordByDate(DateTime date);
  Future<void> addMilkRecord(MilkRecord record);
  Future<void> updateMilkRecord(MilkRecord record);
  Future<void> deleteMilkRecord(String id);
  Future<List<MilkRecord>> getMilkRecordsByDateRange(DateTime start, DateTime end);

  // BREEDING
  Future<List<BreedingRecord>> getBreedingRecords();
  Stream<List<BreedingRecord>> watchBreedingRecords();
  Future<void> addBreedingRecord(BreedingRecord record);
  Future<void> updateBreedingRecord(BreedingRecord record);
  Future<void> deleteBreedingRecord(String id);
  Future<void> updateAnimal(String oldName, String newName, String category);
  Future<void> deleteAnimal(String animalName);

  // BILLS
  Future<List<BillingPeriod>> getBillingPeriods();
  Stream<List<BillingPeriod>> watchBillingPeriods();
  Future<BillingPeriod?> getBillingPeriod(String id);
  Future<void> saveBillingPeriod(BillingPeriod period);
  Future<void> updateBillingPeriodRates(BillingPeriod period);
  Future<void> deleteBillingPeriod(String id);

  // SETTINGS
  Future<AppSettings> getSettings();
  Stream<AppSettings> watchSettings();
  Future<void> updateSettings(AppSettings settings);

  // DATA MANAGEMENT
  Future<void> deleteAllData();
}
