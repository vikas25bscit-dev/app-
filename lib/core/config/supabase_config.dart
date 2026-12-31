abstract final class SupabaseConfig {
  static const projectUrl = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const passwordResetRedirectUrl = String.fromEnvironment(
    'SUPABASE_REDIRECT_URL',
    defaultValue: 'surveyra://auth/callback',
  );

  static bool get isConfigured {
    final uri = Uri.tryParse(projectUrl.trim());
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        publishableKey.trim().isNotEmpty;
  }

  static String get configurationMessage {
    final uri = Uri.tryParse(projectUrl.trim());
    if (projectUrl.trim().isEmpty || publishableKey.trim().isEmpty) {
      return 'Add SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to env/supabase.local.json.';
    }
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'SUPABASE_URL must be a valid HTTPS project URL.';
    }
    return 'Supabase configuration is ready.';
  }
}
