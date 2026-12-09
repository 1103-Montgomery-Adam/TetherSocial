// VerifyEmailViewModel tests
// Added 2026-12-09 to raise coverage of the viewmodel layer.
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/viewmodels/VerifyEmailViewModel.dart';

class FakeAuthService extends Fake implements AuthService {
  final ChangeNotifier _notifier = ChangeNotifier();

  AppUser? user;
  bool verified = false;
  bool throwOnCheck = false;
  bool throwOnSend = false;
  int sendVerificationCalls = 0;
  int signOutCalls = 0;

  FakeAuthService({this.user});

  @override
  AppUser? get currentUser => user;

  @override
  void addListener(VoidCallback listener) => _notifier.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _notifier.removeListener(listener);

  @override
  void notifyListeners() => _notifier.notifyListeners();

  @override
  void dispose() => _notifier.dispose();

  @override
  Future<bool> reloadAndCheckVerified() async {
    if (throwOnCheck) throw Exception('boom');
    return verified;
  }

  @override
  Future<void> sendVerificationEmail() async {
    sendVerificationCalls++;
    if (throwOnSend) throw Exception('boom');
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    user = null;
  }
}

const _user = AppUser(
  uid: 'u1',
  email: 'a@b.com',
  displayName: 'Maya',
  emailVerified: false,
);

void main() {
  group('VerifyEmailViewModel', () {
    late FakeAuthService auth;
    late VerifyEmailViewModel vm;

    setUp(() {
      auth = FakeAuthService(user: _user);
      vm = VerifyEmailViewModel(auth);
    });

    tearDown(() => vm.dispose());

    test('email getter reads the current user', () {
      expect(vm.email, 'a@b.com');
    });

    test('email getter is empty when signed out', () {
      auth.user = null;
      expect(vm.email, '');
    });

    test('checkVerified clears the message when the user is verified', () async {
      auth.verified = true;
      await vm.checkVerified();
      expect(vm.message, isNull);
      expect(vm.isBusy, isFalse);
    });

    test('checkVerified prompts the user when still unverified', () async {
      auth.verified = false;
      await vm.checkVerified();
      expect(
        vm.message,
        'Not verified yet. Click the link in the email, then try again.',
      );
      expect(vm.isBusy, isFalse);
    });

    test('checkVerified surfaces an error if the reload throws', () async {
      auth.throwOnCheck = true;
      await vm.checkVerified();
      expect(vm.message, 'Couldn\'t check right now. Try again.');
      expect(vm.isBusy, isFalse);
    });

    test('resend sends the email and starts the cooldown', () {
      fakeAsync((async) {
        vm.resend();
        async.flushMicrotasks();

        expect(auth.sendVerificationCalls, 1);
        expect(vm.message, 'Sent a new link to a@b.com.');
        expect(vm.cooldownLeft, VerifyEmailViewModel.resendCooldownSeconds);
        expect(vm.isBusy, isFalse);

        // The viewmodel owns a periodic timer; let it run out inside fakeAsync.
        async.elapse(const Duration(seconds: VerifyEmailViewModel.resendCooldownSeconds));
        expect(vm.cooldownLeft, 0);
      });
    });

    test('resend is ignored while the cooldown is running', () {
      fakeAsync((async) {
        vm.resend();
        async.flushMicrotasks();
        expect(auth.sendVerificationCalls, 1);

        vm.resend(); // still cooling down
        async.flushMicrotasks();
        expect(auth.sendVerificationCalls, 1);

        async.elapse(const Duration(seconds: VerifyEmailViewModel.resendCooldownSeconds));
      });
    });

    test('resend surfaces an error', () {
      fakeAsync((async) {
        auth.throwOnSend = true;
        vm.resend();
        async.flushMicrotasks();
        expect(vm.message, 'Couldn\'t send the email. Try again shortly.');
        expect(vm.isBusy, isFalse);
      });
    });

    test('useDifferentAccount signs the user out', () async {
      await vm.useDifferentAccount();
      expect(auth.signOutCalls, 1);
    });
  });
}