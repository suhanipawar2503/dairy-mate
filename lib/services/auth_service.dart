import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseFirestore get db => FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => auth.authStateChanges();

  String? get currentUid => auth.currentUser?.uid;

  Future<void> reauthenticate(String password) async {
    User? user = auth.currentUser;
    if (user != null && user.email != null) {
      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
    }
  }

  Future<void> updatePassword(String newPassword) async {
    User? user = auth.currentUser;
    if (user != null) {
      await user.updatePassword(newPassword);
      await user.reload();
    }
  }

  Future<void> updateEmail(String newEmail) async {
    final user = auth.currentUser;
    if (user != null) {
      await user.verifyBeforeUpdateEmail(newEmail);
      await db.collection('users').doc(user.uid).update({'email': newEmail});
    }
  }

  Future<void> sendEmailVerification() async {
    await auth.currentUser?.sendEmailVerification();
  }

  bool get isEmailVerified => auth.currentUser?.emailVerified ?? false;

  Future<void> deleteAccount() async {
    final user = auth.currentUser;
    final uid = user?.uid;

    if (user != null && uid != null) {
      await db.collection('users').doc(uid).delete();
      await user.delete();
    }
  }

  Future<void> updateUserProfile({String? name, String? phone, String? village}) async {
    final uid = currentUid;
    if (uid == null) return;

    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (phone != null) updates['phone'] = phone;
    if (village != null) updates['village'] = village;

    if (updates.isNotEmpty) {
      await db.collection('users').doc(uid).update(updates);
    }
  }

  Future<void> resetPassword(String email) async {
    await auth.sendPasswordResetEmail(email: email);
  }

  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String village,
    required String password,
  }) async {
    User? user;
    try {
      // 1. Attempt to create the Auth account
      try {
        final result = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        user = result.user;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          // Robust path: If account exists in Auth, try to sign in to see if profile is missing
          final signinResult = await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          user = signinResult.user;
        } else {
          rethrow;
        }
      }

      if (user != null) {
        // 2. Check and/or Create Firestore profile
        final doc = await db.collection('users').doc(user.uid).get();
        if (!doc.exists) {
          await db.collection('users').doc(user.uid).set({
            'name': name,
            'email': email,
            'phone': phone,
            'village': village,
            'createdAt': FieldValue.serverTimestamp(),
            'themeMode': 'system',
            'isMigrated': true,
          });
        }
        return user.uid;
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw e.toString();
    }
    return null;
  }

  Future<void> login(String email, String password) async {
    try {
      final result = await auth.signInWithEmailAndPassword(email: email, password: password);
      if (result.user == null) throw 'Login failed: No user returned.';
      
      // Check if Firestore profile exists
      final doc = await db.collection('users').doc(result.user!.uid).get();
      if (!doc.exists) {
        throw 'Your account exists but your profile is missing. Please contact support.';
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      throw e.toString();
    }
  }

  Future<void> logout() async {
    await auth.signOut();
  }

  Future<bool> isLoggedIn() async => auth.currentUser != null;

  Future<bool> hasBeenMigrated() async {
    try {
      User? user = auth.currentUser;
      if (user != null) {
        DocumentSnapshot doc = await db.collection('users').doc(user.uid).get();
        if (doc.exists) {
          return (doc.data() as Map<String, dynamic>)['isMigrated'] ?? false;
        }
      }
    } catch (_) {}
    return true; 
  }

  Future<void> markMigrationComplete() async {
    try {
      User? user = auth.currentUser;
      if (user != null) {
        await db.collection('users').doc(user.uid).update({'isMigrated': true});
      }
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> getUserData() async {
    try {
      User? user = auth.currentUser;
      if (user != null) {
        DocumentSnapshot doc = await db.collection('users').doc(user.uid).get();
        return doc.data() as Map<String, dynamic>?;
      }
    } catch (_) {}
    return null;
  }

  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use': return 'This email is already registered. Try logging in.';
      case 'weak-password': return 'Password is too weak. Minimum 6 characters.';
      case 'invalid-email': return 'The email address is not valid.';
      case 'user-not-found': return 'No account found with this email.';
      case 'wrong-password': return 'Incorrect password.';
      case 'network-request-failed': 
        return 'Network error. IMPORTANT: Ensure your device Date & Time are set to "Automatic" (2024).';
      default: return e.message ?? 'An unknown error occurred.';
    }
  }
}
