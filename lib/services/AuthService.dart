// AuthService.dart
// Author: Elijah 
// Date: 2026-11-18 (updated 2026-11-28: updateDisplayName, deleteAccount)
//
// Model layer for accounts: sign-up, login, email verification, sign-out.
//
// Backed by Firebase Authentication (converted from the in-memory stub on
// 2026-11-30; public methods are unchanged, so views and viewmodels didn't change).
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final bool emailVerified;

  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.emailVerified,
  });
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
  @override
  String toString() => message;
}

class AuthService extends ChangeNotifier {
  final FirebaseAuth _firebaseAuth;
  StreamSubscription<User?>? _userChangesSub;

  /// [firebaseAuth] can be replaced with a fake in tests.
  AuthService({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance {
    // Fires on sign-in, sign-out, session restore on app start, token expiry
    // and profile updates, so main.dart always shows the right screen even when
    // the change didn't come from one of our methods.
    _userChangesSub = _firebaseAuth.userChanges().listen((_) => notifyListeners());
  }

  /// The signed-in user, or null when signed out.
  AppUser? get currentUser {
    final User? user = _firebaseAuth.currentUser;
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      emailVerified: user.emailVerified,
    );
  }

  Future<void> signUp({
  required String displayName,
  required String email,
  required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      await credential.user?.updateDisplayName(displayName.trim());
      await credential.user?.sendEmailVerification();
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw const AuthException('An account with that email already exists.');
      } else if (e.code == 'weak-password') {
        throw const AuthException('The password provided is too weak.');
      } else if (e.code == 'invalid-email') {
        throw const AuthException('That email address is invalid.');
      }
      throw AuthException(e.message ?? 'Sign up failed.');
    }
  }

  // Firebase: signInWithEmailAndPassword. Map FirebaseAuthException codes
  // ('invalid-credential', 'user-disabled', 'too-many-requests') to messages.
  Future<void> signIn({required String email, required String password}) async {
    final key = email.trim().toLowerCase();
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: key,
        password: password,
      );
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' ||
          e.code == 'user-not-found' ||
          e.code == 'wrong-password') {
        throw const AuthException('Invalid email or password.');
      } else if (e.code == 'invalid-email') {
        throw const AuthException('That email address is invalid.');
      } else if (e.code == 'too-many-requests') {
        throw const AuthException('Too many attempts. Please try again later.');
      }
      throw AuthException(e.message ?? 'Sign in failed.');
    }
  }

  Future<void> sendVerificationEmail() async {
    final user = _firebaseAuth.currentUser;

    if (user == null) {
      throw const AuthException('No user is currently signed in.');
    }

    if (user.emailVerified) {
      return;
    }

    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        throw const AuthException('Please wait a moment before requesting another email.');
      }
      throw AuthException(e.message ?? 'Could not send verification email.');
    }
}

  // Fetches fresh user data from Firebase and returns whether the email is verified.
  Future<bool> reloadAndCheckVerified() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return false;

    try {
      await user.reload();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-disabled' || e.code == 'user-not-found') {
        throw const AuthException('This account is no longer available.');
      }
      throw AuthException(e.message ?? 'Could not check verification status.');
    }

    // Re-read currentUser: reload() doesn't update the `user` object above.
    final refreshed = _firebaseAuth.currentUser;
    notifyListeners();
    return refreshed?.emailVerified ?? false;
  }

  /// Emails a password reset link. Succeeds silently for unknown emails so the
  /// app never reveals which emails have accounts.
  Future<void> sendPasswordReset(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return; // don't reveal that the account doesn't exist
      if (e.code == 'invalid-email') {
        throw const AuthException('That email address is invalid.');
      } else if (e.code == 'too-many-requests') {
        throw const AuthException('Too many attempts. Please try again later.');
      }
      throw AuthException(e.message ?? 'Could not send reset email.');
    }
  }

  Future<void> updateDisplayName(String name) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) throw const AuthException('You\'re signed out.');
    try {
      await user.updateDisplayName(name.trim());
      await user.reload(); // so currentUser returns the new name right away
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.message ?? 'Could not update your name.');
    }
  }

  /// Permanently deletes the Firebase account. Firebase requires a recent
  /// login for this; if it's been too long, the user must log in again first.
  Future<void> deleteAccount() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;
    try {
      await user.delete();
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw const AuthException('For security, log in again before deleting your account.');
      }
      throw AuthException(e.message ?? 'Could not delete your account.');
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    notifyListeners();
  }

  @override
  void dispose() {
    _userChangesSub?.cancel();
    super.dispose();
  }
}
