import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dairymate/services/database_service.dart';

class AuthService {

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  final DatabaseService _databaseService = DatabaseService();

  static const String _keyIsRegistered = 'is_registered';
  static const String _keyName = 'user_name';
  static const String _keyLastUid = 'last_uid';

  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String village,
    required String password,
  }) async {
    try {
      // 1. Create user in Firebase Auth
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;

      if (user != null) {
        // Handle User Switch / Clear Local Data if necessary
        await _handleUserSwitch(user.uid);

        // 2. Store user profile in Firestore
        await _db.collection('users').doc(user.uid).set({
          'name': name,
          'email': email,
          'phone': phone,
          'village': village,
          'createdAt': FieldValue.serverTimestamp(),
          'themeMode': 'system',
          'isMigrated': true, 
        });

        // 3. Set local flags and name
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_keyIsRegistered, true);
        await prefs.setString(_keyName, name);

        return user.uid;
      }
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message = 'The email address is already in use.';
          break;
        case 'weak-password':
          message = 'The password is too weak.';
          break;
        case 'invalid-email':
          message = 'The email address is invalid.';
          break;
        case 'operation-not-allowed':
          message = 'Email/password accounts are not enabled.';
          break;
        default:
          message = 'An unknown error occurred during registration.';
      }
      throw message;
    } catch (e) {
      throw 'An error occurred. Please try again.';
    }
    return null;
  }

  Future<bool> login(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final user = result.user;

      if (user != null) {
        // Handle User Switch / Clear Local Data if necessary
        await _handleUserSwitch(user.uid);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_keyIsRegistered, true);
        
        final doc = await _db.collection('users').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data()!;
          final name = data['name'] as String?;
          if (name != null) {
            await prefs.setString(_keyName, name);
          }
        }
      }
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Compares the current UID with the last logged-in UID.
  /// If different, clears local SQLite tables to ensure data isolation.
  Future<void> _handleUserSwitch(String currentUid) async {
    final prefs = await SharedPreferences.getInstance();
    final String? lastUid = prefs.getString(_keyLastUid);

    if (lastUid != null && lastUid != currentUid) {
      // Different user logged in - Clear local SQLite data
      await _databaseService.clearAllTables();
    }

    // Update last_uid in preferences
    await prefs.setString(_keyLastUid, currentUid);
  }

  Future<void> logout() async {
    // 1. Clear local SQLite cache tables
    await _databaseService.clearAllTables();
    
    // 2. Sign out from Firebase Auth
    await _auth.signOut();
  }

  Future<bool> isRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsRegistered) ?? false;
  }

  Future<bool> isLoggedIn() async {
    try {
      return _auth.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasBeenMigrated() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        DocumentSnapshot doc = await _db.collection('users').doc(user.uid).get();
        if (doc.exists) {
          return (doc.data() as Map<String, dynamic>)['isMigrated'] ?? false;
        }
      }
    } catch (_) {}
    return true; 
  }

  Future<void> markMigrationComplete() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        await _db.collection('users').doc(user.uid).update({'isMigrated': true});
      }
    } catch (_) {}
  }

  String? get currentUid {
    try {
      return _auth.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> getUserData() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        DocumentSnapshot doc = await _db.collection('users').doc(user.uid).get();
        return doc.data() as Map<String, dynamic>?;
      }
    } catch (_) {}
    return null;
  }
}
