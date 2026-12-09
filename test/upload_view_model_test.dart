// UploadViewModel tests
// Added 2026-12-08 to raise coverage of the viewmodel layer.
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/services/UploadService.dart';
import 'package:tether_social/viewmodels/UploadViewModel.dart';

class FakeAuthService extends Fake implements AuthService {
  AppUser? user;
  FakeAuthService({this.user});
  @override
  AppUser? get currentUser => user;
}

class FakeUploadService extends Fake implements UploadService {
  UploadException? throwOnUpload;
  int uploadCalls = 0;
  void Function(double)? lastOnProgress;

  // Steer the pickers from tests.
  PickedAudio? nextAudio;          // returned by pickAudioFile
  PickedImage? nextCover;          // returned by pickCoverImage
  UploadException? throwOnPick;    // thrown by either picker

  @override
  Future<PickedAudio?> pickAudioFile() async {
    if (throwOnPick != null) throw throwOnPick!;
    return nextAudio;
  }

  @override
  Future<PickedImage?> pickCoverImage() async {
    if (throwOnPick != null) throw throwOnPick!;
    return nextCover;
  }

  @override
  Future<UploadedTrack> uploadTrack({
    required String ownerUid,
    required PickedAudio audio,
    required String title,
    required String genre,
    String description = '',
    String lookingFor = '',
    String artistName = '',
    PickedImage? cover,
    void Function(double progress)? onProgress,
  }) async {
    uploadCalls++;
    lastOnProgress = onProgress;
    if (throwOnUpload != null) throw throwOnUpload!;
    onProgress?.call(0.5);
    onProgress?.call(1.0);
    return UploadedTrack(
      id: 'track_1',
      ownerUid: ownerUid,
      title: title.trim(),
      genre: genre,
      description: description,
      lookingFor: lookingFor,
      fileName: audio.fileName,
      sizeBytes: audio.sizeBytes,
      createdAt: DateTime.now(),
    );
  }
}

/// Throws a non-UploadException from the upload path, to hit the generic catch.
class _ThrowingUploadService extends Fake implements UploadService {
  @override
  Future<PickedAudio?> pickAudioFile() async => null;
  @override
  Future<PickedImage?> pickCoverImage() async => null;
  @override
  Future<UploadedTrack> uploadTrack({
    required String ownerUid,
    required PickedAudio audio,
    required String title,
    required String genre,
    String description = '',
    String lookingFor = '',
    String artistName = '',
    PickedImage? cover,
    void Function(double progress)? onProgress,
  }) async {
    throw StateError('unexpected');
  }
}

/// Throws a non-UploadException from both pickers, to hit the generic catch.
class _ThrowingPickService extends Fake implements UploadService {
  @override
  Future<PickedAudio?> pickAudioFile() async => throw StateError('picker broke');
  @override
  Future<PickedImage?> pickCoverImage() async => throw StateError('picker broke');
  @override
  Future<UploadedTrack> uploadTrack({
    required String ownerUid,
    required PickedAudio audio,
    required String title,
    required String genre,
    String description = '',
    String lookingFor = '',
    String artistName = '',
    PickedImage? cover,
    void Function(double progress)? onProgress,
  }) async =>
      throw UnimplementedError();
}

final _sampleAudio = PickedAudio(
  fileName: 'demo.mp3',
  extension: 'mp3',
  bytes: Uint8List(0),
);

final _sampleCover = PickedImage(
  fileName: 'cover.png',
  extension: 'png',
  bytes: Uint8List(0),
);

