import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dairymate/main.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/models/payment.dart';
import 'package:dairymate/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Minimal Mock Repository for Testing
class MockDairyRepository implements DairyRepository {
  @override Future<String?> getUserName() async => 'Test User';
  @override Stream<String?> watchUserName() => Stream.value('Test User');
  
  @override Future<List<MilkRecord>> getMilkRecords() async => [];
  @override Stream<List<MilkRecord>> watchMilkRecords() => Stream.value([]);
  @override Future<MilkRecord?> getMilkRecordByDate(DateTime date) async => null;
  @override Future<void> addMilkRecord(MilkRecord record) async {}
  @override Future<void> updateMilkRecord(MilkRecord record) async {}
  @override Future<void> deleteMilkRecord(String id) async {}
  @override Future<List<MilkRecord>> getMilkRecordsByDateRange(DateTime start, DateTime end) async => [];
  
  @override Future<List<BreedingRecord>> getBreedingRecords() async => [];
  @override Stream<List<BreedingRecord>> watchBreedingRecords() => Stream.value([]);
  @override Future<void> addBreedingRecord(BreedingRecord record) async {}
  @override Future<void> updateBreedingRecord(BreedingRecord record) async {}
  @override Future<void> deleteBreedingRecord(String id) async {}
  @override Future<void> updateAnimal(String oldName, String newName, String category) async {}
  @override Future<void> deleteAnimal(String animalName) async {}
  
  @override Future<List<BillingPeriod>> getBillingPeriods() async => [];
  @override Stream<List<BillingPeriod>> watchBillingPeriods() => Stream.value([]);
  @override Future<BillingPeriod?> getBillingPeriod(String id) async => null;
  @override Future<void> saveBillingPeriod(BillingPeriod period) async {}
  @override Future<void> updateBillingPeriodRates(BillingPeriod period) async {}
  @override Future<void> deleteBillingPeriod(String id) async {}

  @override Future<List<Payment>> getPayments(String billId) async => [];
  @override Stream<List<Payment>> watchPayments(String billId) => Stream.value([]);
  @override Future<List<Payment>> getAllPayments() async => [];
  @override Stream<List<Payment>> watchAllPayments() => Stream.value([]);
  @override Future<void> addPayment(Payment payment) async {}
  @override Future<void> updatePayment(Payment payment) async {}
  @override Future<void> deletePayment(String paymentId, String billId) async {}
  
  @override Future<AppSettings> getSettings() async => AppSettings();
  @override Stream<AppSettings> watchSettings() => Stream.value(AppSettings());
  @override Future<void> updateSettings(AppSettings settings) async {}
  
  @override Future<void> deleteAllData() async {}
}

// Minimal Mock Auth Service for Testing
class MockAuthService implements AuthService {
  @override
  FirebaseAuth get auth => throw UnimplementedError();

  @override
  FirebaseFirestore get db => throw UnimplementedError();

  @override Stream<User?> get authStateChanges => Stream.value(null);
  @override String? get currentUid => 'test-uid';
  @override bool get isEmailVerified => true;
  @override Future<bool> isLoggedIn() async => false; 
  @override Future<void> login(String email, String password) async {}
  @override Future<void> logout() async {}
  @override Future<String?> register({required String name, required String email, required String phone, required String village, required String password}) async => 'uid';
  @override Future<void> resetPassword(String email) async {}
  @override Future<void> updateEmail(String newEmail) async {}
  @override Future<void> updatePassword(String newPassword) async {}
  @override Future<void> updateUserProfile({String? name, String? phone, String? village}) async {}
  @override Future<void> deleteAccount() async {}
  @override Future<void> reauthenticate(String password) async {}
  @override Future<void> sendEmailVerification() async {}
  @override Future<bool> hasBeenMigrated() async => true;
  @override Future<void> markMigrationComplete() async {}
  @override Future<Map<String, dynamic>?> getUserData() async => {'name': 'Test User', 'email': 'test@example.com'};
}

void main() {
  testWidgets('DairyMate app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(DairyMateApp(
      repository: MockDairyRepository(),
      authService: MockAuthService(),
    ));

    expect(find.text('DairyMate'), findsWidgets);

    await tester.pumpAndSettle(const Duration(seconds: 3));
    
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
