import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../features/authentication/application/auth_providers.dart';
import '../../../features/authentication/data/supabase_auth_repository.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _savingTheme = false;
  bool _signingOut = false;
  String? _feedback;
  bool _feedbackIsError = false;

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeModeProvider);
    final authState = ref.watch(authUserProvider);
    final repository = ref.watch(supabaseAuthRepositoryProvider);
    final user = authState.value ?? repository?.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          AppResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appearance',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  'Choose how Surveyra looks on this device.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                AppSurfaceCard(
                  padding: const EdgeInsets.all(AppTokens.spaceMd),
                  child: themeState.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppTokens.spaceMd),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, stack) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Could not load your saved appearance preference.',
                        ),
                        TextButton.icon(
                          onPressed: () => ref.invalidate(themeModeProvider),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                    data: (selectedMode) => SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_outlined),
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {selectedMode},
                      onSelectionChanged: _savingTheme
                          ? null
                          : (selection) => _saveThemeMode(selection.single),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXl),
                Text(
                  'Account',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  'Manage your profile and sign-in session.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                AppSurfaceCard(
                  child: authState.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppTokens.spaceMd),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, stack) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Could not load your account session.'),
                        TextButton.icon(
                          onPressed: () => ref.invalidate(authUserProvider),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                    data: (_) => user == null
                        ? _signedOutAccount(context)
                        : _signedInAccount(context, user.email, repository),
                  ),
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: AppTokens.spaceMd),
                  _FeedbackMessage(
                    message: _feedback!,
                    isError: _feedbackIsError,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _signedOutAccount(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'No account is signed in.',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: AppTokens.spaceXs),
      const Text('Sign in to edit your profile or view response history.'),
      const SizedBox(height: AppTokens.spaceMd),
      FilledButton.tonalIcon(
        onPressed: () => context.go('/profile'),
        icon: const Icon(Icons.person_outline),
        label: const Text('Open profile'),
      ),
    ],
  );

  Widget _signedInAccount(
    BuildContext context,
    String? email,
    AuthRepository? repository,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Signed in as', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: AppTokens.spaceXs),
      Text(
        email ?? 'Email not provided',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      const SizedBox(height: AppTokens.spaceMd),
      Wrap(
        spacing: AppTokens.spaceSm,
        runSpacing: AppTokens.spaceSm,
        children: [
          OutlinedButton.icon(
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit profile'),
          ),
          OutlinedButton.icon(
            onPressed: _signingOut || repository == null
                ? null
                : () => _signOut(repository),
            icon: _signingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    ],
  );

  Future<void> _saveThemeMode(ThemeMode mode) async {
    setState(() {
      _savingTheme = true;
      _feedback = null;
    });
    try {
      await ref.read(themeModeProvider.notifier).setThemeMode(mode);
      if (mounted) {
        setState(() {
          _feedback = 'Appearance preference saved.';
          _feedbackIsError = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _feedback = 'Could not save your theme choice. Please try again.';
          _feedbackIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _savingTheme = false);
    }
  }

  Future<void> _signOut(AuthRepository repository) async {
    setState(() {
      _signingOut = true;
      _feedback = null;
    });
    try {
      await repository.signOut();
      if (mounted) {
        setState(() {
          _feedback = 'Signed out successfully.';
          _feedbackIsError = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _feedback = 'Could not sign out. Please try again.';
          _feedbackIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }
}

class _FeedbackMessage extends StatelessWidget {
  const _FeedbackMessage({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: isError ? colors.errorContainer : colors.primaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.controlRadius),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isError ? colors.onErrorContainer : colors.onPrimaryContainer,
        ),
      ),
    );
  }
}
