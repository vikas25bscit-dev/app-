import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/auth_providers.dart';
import '../domain/auth_form_validators.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _message;
  bool _failed = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reset password')),
    body: ListView(
      children: [
        AppResponsiveContent(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AppSurfaceCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppPageHeader(
                        title: 'Choose a new password',
                        description: 'Your reset link is verified. Set a new password for your Surveyra account.',
                      ),
                      const SizedBox(height: AppTokens.spaceLg),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          labelText: 'New password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: AuthFormValidators.registrationPassword,
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      TextFormField(
                        controller: _confirmation,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Confirm new password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (value) =>
                            AuthFormValidators.confirmPassword(
                              value,
                              _password.text,
                            ),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: AppTokens.spaceMd),
                        Container(
                          padding: const EdgeInsets.all(AppTokens.spaceMd),
                          decoration: BoxDecoration(
                            color: _failed
                                ? Theme.of(context).colorScheme.errorContainer
                                : Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                            borderRadius: BorderRadius.circular(
                              AppTokens.controlRadius,
                            ),
                          ),
                          child: Text(
                            _message!,
                            style: TextStyle(
                              color: _failed
                                  ? Theme.of(context)
                                        .colorScheme
                                        .onErrorContainer
                                  : Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppTokens.spaceLg),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Update password'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final repository = ref.read(supabaseAuthRepositoryProvider);
    if (repository == null) return;
    setState(() {
      _busy = true;
      _message = null;
      _failed = false;
    });
    try {
      await repository.updatePassword(_password.text);
      if (!mounted) return;
      setState(
        () => _message = 'Password updated. You can continue using Surveyra.',
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = AuthFormValidators.errorMessage(error);
          _failed = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
