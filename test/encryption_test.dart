//Adam Montgomery
//November 16th, 2026
// Updated 2026-12-08 by Jackson Palmer: Updated .record -> .toRecord(); added RFC 8439
// known-answer vector with help of Claude Code.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/services/EncryptionService.dart';

//to run test:
//flutter test test/encryption_test.dart

void main() {
  group('EncryptionService ChaCha20 Tests', () {
    late EncryptionService encryptionService;

    setUp(() {
      encryptionService = EncryptionService();
    });

    test('encrypt and decrypt round trip returns identical audio data', () {
      // Create simulated audio bytes
      final originalAudio = Uint8List.fromList(
        List.generate(256, (i) => (i * 7 + 13) % 256),
      );

      final result = encryptionService.encrypt(originalAudio);

      // Verify that key is 32 bytes and encrypted audio has nonce prepended
      expect(result.key.length, 32);
      expect(result.nonce.length, 12);
      expect(result.encryptedAudio.length, 12 + originalAudio.length);

      // Verify ciphertext differs from original audio
      final ciphertextOnly = result.encryptedAudio.sublist(12);
      expect(ciphertextOnly, isNot(equals(originalAudio)));

      // Decrypt using the returned key
      final decryptedAudio = encryptionService.decrypt(
        result.encryptedAudio,
        result.key,
      );

      expect(decryptedAudio, equals(originalAudio));
    });

    test('supports Dart 3 record destructuring', () {
      final sampleAudio = Uint8List.fromList(utf8.encode('Sample audio track data'));

      final (encryptedAudio, key) = encryptionService.encrypt(sampleAudio).toRecord();

      final decrypted = encryptionService.decrypt(encryptedAudio, key);
      expect(decrypted, equals(sampleAudio));
    });

    test('encrypt with a user-provided 32-byte key works correctly', () {
      final customKey = Uint8List.fromList(List.generate(32, (i) => i));
      final audioData = Uint8List.fromList(utf8.encode('Tether audio test payload'));

      final result = encryptionService.encrypt(audioData, key: customKey);

      expect(result.key, equals(customKey));

      final decrypted = encryptionService.decrypt(result.encryptedAudio, customKey);
      expect(decrypted, equals(audioData));
    });

    test('decrypting with the wrong key does not yield original plaintext', () {
      final audioData = Uint8List.fromList(utf8.encode('Secret audio data'));
      final result = encryptionService.encrypt(audioData);

      final wrongKey = Uint8List.fromList(List.generate(32, (i) => 255 - i));
      final corrupted = encryptionService.decrypt(result.encryptedAudio, wrongKey);

      expect(corrupted, isNot(equals(audioData)));
    });

    test('handles large audio data (1 MB simulation)', () {
      final random = Random(42);
      final oneMbAudio = Uint8List(1024 * 1024);
      for (var i = 0; i < oneMbAudio.length; i++) {
        oneMbAudio[i] = random.nextInt(256);
      }

      final result = encryptionService.encrypt(oneMbAudio);
      expect(result.encryptedAudio.length, 12 + oneMbAudio.length);

      final decrypted = encryptionService.decrypt(result.encryptedAudio, result.key);
      expect(decrypted, equals(oneMbAudio));
    });

    test('empty audio payload encrypts and decrypts cleanly', () {
      final emptyAudio = Uint8List(0);
      final result = encryptionService.encrypt(emptyAudio);

      expect(result.encryptedAudio.length, 12); // Only nonce

      final decrypted = encryptionService.decrypt(result.encryptedAudio, result.key);
      expect(decrypted.length, 0);
    });

    test('throws ArgumentError if key is not 32 bytes', () {
      final audio = Uint8List(10);
      final shortKey = Uint8List(16);

      expect(
        () => encryptionService.encrypt(audio, key: shortKey),
        throwsArgumentError,
      );

      expect(
        () => encryptionService.decrypt(Uint8List(20), shortKey),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError if encrypted payload is shorter than 12 bytes', () {
      final tooShortPayload = Uint8List(8);
      final validKey = Uint8List(32);

      expect(
        () => encryptionService.decrypt(tooShortPayload, validKey),
        throwsArgumentError,
      );
    });

    test('Base64 and Hex key helpers encode and decode correctly', () {
      final key = encryptionService.generateKey();

      final base64String = EncryptionService.keyToBase64(key);
      final restoredFromBase64 = EncryptionService.keyFromBase64(base64String);
      expect(restoredFromBase64, equals(key));

      final hexString = EncryptionService.keyToHex(key);
      final restoredFromHex = EncryptionService.keyFromHex(hexString);
      expect(restoredFromHex, equals(key));
    });

    test('matches the RFC 8439 ChaCha20 known-answer vector', () {
      // RFC 8439 section 2.4.2: key is 00..1f, nonce is 00:00:00:00:00:00:00:4a:00:00:00:00,
      // counter starts at 1, plaintext is the 114-byte "Ladies and Gentlemen..." text.
      final key = Uint8List.fromList(List.generate(32, (i) => i));
      final nonce = Uint8List.fromList([0, 0, 0, 0, 0, 0, 0, 0x4a, 0, 0, 0, 0]);

      final plaintext = Uint8List.fromList(utf8.encode(
        "Ladies and Gentlemen of the class of '99: If I could offer you "
        'only one tip for the future, sunscreen would be it.',
      ));

      // Counter 1 is what EncryptionService uses internally.
      final result = encryptionService.encrypt(plaintext, key: key, nonce: nonce);

      // Ciphertext from the RFC (nonce is prepended by encrypt, so skip the first 12 bytes).
      final expectedCipher = Uint8List.fromList([
        0x6e, 0x2e, 0x35, 0x9a, 0x25, 0x68, 0xf9, 0x80, 0x41, 0xba, 0x07, 0x28,
        0xdd, 0x0d, 0x69, 0x81, 0xe9, 0x7e, 0x7a, 0xec, 0x1d, 0x43, 0x60, 0xc2,
        0x0a, 0x27, 0xaf, 0xcc, 0xfd, 0x9f, 0xae, 0x0b, 0xf9, 0x1b, 0x65, 0xc5,
        0x52, 0x47, 0x33, 0xab, 0x8f, 0x59, 0x3d, 0xab, 0xcd, 0x62, 0xb3, 0x57,
        0x16, 0x39, 0xd6, 0x24, 0xe6, 0x51, 0x52, 0xab, 0x8f, 0x53, 0x0c, 0x35,
        0x9f, 0x08, 0x61, 0xd8, 0x07, 0xca, 0x0d, 0xbf, 0x50, 0x0d, 0x6a, 0x61,
        0x56, 0xa3, 0x8e, 0x08, 0x8a, 0x22, 0xb6, 0x5e, 0x52, 0xbc, 0x51, 0x4d,
        0x16, 0xcc, 0xf8, 0x06, 0x81, 0x8c, 0xe9, 0x1a, 0xb7, 0x79, 0x37, 0x36,
        0x5a, 0xf9, 0x0b, 0xbf, 0x74, 0xa3, 0x5b, 0xe6, 0xb4, 0x0b, 0x8e, 0xed,
        0xf2, 0x78, 0x5e, 0x42, 0x87, 0x4d,
      ]);

      expect(result.encryptedAudio.sublist(12), equals(expectedCipher));

      final decrypted = encryptionService.decrypt(result.encryptedAudio, key);
      expect(decrypted, equals(plaintext));
    });
  });
}