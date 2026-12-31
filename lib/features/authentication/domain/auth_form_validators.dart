import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class AuthFormValidators {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.length < 2) return 'Enter your name (at least 2 characters).';
    if (name.length > 100) return 'Name must be 100 characters or fewer.';
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address.';
    if (!_emailPattern.hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    if ((value ?? '').isEmpty) return 'Enter your password.';
    return null;
  }

  static String? registrationPassword(String? value) {
    if ((value ?? '').length < 8) {
      return 'Use at least 8 characters for your password.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Confirm your password.';
    if (value != password) return 'Passwords do not match.';
    return null;
  }

  static String errorMessage(Object error) {
    if (error is! AuthException) {
      return 'We could not reach Supabase. Check your connection and try again.';
    }

    final message = error.message.trim();
    final normalized = message.toLowerCase();
    if (normalized.contains('invalid login credentials')) {
      return 'Email or password is incorrect. Check your details and try again.';
    }
    if (normalized.contains('email not confirmed')) {
      return 'Confirm your email address before signing in.';
    }
    if (normalized.contains('rate limit') || normalized.contains('too many')) {
      return 'There have been too many attempts. Wait a moment and try again.';
    }
    return message.isEmpty
        ? 'Sign in failed. Check your details and try again.'
        : message;
  }
}
