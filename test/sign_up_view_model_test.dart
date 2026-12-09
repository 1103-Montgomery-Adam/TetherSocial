// SignUpViewModel tests
// Added 2026-12-08 to raise coverage of the viewmodel layer.
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/viewmodels/SignUpViewModel.dart';

class FakeAuthService extends Fake implements AuthService {
  bool shouldThrowAuthException = false;
  bool shouldThrowGeneric = false;
  String authMessage = 'An account with that email already exists.';
  int signUpCalls = 0;

  @override
  Future<void> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    signUpCalls++;
    if (shouldThrowAuthException) throw AuthException(authMessage);
    if (shouldThrowGeneric) throw Exception('boom');
  }
}

class _SlowAuthService extends Fake implements AuthService {
  final _gate = Completer<void>();
  int signUpCalls = 0;

  @override
  Future<void> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    signUpCalls++;
    await _gate.future;
  }

  void release() => _gate.complete();
}

void main() {
  group('SignUpViewModel', () {
    late FakeAuthService auth;
    late SignUpViewModel vm;

    setUp(() {
      auth = FakeAuthService();
      vm = SignUpViewModel(auth);
    });

    tearDown(() => vm.dispose());

    test('refuses to sign up until the human-made pledge is ticked', () async {
      final result = await vm.signUp(
        displayName: 'A',
        email: 'a@b.com',
        password: 'password123',
      );
      expect(result, isFalse);
      expect(vm.error, 'Please agree to the human-made pledge to join.');
      expect(auth.signUpCalls, 0);
    });

    test('successful sign-up returns true and clears error', () async {
      vm.setPledge(true);
      final result = await vm.signUp(
        displayName: 'A',
        email: 'a@b.com',
        password: 'password123',
      );
      expect(result, isTrue);
      expect(vm.error, isNull);
      expect(vm.isBusy, isFalse);
    });

    test('AuthException message is surfaced', () async {
      vm.setPledge(true);
      auth.shouldThrowAuthException = true;
      auth.authMessage = 'An account with that email already exists.';
      final result = await vm.signUp(
        displayName: 'A',
        email: 'a@b.com',
        password: 'password123',
      );
      expect(result, isFalse);
      expect(vm.error, 'An account with that email already exists.');
    });

    test('generic exception becomes the fallback message', () async {
      vm.setPledge(true);
      auth.shouldThrowGeneric = true;
      final result = await vm.signUp(
        displayName: 'A',
        email: 'a@b.com',
        password: 'password123',
      );
      expect(result, isFalse);
      expect(vm.error, 'Something went wrong. Try again.');
    });

    test('busy guard ignores a second call while one is running', () async {
      final slowAuth = _SlowAuthService();
      final slowVm = SignUpViewModel(slowAuth);
      slowVm.setPledge(true);

      final first = slowVm.signUp(
        displayName: 'A',
        email: 'a@b.com',
        password: 'password123',
      );
      expect(slowVm.isBusy, isTrue);

      final second = await slowVm.signUp(
        displayName: 'A',
        email: 'a@b.com',
        password: 'password123',
      );
      expect(second, isFalse); // rejected by the busy guard

      slowAuth.release();
      await first;
      expect(slowAuth.signUpCalls, 1);
      slowVm.dispose();
    });
  });
}