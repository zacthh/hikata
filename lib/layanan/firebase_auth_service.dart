import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart' as gsi;
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:ppkd_b6/model/user_model_firebase.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Mendapatkan state login (stream)
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Mendapatkan User saat ini
  User? get currentUser => _auth.currentUser;

  // Fungsi internal untuk membuat atau update data user di Firestore
  Future<UserModelFirebase> _createOrUpdateFirestoreUser(User user, {String? name}) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final doc = await docRef.get();

    if (!doc.exists) {
      UserModelFirebase newUser = UserModelFirebase(
        uid: user.uid,
        name: name ?? user.displayName ?? 'Pengguna',
        email: user.email ?? '',
        photoUrl: user.photoURL,
        totalScore: 0,
        unlockedLevel: 1,
        createdAt: DateTime.now(),
        lastActive: DateTime.now(),
      );
      await docRef.set(newUser.toJson());
      return newUser;
    } else {
      Map<String, dynamic> updates = {'lastActive': Timestamp.now()};
      
      final dbName = doc.data()?['name'] as String?;
      final validName = name ?? user.displayName;
      if (validName != null && validName.isNotEmpty && (dbName == null || dbName.isEmpty || dbName == 'Pengguna' || dbName == 'Student')) {
        updates['name'] = validName;
      }
      
      await docRef.update(updates);
      final updatedDoc = await docRef.get();
      return UserModelFirebase.fromJson(updatedDoc.data() as Map<String, dynamic>);
    }
  }

  // Registrasi Email
  Future<UserModelFirebase?> registerWithEmail(String name, String email, String password) async {
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (userCredential.user != null) {
        await userCredential.user!.updateDisplayName(name);
        return await _createOrUpdateFirestoreUser(userCredential.user!, name: name);
      }
    } catch (e) {
      throw Exception(_handleAuthException(e));
    }
    return null;
  }

  // Login Email
  Future<UserModelFirebase?> loginWithEmail(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (userCredential.user != null) {
        return await _createOrUpdateFirestoreUser(userCredential.user!);
      }
    } catch (e) {
      throw Exception(_handleAuthException(e));
    }
    return null;
  }

  // Login Google
  Future<UserModelFirebase?> signInWithGoogle() async {
    try {
      final gsi.GoogleSignInAccount? googleUser = await gsi.GoogleSignIn().signIn();
      if (googleUser == null) return null; // Batal login

      final gsi.GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential = await _auth.signInWithCredential(credential);
      if (userCredential.user != null) {
        return await _createOrUpdateFirestoreUser(userCredential.user!);
      }
    } catch (e) {
      throw Exception('Gagal login dengan Google: $e');
    }
    return null;
  }

  // Login Apple
  Future<UserModelFirebase?> signInWithApple() async {
    try {
      final AuthorizationCredentialAppleID appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final OAuthCredential credential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      UserCredential userCredential = await _auth.signInWithCredential(credential);
      if (userCredential.user != null) {
        String? name;
        if (appleCredential.givenName != null || appleCredential.familyName != null) {
          name = '${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}'.trim();
        }
        return await _createOrUpdateFirestoreUser(userCredential.user!, name: name);
      }
    } catch (e) {
      throw Exception('Gagal login dengan Apple: $e');
    }
    return null;
  }

  Future<UserModelFirebase?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModelFirebase.fromJson(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('Error mendapatkan data user: $e');
    }
    return null;
  }

  Future<bool> checkEmailExists(String email) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      return snapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error cek email: $e');
      return false; // Anggap tidak ada jika error
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception(_handleAuthException(e));
    }
  }

  Future<void> signOut() async {
    await gsi.GoogleSignIn().signOut();
    await _auth.signOut();
  }

  String _handleAuthException(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
          return t.auth.errors.userNotFound;
        case 'wrong-password':
          return t.auth.errors.wrongPassword;
        case 'invalid-credential':
          return t.auth.errors.invalidCredential;
        case 'email-already-in-use':
          return t.auth.errors.emailAlreadyInUse;
        case 'invalid-email':
          return t.auth.errors.invalidEmail;
        case 'weak-password':
          return t.auth.errors.weakPassword;
        default:
          return e.message ?? t.auth.errors.fallbackError;
      }
    }
    return e.toString();
  }
}
