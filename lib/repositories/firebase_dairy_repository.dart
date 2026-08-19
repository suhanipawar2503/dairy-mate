import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/app_settings.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/utils/date_utils.dart';

class FirebaseDairyRepository implements DairyRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  String get _uid => _auth.currentUser?.uid ?? '';

  CollectionReference get _milkRef => 
      _db.collection('users').doc(_uid).collection('milk_records');

  CollectionReference get _breedingRef => 
      _db.collection('users').doc(_uid).collection('breeding_records');

  CollectionReference get _billingRef => 
      _db.collection('users').doc(_uid).collection('billing_periods');

  DocumentReference get _settingsRef => 
      _db.collection('users').doc(_uid);

  @override
  Future<String?> getUserName() async {
    if (_uid.isEmpty) return null;
    final doc = await _db.collection('users').doc(_uid).get();
    if (!doc.exists) return null;
    return doc.data()?['name'] as String?;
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
    await _milkRef.doc(record.id).update(record.toMap());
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
        .get();
        
    return snapshot.docs
        .map((doc) => MilkRecord.fromMap(doc.data() as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  @override
  Future<void> deleteAllData() async {
    if (_uid.isEmpty) return;
    
    final batch = _db.batch();

    // Helper to delete all documents in a collection
    Future<void> deleteCollection(CollectionReference ref) async {
      final snapshot = await ref.get();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
    }

    await deleteCollection(_milkRef);
    await deleteCollection(_breedingRef);
    await deleteCollection(_billingRef);

    await batch.commit();
  }

  @override
  Future<void> clearLocalCache() async {
    // This clears the Firestore local persistence cache.
    // It does not delete data from the server.
    await _db.terminate();
    await _db.clearPersistence();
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
  Future<void> deleteBillingPeriod(String id) async {
    if (_uid.isEmpty) return;
    await _billingRef.doc(id).delete();
  }

  // --- SETTINGS ---
  @override
  Future<AppSettings> getSettings() async {
    if (_uid.isEmpty) return AppSettings();
    final doc = await _settingsRef.get();
    if (!doc.exists || doc.data() == null) return AppSettings();
    
    final data = doc.data() as Map<String, dynamic>;
    if (!data.containsKey('themeMode')) return AppSettings();
    
    return AppSettings.fromMap({'theme_mode': data['themeMode']});
  }

  @override
  Future<void> updateSettings(AppSettings settings) async {
    if (_uid.isEmpty) return;
    await _settingsRef.update({
      'themeMode': settings.themeMode,
    });
  }
}
