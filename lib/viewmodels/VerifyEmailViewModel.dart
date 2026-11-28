// VerifyEmailViewModel.dart
// Author: Elijah Gutierrez
// Date: 2026-11-18
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:tether_social/services/AuthService.dart';

class VerifyEmailViewModel extends ChangeNotifier {
  final AuthService _auth;
  VerifyEmailViewModel(this._auth);

  static const int resendCooldownSeconds = 30;

  bool isBusy = false;
  String? message;
  int cooldownLeft = 0;
  Timer? _timer;

  String get email => _auth.currentUser?.email ?? '';

  /// When verified, AuthService notifies its listeners and main.dart
  /// switches to the home screen on its own.
  Future<void> checkVerified() async {
    if (isBusy) return;
    isBusy = true;
    message = null;
    notifyListeners();
    try {
      final verified = await _auth.reloadAndCheckVerified();
      if (!verified) {
        message = 'Not verified yet. Click the link in the email, then try again.';
      }
    } catch (e) {
      message = 'Couldn\'t check right now. Try again.';
      debugPrint('VerifyEmailViewModel: $e');
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> resend() async {
    if (isBusy || cooldownLeft > 0) return;
    isBusy = true;
    notifyListeners();
    try {
      await _auth.sendVerificationEmail();
      message = 'Sent a new link to $email.';
      _startCooldown();
    } catch (e) {
      message = 'Couldn\'t send the email. Try again shortly.';
      debugPrint('VerifyEmailViewModel: $e');
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> useDifferentAccount() => _auth.signOut();

  void _startCooldown() {
    cooldownLeft = resendCooldownSeconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      cooldownLeft--;
      if (cooldownLeft <= 0) t.cancel();
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
