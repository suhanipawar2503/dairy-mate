import 'package:flutter_test/flutter_test.dart';
import 'package:dairymate/main.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';

// Minimal Mock Repository for Testing
class MockDairyRepository implements DairyRepository {
  @override Future<List<MilkRecord>> getMilkRecords() async => [];
  @override Future<MilkRecord?> getMilkRecordByDate(DateTime date) async => null;
  @override Future<void> addMilkRecord(MilkRecord record) async {}
  @override Future<void> updateMilkRecord(MilkRecord record) async {}
  @override Future<void> deleteMilkRecord(String id) async {}
  @override Future<List<MilkRecord>> getMilkRecordsByDateRange(DateTime start, DateTime end) async => [];
  @override Future<List<BreedingRecord>> getBreedingRecords() async => [];
  @override Future<void> addBreedingRecord(BreedingRecord record) async {}
  @override Future<void> updateBreedingRecord(BreedingRecord record) async {}
  @override Future<void> deleteBreedingRecord(String id) async {}
  @override Future<List<BillingPeriod>> getBillingPeriods() async => [];
  @override Future<BillingPeriod?> getBillingPeriod(String id) async => null;
  @override Future<void> saveBillingPeriod(BillingPeriod period) async {}
  @override Future<void> deleteBillingPeriod(String id) async {}
  @override Future<AppSettings> getSettings() async => AppSettings();
  @override Future<void> updateSettings(AppSettings settings) async {}
  @override Future<void> deleteAllData() async {}
}

void main() {
  testWidgets('DairyMate app smoke test', (WidgetTester tester) async {
    // Inject mock repository to avoid SQLite errors in test environment
    await tester.pumpWidget(DairyMateApp(repository: MockDairyRepository()));

    // Wait for async initialization and UI build
    await tester.pumpAndSettle();

    // Verify app name is displayed (it appears in AppBar and Dashboard header)
    expect(find.text('DairyMate'), findsAtLeast(1));
    
    // Verify greeting or date is present on Home screen
    expect(find.textContaining('Good'), findsWidgets);

    // Verify navigation labels exist in the BottomNavigationBar
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Milk'), findsWidgets);
    expect(find.text('Bills'), findsWidgets);
    expect(find.text('Breeding'), findsWidgets);
  });
}
