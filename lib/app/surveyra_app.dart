import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/routing/app_router.dart';
import '../features/authentication/application/auth_providers.dart';
import '../features/surveys/application/survey_providers.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_mode_provider.dart';

class SurveyraApp extends ConsumerStatefulWidget {
  const SurveyraApp({super.key});

  @override
  ConsumerState<SurveyraApp> createState() => _SurveyraAppState();
}

class _SurveyraAppState extends ConsumerState<SurveyraApp>
    with WidgetsBindingObserver {
  late final Timer _syncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => unawaited(_syncPendingChanges()),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_syncPendingChanges());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncPendingChanges());
    }
  }

  Future<void> _syncPendingChanges() async {
    try {
      await ref.read(surveyRepositoryProvider)?.syncPendingChanges();
    } catch (_) {
      // Keep pending offline work for the next timer or resume retry.
    }
  }

  @override
  void dispose() {
    _syncTimer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
