import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/models/payment.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/utils/date_utils.dart';

class FirebaseDairyRepository implements DairyRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser?.uid ?? '';

  DocumentReference get _userDoc => _db.collection('users').doc(_uid);

  CollectionReference get _milkRef => _userDoc.collection('milk_records');
  CollectionReference get _breedingRef => _userDoc.collection('breeding_records');
  CollectionReference get _billingRef => _userDoc.collection('billing_periods');
  DocumentReference get _settingsRef => _userDoc;

  @override
  Future<String?> getUserName() async {
    if (_uid.isEmpty) return null;
    final doc = await _settingsRef.get();
    if (!doc.exists) return null;
    final data = doc.data() as Map<String, dynamic>?;
    return data?['name'] as String?;
  }

  @override
  Stream<String?> watchUserName() {
    if (_uid.isEmpty) return Stream.value(null);
    return _settingsRef.snapshots().map((doc) {
      if (!doc.exists) return null;
      final data = doc.data() as Map<String, dynamic>?;
      return data?['name'] as String?;
    });
  }

  // --- MILK ---
  @override
  Future<List<MilkRecord>> getMilkRecords() async {
    if (_uid.isEmpty) return [];
    final snapshot = await _milkRef.orderBy('date', descending: true).get();
    return snapshot.docs
        .map((doc) => MilkRecord.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
  }

  @override
  Stream<List<MilkRecord>> watchMilkRecords() {
    if (_uid.isEmpty) return Stream.value([]);
    return _milkRef.orderBy('date', descending: true).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => MilkRecord.fromMap(doc.data() as Map<String, dynamic>)).toList());
  }

  @override
  Future<MilkRecord?> getMilkRecordByDate(DateTime date) async {
    if (_uid.isEmpty) return null;
    final dateStr = AppDateUtils.formatDateToIso(date);
    final snapshot = await _milkRef.where('date', isEqualTo: dateStr).limit(1).get();
    if (snapshot.docs.isEmpty) return null;
    return MilkRecord.fromMap(snapshot.docs.first.data() as Map<String, dynamic>);
  }

  @override
  Future<void> addMilkRecord(MilkRecord record) async {
    if (_uid.isEmpty) return;
    await _milkRef.doc(record.id).set(record.toMap());
  }

  @override
  Future<void> updateMilkRecord(MilkRecord record) async {
    if (_uid.isEmpty) return;
    await _milkRef.doc(record.id).set(record.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteMilkRecord(String id) async {
    if (_uid.isEmpty) return;
    await _milkRef.doc(id).delete();
  }

  @override
  Future<List<MilkRecord>> getMilkRecordsByDateRange(DateTime start, DateTime end) async {
    if (_uid.isEmpty) return [];
    final startStr = AppDateUtils.formatDateToIso(start);
    final endStr = AppDateUtils.formatDateToIso(end);
    
    final snapshot = await _milkRef
        .where('date', isGreaterThanOrEqualTo: startStr)
        .where('date', isLessThanOrEqualTo: endStr)
        .orderBy('date')
        .get();
        
    return snapshot.docs
        .map((doc) => MilkRecord.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> deleteAllData() async {
    if (_uid.isEmpty) return;
    
    final batch = _db.batch();

    Future<void> deleteCollectionRecursive(CollectionReference ref) async {
      final snapshot = await ref.get();
      for (final doc in snapshot.docs) {
        if (ref.path.contains('billing_periods')) {
          final payments = await doc.reference.collection('payments').get();
          for (var p in payments.docs) {
            batch.delete(p.reference);
          }
        }
        batch.delete(doc.reference);
      }
    }

    await deleteCollectionRecursive(_milkRef);
    await deleteCollectionRecursive(_breedingRef);
    await deleteCollectionRecursive(_billingRef);

    await batch.commit();
  }

  // --- BREEDING ---
  @override
  Future<List<BreedingRecord>> getBreedingRecords() async {
    if (_uid.isEmpty) return [];
    final snapshot = await _breedingRef.orderBy('updated_at', descending: true).get();
    return snapshot.docs
        .map((doc) => BreedingRecord.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
  }

  @override
  Stream<List<BreedingRecord>> watchBreedingRecords() {
    if (_uid.isEmpty) return Stream.value([]);
    return _breedingRef.orderBy('updated_at', descending: true).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => BreedingRecord.fromMap(doc.data() as Map<String, dynamic>)).toList());
  }

  @override
  Future<void> addBreedingRecord(BreedingRecord record) async {
    if (_uid.isEmpty) return;
    await _breedingRef.doc(record.id).set(record.toMap());
  }

  @override
  Future<void> updateBreedingRecord(BreedingRecord record) async {
    if (_uid.isEmpty) return;
    await _breedingRef.doc(record.id).update(record.toMap());
  }

  @override
  Future<void> deleteBreedingRecord(String id) async {
    if (_uid.isEmpty) return;
    await _breedingRef.doc(id).delete();
  }

  @override
  Future<void> updateAnimal(String oldName, String newName, String category) async {
    if (_uid.isEmpty) return;
    final snapshot = await _breedingRef.where('animal_name', isEqualTo: oldName).get();
    final batch = _db.batch();
    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {
        'animal_name': newName,
        'category': category,
        'updated_at': DateTime.now().toIso8601String(),
      });
    }
    await batch.commit();
  }

  @override
  Future<void> deleteAnimal(String animalName) async {
    if (_uid.isEmpty) return;
    final snapshot = await _breedingRef.where('animal_name', isEqualTo: animalName).get();
    final batch = _db.batch();
    for (var doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // --- BILLS ---
  @override
  Future<List<BillingPeriod>> getBillingPeriods() async {
    if (_uid.isEmpty) return [];
    final snapshot = await _billingRef.orderBy('start_date', descending: true).get();
    return snapshot.docs
        .map((doc) => BillingPeriod.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
  }

  @override
  Stream<List<BillingPeriod>> watchBillingPeriods() {
    if (_uid.isEmpty) return Stream.value([]);
    return _billingRef.orderBy('start_date', descending: true).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => BillingPeriod.fromMap(doc.data() as Map<String, dynamic>)).toList());
  }

  @override
  Future<BillingPeriod?> getBillingPeriod(String id) async {
    if (_uid.isEmpty) return null;
    final doc = await _billingRef.doc(id).get();
    if (!doc.exists) return null;
    return BillingPeriod.fromMap(doc.data() as Map<String, dynamic>);
  }

  @override
  Future<void> saveBillingPeriod(BillingPeriod period) async {
    if (_uid.isEmpty) return;
    await _billingRef.doc(period.id).set(period.toMap());
  }

  @override
  Future<void> updateBillingPeriodRates(BillingPeriod period) async {
    if (_uid.isEmpty) return;
    await _billingRef.doc(period.id).set(period.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteBillingPeriod(String id) async {
    if (_uid.isEmpty) return;
    
    final payments = await _billingRef.doc(id).collection('payments').get();
    final batch = _db.batch();
    for (var doc in payments.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_billingRef.doc(id));
    await batch.commit();
  }

  // --- PAYMENTS ---
  @override
  Future<List<Payment>> getPayments(String billId) async {
    if (_uid.isEmpty) return [];
    final snapshot = await _billingRef.doc(billId).collection('payments').orderBy('date', descending: true).get();
    return snapshot.docs
        .map((doc) => Payment.fromMap(doc.data()))
        .toList();
  }

  @override
  Stream<List<Payment>> watchPayments(String billId) {
    if (_uid.isEmpty) return Stream.value([]);
    return _billingRef.doc(billId).collection('payments').orderBy('date', descending: true).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Payment.fromMap(doc.data())).toList());
  }

  @override
  Future<List<Payment>> getAllPayments() async {
    if (_uid.isEmpty) return [];
    // Filtered by user_id to prevent cross-user data leakage
    final snapshot = await _db.collectionGroup('payments')
        .where('user_id', isEqualTo: _uid)
        .get();
    return snapshot.docs.map((doc) => Payment.fromMap(doc.data())).toList();
  }

  @override
  Stream<List<Payment>> watchAllPayments() {
    if (_uid.isEmpty) return Stream.value([]);
    // Filtered by user_id to prevent cross-user data leakage
    return _db.collectionGroup('payments')
        .where('user_id', isEqualTo: _uid)
        .snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Payment.fromMap(doc.data())).toList());
  }

  @override
  Future<void> addPayment(Payment payment) async {
    if (_uid.isEmpty) return;
    // Ensure the payment document includes the current user's ID
    final paymentWithUser = payment.userId.isEmpty ? payment.copyWith(userId: _uid) : payment;
    await _billingRef.doc(paymentWithUser.billId).collection('payments').doc(paymentWithUser.id).set(paymentWithUser.toMap());
  }

  @override
  Future<void> updatePayment(Payment payment) async {
    if (_uid.isEmpty) return;
    await _billingRef.doc(payment.billId).collection('payments').doc(payment.id).update(payment.toMap());
  }

  @override
  Future<void> deletePayment(String paymentId, String billId) async {
    if (_uid.isEmpty) return;
    await _billingRef.doc(billId).collection('payments').doc(paymentId).delete();
  }

  // --- SETTINGS ---
  @override
  Future<AppSettings> getSettings() async {
    if (_uid.isEmpty) return AppSettings();
    final doc = await _settingsRef.get();
    if (!doc.exists || doc.data() == null) return AppSettings();
    
    final data = doc.data() as Map<String, dynamic>;
    return AppSettings.fromMap(data);
  }

  @override
  Stream<AppSettings> watchSettings() {
    if (_uid.isEmpty) return Stream.value(AppSettings());
    return _settingsRef.snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return AppSettings();
      return AppSettings.fromMap(doc.data() as Map<String, dynamic>);
    });
  }

  @override
  Future<void> updateSettings(AppSettings settings) async {
    if (_uid.isEmpty) return;
    await _settingsRef.set(settings.toMap(), SetOptions(merge: true));
  }
}
