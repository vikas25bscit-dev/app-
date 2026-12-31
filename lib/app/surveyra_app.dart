import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/routing/app_router.dart';
import '../features/authentication/application/auth_providers.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_mode_provider.dart';

class SurveyraApp extends ConsumerWidget {
  const SurveyraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    ref.listen(authEventsProvider, (previous, next) {
      if (next.value?.event == AuthChangeEvent.passwordRecovery) {
        router.go('/reset-password');
      }
    });
    return MaterialApp.router(
      title: 'Surveyra',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider).value ?? ThemeMode.system,
      routerConfig: router,
    );
  }
}
