// LoginViewModel.dart
// Author: Elijah Gutierrez
// Date: 2026-11-18
import 'package:flutter/foundation.dart';
import 'package:tether_social/services/AuthService.dart';

class LoginViewModel extends ChangeNotifier {
  final AuthService _auth;
  LoginViewModel(this._auth);

  bool isBusy = false;
  String? error;
  String? info;

  Future<void> signIn(String email, String password) => _run(() async {
        await _auth.signIn(email: email, password: password);
      });

  Future<void> forgotPassword(String email) => _run(() async {
        if (email.trim().isEmpty) {
          throw const AuthException('Enter your email above first.');
        }
        await _auth.sendPasswordReset(email.trim());
        info = 'If that account exists, a reset link is on its way.';
      });

  Future<void> _run(Future<void> Function() action) async {
    if (isBusy) return;
    isBusy = true;
    error = null;
    info = null;
    notifyListeners();
    try {
      await action();
    } on AuthException catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Something went wrong. Try again.';
      debugPrint('LoginViewModel: $e');
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }
}
