// AuthFormValidators.dart
// Author: Elijah Gutierrez
// Date: 2026-11-18
//
// Shared form checks for the login and sign-up screens. Each returns an error
// message, or null when the value is fine (the shape TextFormField expects).
class AuthFormValidators {
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email.';
    if (!_email.hasMatch(v)) return 'That email doesn\'t look right.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a password.';
    if (v.length < 8) return 'Use at least 8 characters.';
    return null;
  }

  static String? displayName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your artist name.';
    if (v.length > 40) return 'Keep it under 40 characters.';
    return null;
  }
}
