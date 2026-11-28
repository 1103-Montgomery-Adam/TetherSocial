// SignUpViewModel.dart
// Author: Elijah Gutierrez
// Date: 2026-11-18
import 'package:flutter/foundation.dart';
import 'package:tether_social/services/AuthService.dart';

class SignUpViewModel extends ChangeNotifier {
  final AuthService _auth;
  SignUpViewModel(this._auth);

  bool isBusy = false;
  String? error;

  // Members must agree that what they share is their own, human-made work.
  bool agreedToHumanMadePledge = false;

  void setPledge(bool value) {
    agreedToHumanMadePledge = value;
    notifyListeners();
  }

  /// Returns true when the account was created.
  Future<bool> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    if (isBusy) return false;
    if (!agreedToHumanMadePledge) {
      error = 'Please agree to the human-made pledge to join.';
      notifyListeners();
      return false;
    }
    isBusy = true;
    error = null;
    notifyListeners();
    try {
      await _auth.signUp(displayName: displayName, email: email, password: password);
      return true;
    } on AuthException catch (e) {
      error = e.message;
      return false;
    } catch (e) {
      error = 'Something went wrong. Try again.';
      debugPrint('SignUpViewModel: $e');
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }
}
