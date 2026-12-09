// UserAccountViewModel tests
// Added 2026-12-08 to raise coverage of the viewmodel layer.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/services/ProfileService.dart';
import 'package:tether_social/services/UploadService.dart';
import 'package:tether_social/viewmodels/UserAccountViewModel.dart';

class FakeAuthService extends Fake implements AuthService {
  final ChangeNotifier _notifier = ChangeNotifier();

  AppUser? user;
  int updateDisplayNameCalls = 0;
  String? lastDisplayName;
  int deleteAccountCalls = 0;
  int passwordResetCalls = 0;
  String? lastResetEmail;
  bool throwOnUpdate = false;

  FakeAuthService({this.user});

  @override
  AppUser? get currentUser => user;

  // ChangeNotifier plumbing the viewmodel's constructor needs.
  @override
  void addListener(VoidCallback listener) => _notifier.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _notifier.removeListener(listener);

  @override
  void notifyListeners() => _notifier.notifyListeners();

  @override
  void dispose() => _notifier.dispose();

  @override
  Future<void> updateDisplayName(String name) async {
    updateDisplayNameCalls++;
    lastDisplayName = name;
    if (throwOnUpdate) throw Exception('boom');
    final u = user!;
    user = AppUser(
      uid: u.uid,
      email: u.email,
      displayName: name.trim(),
      emailVerified: u.emailVerified,
    );
    notifyListeners();
  }

  @override
  Future<void> deleteAccount() async {
    deleteAccountCalls++;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    passwordResetCalls++;
    lastResetEmail = email;
  }

  @override
  Future<void> signOut() async {}
}

/// In-memory profile store that mimics the real service's contract.
class FakeProfileService extends Fake implements ProfileService {
  final Map<String, UserProfile> store = {};
  bool throwOnGet = false;
  bool throwOnSave = false;

  @override
  Future<UserProfile> getProfile(String uid) async {
    if (throwOnGet) throw Exception('boom');
    return store[uid] ?? UserProfile(uid: uid);
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    if (throwOnSave) throw Exception('boom');
    store[profile.uid] = profile;
  }

  @override
  Future<void> deleteProfile(String uid) async {
    store.remove(uid);
  }
}

class FakeUploadService extends Fake implements UploadService {
  List<UploadedTrack> tracks = [];
  bool throwOnTracks = false;

  @override
  Future<List<UploadedTrack>> tracksBy(String uid) async {
    if (throwOnTracks) throw Exception('boom');
    return tracks;
  }
}

const _user = AppUser(
  uid: 'u1',
  email: 'a@b.com',
  displayName: 'Maya',
  emailVerified: true,
);

void main() {
  group('UserAccountViewModel', () {
    late FakeAuthService auth;
    late FakeProfileService profiles;
    late FakeUploadService uploads;
    late UserAccountViewModel vm;

    setUp(() {
      auth = FakeAuthService(user: _user);
      profiles = FakeProfileService();
      uploads = FakeUploadService();
      vm = UserAccountViewModel(auth, profiles: profiles, uploads: uploads);
    });

    tearDown(() => vm.dispose());

    test('exposes auth-derived getters', () {
      expect(vm.displayName, 'Maya');
      expect(vm.email, 'a@b.com');
      expect(vm.emailVerified, isTrue);
      expect(vm.initial, 'M');
    });

    test('initial is ? when the display name is empty', () {
      auth.user = const AppUser(uid: 'u1', email: '', displayName: '', emailVerified: false);
      expect(vm.initial, '?');
    });

    test('validators enforce their limits', () {
      expect(UserAccountViewModel.validateDisplayName(''), 'Enter your artist name.');
      expect(
        UserAccountViewModel.validateDisplayName('x' * 41),
        'Keep it under 40 characters.',
      );
      expect(UserAccountViewModel.validateBio('x' * 301), 'Keep your bio under 300 characters.');
      expect(UserAccountViewModel.validateDisplayName('Maya'), isNull);
    });

    test('parseInstruments trims and drops empties', () {
      expect(
        UserAccountViewModel.parseInstruments('Guitar, vocals , , bass'),
        ['Guitar', 'vocals', 'bass'],
      );
    });

    test('load populates profile and tracks', () async {
      uploads.tracks = [
        UploadedTrack(
          id: 't1', ownerUid: 'u1', title: 'T', genre: 'G', description: '',
          lookingFor: '', fileName: 'a.mp3', sizeBytes: 0, createdAt: DateTime.now(),
        ),
      ];
      await vm.load();
      expect(vm.profile, isNotNull);
      expect(vm.profile!.uid, 'u1');
      expect(vm.tracks.length, 1);
      expect(vm.isLoading, isFalse);
    });

    test('load does nothing when signed out', () async {
      auth.user = null;
      await vm.load();
      expect(vm.profile, isNull);
    });

    test('load surfaces failures and clears loading', () async {
      profiles.throwOnGet = true;
      await vm.load();
      expect(vm.error, 'Couldn\'t load your profile.');
      expect(vm.isLoading, isFalse);
    });

    test('saveProfile updates the display name and stores the profile', () async {
      await vm.load();
      final ok = await vm.saveProfile(
        displayName: 'New Name',
        bio: '  hi  ',
        instrumentsText: 'Guitar, bass',
        genres: ['Lo-fi'],
      );
      expect(ok, isTrue);
      expect(auth.updateDisplayNameCalls, 1);
      expect(auth.lastDisplayName, 'New Name');
      expect(vm.profile!.bio, 'hi');
      expect(vm.profile!.instruments, ['Guitar', 'bass']);
      expect(vm.profile!.genres, ['Lo-fi']);
      expect(vm.info, 'Profile saved.');
    });

    test('saveProfile returns false before load', () async {
      final ok = await vm.saveProfile(
        displayName: 'X', bio: '', instrumentsText: '', genres: [],
      );
      expect(ok, isFalse);
    });

    test('saveProfile surfaces save failures', () async {
      await vm.load();
      profiles.throwOnSave = true;
      final ok = await vm.saveProfile(
        displayName: 'Maya', bio: '', instrumentsText: '', genres: [],
      );
      expect(ok, isFalse);
      expect(vm.error, 'Couldn\'t save. Try again.');
    });

    test('settings toggles update the profile', () async {
      await vm.load();
      await vm.setOpenToCollab(false);
      await vm.setPrivateProfile(true);
      await vm.setNotifications(false);
      expect(vm.profile!.openToCollab, isFalse);
      expect(vm.profile!.privateProfile, isTrue);
      expect(vm.profile!.notificationsOn, isFalse);
    });

    test('a failed settings save reverts the switch', () async {
      await vm.load();
      profiles.throwOnSave = true;
      await vm.setOpenToCollab(false);
      expect(vm.profile!.openToCollab, isTrue); // reverted
      expect(vm.error, 'Couldn\'t save that setting.');
    });

    test('sendPasswordReset records the email and sets info', () async {
      await vm.sendPasswordReset();
      expect(auth.passwordResetCalls, 1);
      expect(auth.lastResetEmail, 'a@b.com');
      expect(vm.info, 'Password reset link sent to a@b.com.');
    });

    test('deleteAccount removes the profile and the auth account', () async {
      await vm.load();
      profiles.store['u1'] = UserProfile(uid: 'u1', bio: 'x');
      await vm.deleteAccount();
      expect(auth.deleteAccountCalls, 1);
      expect(profiles.store.containsKey('u1'), isFalse);
    });

    test('deleteAccount does nothing when signed out', () async {
      auth.user = null;
      await vm.deleteAccount();
      expect(auth.deleteAccountCalls, 0);
    });
  });
}