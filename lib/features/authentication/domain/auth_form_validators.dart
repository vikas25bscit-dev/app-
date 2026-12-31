import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class AuthFormValidators {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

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
