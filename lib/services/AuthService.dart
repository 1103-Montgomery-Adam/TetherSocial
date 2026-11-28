// AuthService.dart
// Author: Elijah 
// Date: 2026-11-18 (updated 2026-11-28: updateDisplayName, deleteAccount)
//
// Model layer for accounts: sign-up, login, email verification, sign-out.
//
// THIS IS A TEMPORARY STUB. Accounts live in memory only and are lost on
// page refresh. When firebase_auth is added, keep the public methods the same
// and swap each body for the FirebaseAuth call named in its comment. Nothing
// in the views or viewmodels needs to change.
import 'package:flutter/foundation.dart';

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

class _StubAccount {
  final String uid;
  final String password;
  String displayName;
  bool verified = false;
  bool verificationSent = false;
  _StubAccount(this.uid, this.password, this.displayName);
}

class AuthService extends ChangeNotifier {
  // STUB storage: email -> account
  final Map<String, _StubAccount> _accounts = {};
  String? _currentEmail;

  // Firebase: FirebaseAuth.instance.currentUser (and listen to authStateChanges()
  // / userChanges() to call notifyListeners()).
  AppUser? get currentUser {
    final email = _currentEmail;
    if (email == null) return null;
    final a = _accounts[email]!;
    return AppUser(
      uid: a.uid,
      email: email,
      displayName: a.displayName,
      emailVerified: a.verified,
    );
  }

  // Firebase: createUserWithEmailAndPassword, then user.updateDisplayName(name),
  // then user.sendEmailVerification().
  Future<void> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    await _fakeDelay();
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthException('An account with that email already exists.');
    }
    _accounts[key] = _StubAccount('stub_${_accounts.length + 1}', password, displayName.trim());
    _currentEmail = key;
    await sendVerificationEmail();
    notifyListeners();
  }

  // Firebase: signInWithEmailAndPassword. Map FirebaseAuthException codes
  // ('invalid-credential', 'user-disabled', 'too-many-requests') to messages.
  Future<void> signIn({required String email, required String password}) async {
    await _fakeDelay();
    final key = email.trim().toLowerCase();
    final a = _accounts[key];
    if (a == null || a.password != password) {
      throw const AuthException('Incorrect email or password.');
    }
    _currentEmail = key;
    notifyListeners();
  }

  // Firebase: currentUser!.sendEmailVerification()
  Future<void> sendVerificationEmail() async {
    await _fakeDelay();
    final email = _currentEmail;
    if (email == null) return;
    _accounts[email]!.verificationSent = true;
    debugPrint('[AuthService stub] Verification email "sent" to $email');
  }

  // Firebase: await currentUser!.reload(); then read currentUser!.emailVerified.
  // STUB: pretends the user clicked the link once an email was sent.
  Future<bool> reloadAndCheckVerified() async {
    await _fakeDelay();
    final email = _currentEmail;
    if (email == null) return false;
    final a = _accounts[email]!;
    if (a.verificationSent) a.verified = true;
    notifyListeners();
    return a.verified;
  }

  // Firebase: sendPasswordResetEmail(email: email)
  Future<void> sendPasswordReset(String email) async {
    await _fakeDelay();
    debugPrint('[AuthService stub] Password reset "sent" to $email');
  }

  // Firebase: await currentUser!.updateDisplayName(name); await currentUser!.reload();
  Future<void> updateDisplayName(String name) async {
    await _fakeDelay();
    final email = _currentEmail;
    if (email == null) throw const AuthException('You\'re signed out.');
    _accounts[email]!.displayName = name.trim();
    notifyListeners();
  }

  // Firebase: await currentUser!.delete(). Firebase may throw
  // 'requires-recent-login'; then ask the user to log in again and retry.
  Future<void> deleteAccount() async {
    await _fakeDelay();
    final email = _currentEmail;
    if (email == null) return;
    _accounts.remove(email);
    _currentEmail = null;
    notifyListeners();
  }

  // Firebase: FirebaseAuth.instance.signOut()
  Future<void> signOut() async {
    _currentEmail = null;
    notifyListeners();
  }

  Future<void> _fakeDelay() => Future.delayed(const Duration(milliseconds: 400));
}
