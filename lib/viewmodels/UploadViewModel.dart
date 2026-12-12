// UploadViewModel.dart
// Author: Elijah 
// Date: 2026-11-28
// Edited by Elijah: optional cover art
import 'package:flutter/foundation.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/services/UploadService.dart';

class UploadViewModel extends ChangeNotifier {
  final AuthService _auth;
  final UploadService _uploads;

  UploadViewModel(this._auth, [UploadService? uploads])
      : _uploads = uploads ?? UploadService();

  static const List<String> genres = [
    'Hip-hop', 'R&B', 'Pop', 'Rock', 'Indie', 'Electronic', 'House',
    'Jazz', 'Folk', 'Country', 'Classical', 'Lo-fi', 'Metal', 'Other',
  ];

  // --- State the view reads ---
  PickedAudio? audio;
  PickedImage? cover; // optional cover art
  String? genre;
  bool agreedToHumanMadePledge = false;

  bool isPicking = false;
  bool isPickingCover = false;
  bool isUploading = false;
  double progress = 0; // 0.0 to 1.0 while uploading
  String? error;
  String? successMessage;

  bool get isBusy => isPicking || isPickingCover || isUploading;

  // --- Form validators (TextFormField shape: message, or null if fine) ---
  static String? validateTitle(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Give your track a title.';
    if (v.length > 80) return 'Keep the title under 80 characters.';
    return null;
  }

  static String? validateDescription(String? value) =>
      (value?.length ?? 0) > 500 ? 'Keep it under 500 characters.' : null;

  // --- Actions ---
  Future<void> pickAudio() async {
    if (isBusy) return;
    isPicking = true;
    error = null;
    successMessage = null;
    notifyListeners();
    try {
      final picked = await _uploads.pickAudioFile();
      if (picked != null) audio = picked; // null = user cancelled; keep old pick
    } on UploadException catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Couldn\'t open that file.';
      debugPrint('UploadViewModel.pickAudio: $e');
    } finally {
      isPicking = false;
      notifyListeners();
    }
  }

  void removeAudio() {
    audio = null;
    notifyListeners();
  }

  Future<void> pickCover() async {
    if (isBusy) return;
    isPickingCover = true;
    error = null;
    successMessage = null;
    notifyListeners();
    try {
      final picked = await _uploads.pickCoverImage();
      if (picked != null) cover = picked; // null = cancelled; keep old pick
    } on UploadException catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Couldn\'t open that image.';
      debugPrint('UploadViewModel.pickCover: $e');
    } finally {
      isPickingCover = false;
      notifyListeners();
    }
  }

  void removeCover() {
    cover = null;
    notifyListeners();
  }

  void setGenre(String? value) {
    genre = value;
    notifyListeners();
  }

  void setPledge(bool value) {
    agreedToHumanMadePledge = value;
    notifyListeners();
  }

  /// Returns true when the post was uploaded. Validate the form first.
  Future<bool> upload({
    required String title,
    String description = '',
    String lookingFor = '',
  }) async {
    if (isBusy) return false;

    final problem = audio == null
            ? 'Choose an audio file first.'
            : genre == null
                ? 'Pick a genre.'
                : !agreedToHumanMadePledge
                    ? 'Confirm this track is your own, human-made work.'
                    : _auth.currentUser == null
                        ? 'You\'re signed out. Log in again.'
                        : null;
    if (problem != null) {
      error = problem;
      successMessage = null;
      notifyListeners();
      return false;
    }

    isUploading = true;
    progress = 0;
    error = null;
    successMessage = null;
    notifyListeners();
    try {
      final track = await _uploads.uploadTrack(
        ownerUid: _auth.currentUser!.uid,
        audio: audio!,
        title: title,
        genre: genre!,
        description: description,
        lookingFor: lookingFor,
        artistName: _auth.currentUser!.displayName,
        cover: cover,
        onProgress: (p) {
          progress = p;
          notifyListeners();
        },
      );
      successMessage = '"${track.title}" is posted.';
      _clearForm();
      return true;
    } on UploadException catch (e) {
      error = e.message;
      return false;
    } catch (e) {
      error = 'Upload failed. Try again.';
      debugPrint('UploadViewModel.upload: $e');
      return false;
    } finally {
      isUploading = false;
      notifyListeners();
    }
  }

  void _clearForm() {
    audio = null;
    cover = null;
    genre = null;
    agreedToHumanMadePledge = false;
    progress = 0;
  }
}
