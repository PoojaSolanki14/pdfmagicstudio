import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../providers/auth_providers.dart';

/// Which form the screen is showing.
enum EmailAuthMode { signIn, register, resetPassword }

/// Email sign-in, registration and password reset.
///
/// One screen for all three because they share the same field set and the same
/// error surface; splitting them would triple the validation code to save one
/// enum. The mode is a route parameter, so each is still independently
/// deep-linkable and back navigation behaves.
class EmailAuthScreen extends ConsumerStatefulWidget {
  const EmailAuthScreen({required this.mode, super.key});

  final EmailAuthMode mode;

  @override
  ConsumerState<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends ConsumerState<EmailAuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  bool _obscure = true;
  bool _resetSent = false;

  bool get _isRegister => widget.mode == EmailAuthMode.register;

  bool get _isReset => widget.mode == EmailAuthMode.resetPassword;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    FocusScope.of(context).unfocus();
    final AuthController controller = ref.read(authControllerProvider.notifier);

    if (_isReset) {
      final bool sent = await controller.sendPasswordReset(_email.text);
      if (sent && mounted) setState(() => _resetSent = true);
      return;
    }

    if (_isRegister) {
      await controller.register(
        email: _email.text,
        password: _password.text,
        displayName: _name.text.trim().isEmpty ? null : _name.text.trim(),
      );
      return;
    }

    await controller.signInWithEmail(
      email: _email.text,
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AuthUiState state = ref.watch(authControllerProvider);

    ref.listen<AuthUiState>(authControllerProvider, (
      AuthUiState? previous,
      AuthUiState next,
    ) {
      if (next.failure != null && next.failure != previous?.failure) {
        AppFeedback.failure(context, next.failure!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(switch (widget.mode) {
          EmailAuthMode.signIn => 'Sign in',
          EmailAuthMode.register => 'Create account',
          EmailAuthMode.resetPassword => 'Reset password',
        }),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xxl,
            AppSpacing.lg,
            AppSpacing.xxl,
            AppSpacing.xxxl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _resetSent
                  ? _ResetSentPanel(email: _email.text)
                  : _form(state),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(AuthUiState state) {
    return Form(
      key: _formKey,
      onChanged: ref.read(authControllerProvider.notifier).clearFailure,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(switch (widget.mode) {
            EmailAuthMode.signIn => 'Welcome back',
            EmailAuthMode.register => 'Create your account',
            EmailAuthMode.resetPassword => 'Forgotten your password?',
          }, style: context.texts.headlineSmall),
          AppSpacing.vSm,
          Text(
            switch (widget.mode) {
              EmailAuthMode.signIn =>
                'Sign in to sync your library across devices.',
              EmailAuthMode.register =>
                'An account keeps your documents backed up and in sync.',
              EmailAuthMode.resetPassword =>
                'Enter your email and we will send you a reset link.',
            },
            style: context.texts.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          AppSpacing.vXxl,

          if (_isRegister) ...<Widget>[
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const <String>[AutofillHints.name],
              decoration: const InputDecoration(
                labelText: 'Name (optional)',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            AppSpacing.vLg,
          ],

          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: _isReset
                ? TextInputAction.done
                : TextInputAction.next,
            autocorrect: false,
            autofillHints: const <String>[AutofillHints.email],
            validator: Validators.email,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
          ),

          if (!_isReset) ...<Widget>[
            AppSpacing.vLg,
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              textInputAction: _isRegister
                  ? TextInputAction.next
                  : TextInputAction.done,
              autofillHints: <String>[
                _isRegister
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
              ],
              validator: _isRegister
                  ? Validators.password
                  : (String? value) =>
                        Validators.required(value, field: 'Password'),
              onFieldSubmitted: (_) => _isRegister ? null : _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                ),
              ),
            ),
          ],

          if (_isRegister) ...<Widget>[
            AppSpacing.vLg,
            TextFormField(
              controller: _confirm,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              validator: (String? value) =>
                  Validators.confirmPassword(value, _password.text),
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
          ],

          if (widget.mode == EmailAuthMode.signIn)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    context.pushReplacement('/sign-in/forgot-password'),
                child: const Text('Forgot password?'),
              ),
            ),

          AppSpacing.vXxl,
          PrimaryButton(
            label: switch (widget.mode) {
              EmailAuthMode.signIn => 'Sign in',
              EmailAuthMode.register => 'Create account',
              EmailAuthMode.resetPassword => 'Send reset link',
            },
            isLoading: state.isBusy,
            onPressed: _submit,
          ),

          if (!_isReset) ...<Widget>[
            AppSpacing.vLg,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  _isRegister
                      ? 'Already have an account?'
                      : 'New to PDF Magic Studio?',
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  onPressed: () => context.pushReplacement(
                    _isRegister ? '/sign-in/email' : '/sign-in/register',
                  ),
                  child: Text(_isRegister ? 'Sign in' : 'Create one'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ResetSentPanel extends StatelessWidget {
  const _ResetSentPanel({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppSpacing.vXxl,
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.primary.withValues(alpha: 0.12),
            ),
            child: Icon(
              Icons.mark_email_read_rounded,
              size: 40,
              color: context.colors.primary,
            ),
          ),
        ),
        AppSpacing.vXxl,
        Text(
          'Check your inbox',
          style: context.texts.headlineSmall,
          textAlign: TextAlign.center,
        ),
        AppSpacing.vSm,
        Text(
          'We sent a password reset link to ${email.trim()}. It may take a '
          'minute to arrive.',
          style: context.texts.bodyMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        AppSpacing.vXxxl,
        PrimaryButton(
          label: 'Back to sign in',
          onPressed: () => context.pushReplacement('/sign-in/email'),
        ),
      ],
    );
  }
}
