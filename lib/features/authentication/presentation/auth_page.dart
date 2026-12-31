import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/auth_providers.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/auth_form_validators.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _statusMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(supabaseAuthRepositoryProvider);
    if (repository == null) return const _SupabaseSetupGuide();

    final authState = ref.watch(authUserProvider);
    final user = authState.value ?? repository.currentUser;
    if (user != null) return _buildSignedInPage(user, repository);

    return _buildAuthForm();
  }

  Widget _buildAuthForm() {
    final isSignUp = _isSignUp;
    return Scaffold(
      appBar: AppBar(title: const Text('Your account')),
      body: ListView(
        children: [
          AppResponsiveContent(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: AppSurfaceCard(
                  child: Form(
                    key: _formKey,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppPageHeader(
                            title: isSignUp
                                ? 'Create your account'
                                : 'Welcome back',
                            description: isSignUp
                                ? 'Join your neighborhood conversation.'
                                : 'Sign in to continue to Surveyra.',
                          ),
                          const SizedBox(height: AppTokens.spaceLg),
                          if (isSignUp) ...[
                            TextFormField(
                              controller: _fullNameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              decoration: const InputDecoration(
                                labelText: 'Full name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: AuthFormValidators.fullName,
                              onChanged: (_) => _clearFeedback(),
                            ),
                            const SizedBox(height: AppTokens.spaceMd),
                          ],
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            validator: AuthFormValidators.email,
                            onChanged: (_) => _clearFeedback(),
                          ),
                          const SizedBox(height: AppTokens.spaceMd),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: isSignUp
                                ? const [AutofillHints.newPassword]
                                : const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: isSignUp
                                ? AuthFormValidators.registrationPassword
                                : AuthFormValidators.password,
                            onChanged: (_) => _clearFeedback(),
                          ),
                          if (isSignUp) ...[
                            const SizedBox(height: AppTokens.spaceMd),
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.newPassword],
                              onFieldSubmitted: (_) => _submit(),
                              decoration: const InputDecoration(
                                labelText: 'Confirm password',
                                prefixIcon: Icon(Icons.lock_outline),
                              ),
                              validator: (value) =>
                                  AuthFormValidators.confirmPassword(
                                    value,
                                    _passwordController.text,
                                  ),
                              onChanged: (_) => _clearFeedback(),
                            ),
                          ],
                          if (_errorMessage != null ||
                              _statusMessage != null) ...[
                            const SizedBox(height: AppTokens.spaceMd),
                            _FeedbackPanel(
                              message: _errorMessage ?? _statusMessage!,
                              isError: _errorMessage != null,
                            ),
                          ],
                          const SizedBox(height: AppTokens.spaceLg),
                          FilledButton(
                            onPressed: _isSubmitting ? null : _submit,
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(isSignUp ? 'Create account' : 'Sign in'),
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          TextButton(
                            onPressed: _isSubmitting ? null : _toggleAuthMode,
                            child: Text(
                              isSignUp
                                  ? 'Already have an account? Sign in'
                                  : 'New to Surveyra? Create an account',
                            ),
                          ),
                          if (!isSignUp)
                            TextButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : _requestPasswordReset,
                              child: const Text('Forgot password?'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignedInPage(User user, AuthRepository repository) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your account')),
      body: ListView(
        children: [
          AppResponsiveContent(
            child: AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.account_circle_outlined, size: 44),
                  const SizedBox(height: AppTokens.spaceMd),
                  Text(
                    'Signed in',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  Text(user.email ?? 'Email not provided'),
                  const SizedBox(height: AppTokens.spaceLg),
                  OutlinedButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : () => _signOut(repository),
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: AppTokens.spaceMd),
                    _FeedbackPanel(message: _errorMessage!, isError: true),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final repository = ref.read(supabaseAuthRepositoryProvider);
    if (repository == null) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      if (_isSignUp) {
        final response = await repository.signUp(
          fullName: _fullNameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
        if (!response) {
          if (!mounted) return;
          setState(() {
            _statusMessage = 'Check your email to confirm your new account.';
          });
          return;
        }
      } else {
        await repository.signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      TextInput.finishAutofillContext(shouldSave: true);
      if (mounted) context.go('/');
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = AuthFormValidators.errorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signOut(AuthRepository repository) async {
    setState(() => _isSubmitting = true);
    try {
      await repository.signOut();
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not sign out. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _requestPasswordReset() async {
    final validation = AuthFormValidators.email(_emailController.text);
    if (validation != null) {
      setState(() {
        _errorMessage = validation;
        _statusMessage = null;
      });
      return;
    }
    final repository = ref.read(supabaseAuthRepositoryProvider);
    if (repository == null) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await repository.sendPasswordReset(
        email: _emailController.text,
        redirectTo: SupabaseConfig.passwordResetRedirectUrl,
      );
      if (mounted) {
        setState(
          () => _statusMessage = 'If an account exists for this email, a password reset link is on its way.',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = AuthFormValidators.errorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _toggleAuthMode() {
    _formKey.currentState?.reset();
    setState(() {
      _isSignUp = !_isSignUp;
      _errorMessage = null;
      _statusMessage = null;
    });
  }

  void _clearFeedback() {
    if (_errorMessage == null && _statusMessage == null) return;
    setState(() {
      _errorMessage = null;
      _statusMessage = null;
    });
  }
}

class _FeedbackPanel extends StatelessWidget {
  const _FeedbackPanel({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = isError
        ? colors.errorContainer
        : colors.primaryContainer;
    final foreground = isError
        ? colors.onErrorContainer
        : colors.onPrimaryContainer;

    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTokens.controlRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            color: foreground,
          ),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: Text(message, style: TextStyle(color: foreground)),
          ),
        ],
      ),
    );
  }
}

class _SupabaseSetupGuide extends StatelessWidget {
  const _SupabaseSetupGuide();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Connect Supabase')),
      body: ListView(
        children: [
          AppResponsiveContent(
            child: AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.cloud_outlined, size: 40, color: colors.primary),
                  const SizedBox(height: AppTokens.spaceMd),
                  Text(
                    'Supabase is not configured yet',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  Text(SupabaseConfig.configurationMessage),
                  const SizedBox(height: AppTokens.spaceMd),
                  const SelectableText(
                    'flutter run --dart-define-from-file=env/supabase.local.json',
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  Text(
                    'Use the project URL and publishable key only. Never put a secret or service_role key in a Flutter app.',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