void main() {
  group('UploadViewModel', () {
    late FakeAuthService auth;
    late FakeUploadService uploads;
    late UploadViewModel vm;

    AppUser signedIn() => const AppUser(
          uid: 'u1',
          email: 'a@b.com',
          displayName: 'Artist',
          emailVerified: true,
        );

    setUp(() {
      auth = FakeAuthService(user: signedIn());
      uploads = FakeUploadService();
      vm = UploadViewModel(auth, uploads);
    });

    tearDown(() => vm.dispose());

    // --- Validators ---------------------------------------------------------

    test('validateTitle rejects empty and over-long titles', () {
      expect(UploadViewModel.validateTitle(''), 'Give your track a title.');
      expect(UploadViewModel.validateTitle('  '), 'Give your track a title.');
      expect(
        UploadViewModel.validateTitle('x' * 81),
        'Keep the title under 80 characters.',
      );
      expect(UploadViewModel.validateTitle('Fine'), isNull);
    });

    test('validateDescription rejects over 500 characters', () {
      expect(
        UploadViewModel.validateDescription('x' * 501),
        'Keep it under 500 characters.',
      );
      expect(UploadViewModel.validateDescription('short'), isNull);
    });

    // --- Upload validation ---------------------------------------------------

    test('upload fails without an audio file', () async {
      final ok = await vm.upload(title: 'T');
      expect(ok, isFalse);
      expect(vm.error, 'Choose an audio file first.');
      expect(uploads.uploadCalls, 0);
    });

    test('upload fails without a genre', () async {
      vm.audio = _sampleAudio;
      final ok = await vm.upload(title: 'T');
      expect(ok, isFalse);
      expect(vm.error, 'Pick a genre.');
    });

    test('upload fails until the human-made pledge is ticked', () async {
      vm.audio = _sampleAudio;
      vm.setGenre('Lo-fi');
      final ok = await vm.upload(title: 'T');
      expect(ok, isFalse);
      expect(vm.error, 'Confirm this track is your own, human-made work.');
    });

    test('upload fails when signed out', () async {
      auth.user = null;
      vm.audio = _sampleAudio;
      vm.setGenre('Lo-fi');
      vm.setPledge(true);
      final ok = await vm.upload(title: 'T');
      expect(ok, isFalse);
      expect(vm.error, 'You\'re signed out. Log in again.');
    });

    test('successful upload reports progress and clears the form', () async {
      vm.audio = _sampleAudio;
      vm.setGenre('Lo-fi');
      vm.setPledge(true);

      final ok = await vm.upload(title: '  Late Bus  ', description: 'd');

      expect(ok, isTrue);
      expect(vm.successMessage, '"Late Bus" is posted.');
      expect(vm.error, isNull);
      expect(vm.progress, 0);
      expect(vm.audio, isNull);
      expect(vm.genre, isNull);
      expect(vm.agreedToHumanMadePledge, isFalse);
      expect(uploads.uploadCalls, 1);
    });

    test('UploadException message is surfaced', () async {
      vm.audio = _sampleAudio;
      vm.setGenre('Lo-fi');
      vm.setPledge(true);
      uploads.throwOnUpload = const UploadException('Couldn\'t upload.');

      final ok = await vm.upload(title: 'T');
      expect(ok, isFalse);
      expect(vm.error, 'Couldn\'t upload.');
    });

    test('generic upload error becomes the fallback message', () async {
      final throwingVm = UploadViewModel(auth, _ThrowingUploadService());
      throwingVm.audio = _sampleAudio;
      throwingVm.setGenre('Lo-fi');
      throwingVm.setPledge(true);

      final ok = await throwingVm.upload(title: 'T');
      expect(ok, isFalse);
      expect(throwingVm.error, 'Upload failed. Try again.');
      throwingVm.dispose();
    });

    test('removeAudio and removeCover clear their fields', () {
      vm.audio = _sampleAudio;
      vm.cover = PickedImage(
        fileName: 'c.png',
        extension: 'png',
        bytes: Uint8List(0),
      );
      vm.removeAudio();
      vm.removeCover();
      expect(vm.audio, isNull);
      expect(vm.cover, isNull);
    });

    // --- Audio picker -------------------------------------------------------

    test('pickAudio stores the picked file', () async {
      uploads.nextAudio = _sampleAudio;
      await vm.pickAudio();
      expect(vm.audio, same(_sampleAudio));
      expect(vm.error, isNull);
      expect(vm.isPicking, isFalse);
    });

    test('pickAudio keeps the old pick when the user cancels', () async {
      uploads.nextAudio = _sampleAudio;
      await vm.pickAudio();
      uploads.nextAudio = null; // cancel
      await vm.pickAudio();
      expect(vm.audio, same(_sampleAudio));
    });

    test('pickAudio surfaces UploadException', () async {
      uploads.throwOnPick = const UploadException('Pick an audio file.');
      await vm.pickAudio();
      expect(vm.error, 'Pick an audio file.');
      expect(vm.audio, isNull);
    });

    test('pickAudio surfaces a generic picker error', () async {
      final pickVm = UploadViewModel(auth, _ThrowingPickService());
      await pickVm.pickAudio();
      expect(pickVm.error, 'Couldn\'t open that file.');
      pickVm.dispose();
    });

    // --- Cover picker -------------------------------------------------------

    test('pickCover stores the picked image', () async {
      uploads.nextCover = _sampleCover;
      await vm.pickCover();
      expect(vm.cover, same(_sampleCover));
      expect(vm.error, isNull);
      expect(vm.isPickingCover, isFalse);
    });

    test('pickCover keeps the old pick when the user cancels', () async {
      uploads.nextCover = _sampleCover;
      await vm.pickCover();
      uploads.nextCover = null;
      await vm.pickCover();
      expect(vm.cover, same(_sampleCover));
    });

    test('pickCover surfaces UploadException', () async {
      uploads.throwOnPick = const UploadException('That image is over 5 MB.');
      await vm.pickCover();
      expect(vm.error, 'That image is over 5 MB.');
      expect(vm.cover, isNull);
    });

    test('pickCover surfaces a generic picker error', () async {
      final pickVm = UploadViewModel(auth, _ThrowingPickService());
      await pickVm.pickCover();
      expect(pickVm.error, 'Couldn\'t open that image.');
      pickVm.dispose();
    });
  });
}