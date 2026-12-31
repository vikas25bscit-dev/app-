import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/surveyra_app.dart';
import 'core/config/supabase_config.dart';
import 'features/authentication/application/auth_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SupabaseClient? client;
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.projectUrl.trim(),
      publishableKey: SupabaseConfig.publishableKey.trim(),
    );
    client = Supabase.instance.client;
  }

  runApp(
    ProviderScope(
      overrides: [supabaseClientProvider.overrideWithValue(client)],
      child: const SurveyraApp(),
    ),
  );
}
