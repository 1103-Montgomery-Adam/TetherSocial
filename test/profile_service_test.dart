// ProfileService / UserProfile tests
// Added 2026-12-09 to push line coverage past 75%.
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/services/ProfileService.dart';

void main() {
  group('UserProfile', () {
    test('defaults are sensible', () {
      const p = UserProfile(uid: 'u1');
      expect(p.uid, 'u1');
      expect(p.bio, '');
      expect(p.instruments, isEmpty);
      expect(p.genres, isEmpty);
      expect(p.openToCollab, isTrue);
      expect(p.privateProfile, isFalse);
      expect(p.notificationsOn, isTrue);
    });

    test('copyWith replaces only the given fields', () {
      const p = UserProfile(uid: 'u1', bio: 'old', instruments: ['Guitar']);
      final copy = p.copyWith(bio: 'new', genres: ['Lo-fi']);
      expect(copy.bio, 'new');
      expect(copy.genres, ['Lo-fi']);
      expect(copy.instruments, ['Guitar']); // untouched
      expect(copy.uid, 'u1');
      expect(copy.openToCollab, isTrue);
    });

    test('toJson round-trips through fromJson', () {
      const p = UserProfile(
        uid: 'u1',
        bio: 'producer',
        instruments: ['Guitar', 'Vocals'],
        genres: ['Lo-fi'],
        openToCollab: false,
        privateProfile: true,
        notificationsOn: false,
      );
      final back = UserProfile.fromJson(p.toJson());
      expect(back.uid, 'u1');
      expect(back.bio, 'producer');
      expect(back.instruments, ['Guitar', 'Vocals']);
      expect(back.genres, ['Lo-fi']);
      expect(back.openToCollab, isFalse);
      expect(back.privateProfile, isTrue);
      expect(back.notificationsOn, isFalse);
    });

    test('fromJson fills defaults for missing fields', () {
      final p = UserProfile.fromJson({'uid': 'u2'});
      expect(p.uid, 'u2');
      expect(p.bio, '');
      expect(p.instruments, isEmpty);
      expect(p.openToCollab, isTrue);
      expect(p.privateProfile, isFalse);
      expect(p.notificationsOn, isTrue);
    });
  });

  group('ProfileService', () {
    test('getProfile returns a fresh profile for an unknown uid', () async {
      final service = ProfileService();
      final p = await service.getProfile('unknown-uid');
      expect(p.uid, 'unknown-uid');
      expect(p.bio, '');
    });

    test('saveProfile then getProfile returns the saved profile', () async {
      final service = ProfileService();
      const saved = UserProfile(uid: 'u1', bio: 'hello', genres: ['Rock']);
      await service.saveProfile(saved);
      final loaded = await service.getProfile('u1');
      expect(loaded.bio, 'hello');
      expect(loaded.genres, ['Rock']);
    });

    test('deleteProfile removes the saved profile', () async {
      final service = ProfileService();
      await service.saveProfile(const UserProfile(uid: 'u1', bio: 'x'));
      await service.deleteProfile('u1');
      final loaded = await service.getProfile('u1');
      expect(loaded.bio, ''); // back to the default
    });
  });
}