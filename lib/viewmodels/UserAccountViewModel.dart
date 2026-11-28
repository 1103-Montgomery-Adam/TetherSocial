// UserAccountViewModel.dart
// Author: Elijah
// Date: 2026-11-28
//
// Drives the Profile tab (profile header, the user's tracks, settings) and
// the Edit Profile page.
import 'package:flutter/foundation.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/services/ProfileService.dart';
import 'package:tether_social/services/UploadService.dart';

class UserAccountViewModel extends ChangeNotifier {
  final AuthService _auth;
  final ProfileService _profiles;
  final UploadService _uploads;

  UserAccountViewModel(this._auth, {ProfileService? profiles, UploadService? uploads})
      : _profiles = profiles ?? ProfileService(),
        _uploads = uploads ?? UploadService() {
    _auth.addListener(notifyListeners); // name changes show up right away
  }

  static const List<String> genreOptions = [
    'Hip-hop', 'R&B', 'Pop', 'Rock', 'Indie', 'Electronic', 'House',
    'Jazz', 'Folk', 'Country', 'Classical', 'Lo-fi', 'Metal', 'Other',
  ];

  // --- State the views read ---
  UserProfile? profile;
  List<UploadedTrack> tracks = [];
  bool isLoading = false;
  bool isSaving = false;
  String? error;
  String? info;

  String get displayName => _auth.currentUser?.displayName ?? '';
  String get email => _auth.currentUser?.email ?? '';
  bool get emailVerified => _auth.currentUser?.emailVerified ?? false;
  String get initial => displayName.isEmpty ? '?' : displayName[0].toUpperCase();

  // --- Validators (TextFormField shape) ---
  static String? validateDisplayName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your artist name.';
    if (v.length > 40) return 'Keep it under 40 characters.';
    return null;
  }

  static String? validateBio(String? value) =>
      (value?.length ?? 0) > 300 ? 'Keep your bio under 300 characters.' : null;

  /// "Guitar, vocals , " -> ['Guitar', 'vocals']
  static List<String> parseInstruments(String text) => text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  // --- Actions ---

  /// Loads the profile and the user's tracks. Call once when the tab opens,
  /// and again to refresh (e.g. after posting).
  Future<void> load() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || isLoading) return;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      profile = await _profiles.getProfile(uid);
      tracks = await _uploads.tracksBy(uid);
    } catch (e) {
      error = 'Couldn\'t load your profile.';
      debugPrint('UserAccountViewModel.load: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Saves the Edit Profile form. Returns true on success.
  Future<bool> saveProfile({
    required String displayName,
    required String bio,
    required String instrumentsText,
    required List<String> genres,
  }) async {
    final current = profile;
    if (current == null || isSaving) return false;
    isSaving = true;
    error = null;
    info = null;
    notifyListeners();
    try {
      if (displayName.trim() != this.displayName) {
        await _auth.updateDisplayName(displayName);
      }
      final updated = current.copyWith(
        bio: bio.trim(),
        instruments: parseInstruments(instrumentsText),
        genres: genres,
      );
      await _profiles.saveProfile(updated);
      profile = updated;
      info = 'Profile saved.';
      return true;
    } catch (e) {
      error = 'Couldn\'t save. Try again.';
      debugPrint('UserAccountViewModel.saveProfile: $e');
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  // Settings switches save immediately.
  Future<void> setOpenToCollab(bool value) =>
      _saveSetting((p) => p.copyWith(openToCollab: value));
  Future<void> setPrivateProfile(bool value) =>
      _saveSetting((p) => p.copyWith(privateProfile: value));
  Future<void> setNotifications(bool value) =>
      _saveSetting((p) => p.copyWith(notificationsOn: value));

  Future<void> _saveSetting(UserProfile Function(UserProfile) change) async {
    final before = profile;
    if (before == null) return;
    profile = change(before); // update the switch instantly
    error = null;
    notifyListeners();
    try {
      await _profiles.saveProfile(profile!);
    } catch (e) {
      profile = before; // put the switch back
      error = 'Couldn\'t save that setting.';
      debugPrint('UserAccountViewModel._saveSetting: $e');
      notifyListeners();
    }
  }

  Future<void> sendPasswordReset() async {
    error = null;
    try {
      await _auth.sendPasswordReset(email);
      info = 'Password reset link sent to $email.';
    } catch (e) {
      error = 'Couldn\'t send the reset email.';
      debugPrint('UserAccountViewModel.sendPasswordReset: $e');
    }
    notifyListeners();
  }

  /// main.dart swaps to the login screen on its own afterwards.
  Future<void> signOut() => _auth.signOut();

  /// Deletes profile + account. The view must confirm with the user first.
  Future<void> deleteAccount() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    isSaving = true;
    notifyListeners();
    try {
      await _profiles.deleteProfile(uid);
      await _auth.deleteAccount(); // main.dart then shows the login screen
    } catch (e) {
      error = 'Couldn\'t delete your account. Log in again and retry.';
      debugPrint('UserAccountViewModel.deleteAccount: $e');
      isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(notifyListeners);
    super.dispose();
  }
}
