// LoginViewModel tests
// Jackson Palmer, Created 2026-12-08 with help from Claude Code
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/viewmodels/LoginViewModel.dart';

/// Minimal fake: only the two methods LoginViewModel calls are real.
class FakeAuthService extends Fake implements AuthService {
  bool shouldThrowAuthException = false;
  bool shouldThrowGeneric = false;
  String authMessage = 'Incorrect email or password.';
  String? resetEmailReceived;

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (shouldThrowAuthException) throw AuthException(authMessage);
    if (shouldThrowGeneric) throw Exception('boom');
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (shouldThrowAuthException) throw AuthException(authMessage);
    if (shouldThrowGeneric) throw Exception('boom');
    resetEmailReceived = email;
  }
}

/// AuthService whose signIn hangs until the test releases it.
class _SlowAuthService extends Fake implements AuthService {
  final _gate = Completer<void>();
  int signInCalls = 0;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    await _gate.future;
  }

  void release() => _gate.complete();
}

void main() {
  group('LoginViewModel', () {
    late FakeAuthService auth;
    late LoginViewModel vm;

    setUp(() {
      auth = FakeAuthService();
      vm = LoginViewModel(auth);
    });

    tearDown(() => vm.dispose());

    test('successful sign-in leaves no error and clears busy', () async {
      await vm.signIn('a@b.com', 'password123');
      expect(vm.error, isNull);
      expect(vm.isBusy, isFalse);
    });

    test('AuthException message is surfaced as the error', () async {
      auth.shouldThrowAuthException = true;
      auth.authMessage = 'Incorrect email or password.';
      await vm.signIn('a@b.com', 'wrong');
      expect(vm.error, 'Incorrect email or password.');
      expect(vm.isBusy, isFalse);
    });

    test('generic exception becomes the fallback message', () async {
      auth.shouldThrowGeneric = true;
      await vm.signIn('a@b.com', 'password123');
      expect(vm.error, 'Something went wrong. Try again.');
      expect(vm.isBusy, isFalse);
    });

    test('busy guard ignores a second sign-in while one is running', () async {
      final slowAuth = _SlowAuthService();
      final slowVm = LoginViewModel(slowAuth);

      final first = slowVm.signIn('a@b.com', 'password123');
      expect(slowVm.isBusy, isTrue);

      await slowVm.signIn('a@b.com', 'password123'); // returns immediately
      expect(slowAuth.signInCalls, 1);               // second call never reached auth

      slowAuth.release();                            // let the first call finish
      await first;

      expect(slowVm.isBusy, isFalse);
      slowVm.dispose();
    });

    test('forgotPassword with empty email throws the "enter email" message', () async {
      await vm.forgotPassword('   ');
      expect(vm.error, 'Enter your email above first.');
    });

    test('forgotPassword sends the trimmed email and sets info', () async {
      await vm.forgotPassword('  a@b.com  ');
      expect(auth.resetEmailReceived, 'a@b.com');
      expect(vm.info, 'If that account exists, a reset link is on its way.');
      expect(vm.error, isNull);
    });

    test('forgotPassword surfaces AuthException', () async {
      auth.shouldThrowAuthException = true;
      await vm.forgotPassword('a@b.com');
      expect(vm.error, 'Incorrect email or password.');
    });
  });
}