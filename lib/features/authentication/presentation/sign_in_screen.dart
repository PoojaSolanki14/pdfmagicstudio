import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../providers/auth_providers.dart';

/// The sign-in gateway.
///
/// "Continue as guest" is given equal weight to the account options on purpose:
/// every on-device tool works without an account, and forcing a sign-up before
/// a user can merge two PDFs is the single most common reason this category of
/// app gets uninstalled. Accounts buy sync, not access.
class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AuthUiState state = ref.watch(authControllerProvider);
    final AuthController controller = ref.read(authControllerProvider.notifier);
    final bool accountsAvailable = ref.watch(firebaseAvailableProvider);

    ref.listen<AuthUiState>(authControllerProvider, (
      AuthUiState? previous,
      AuthUiState next,
    ) {
      final Object? failure = next.failure;
      if (failure != null && failure != previous?.failure) {
        AppFeedback.failure(context, next.failure!);
      }
    });

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: AppSpacing.xxxl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const _BrandMark(),
                  AppSpacing.vXxxl,
                  Text(
                    'Welcome to ${AppConstants.appName}',
                    style: context.texts.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vSm,
                  // The account unlocks Pro, so the reason to make one belongs
                  // here rather than behind a gate the user meets later. Naming
                  // it as free, twice, is deliberate: "sign in to unlock
                  // everything" reads as a trial with a bill behind it.
                  Text(
                    accountsAvailable
                        ? 'An account is free, and unlocks every tool with no '
                              'daily limit. Or jump straight in as a guest.'
                        : 'Every on-device tool is ready to use right now.',
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXxxl,

                  if (accountsAvailable) ...<Widget>[
                    SocialSignInButton(
                      label: 'Continue with Google',
                      icon: Icons.g_mobiledata_rounded,
                      iconColor: const Color(0xFFEA4335),
                      isLoading: state.isPending(AuthAction.google),
                      onPressed: state.isBusy
                          ? null
                          : controller.signInWithGoogle,
                    ),
                    if (Platform.isIOS || Platform.isMacOS) ...<Widget>[
                      AppSpacing.vMd,
                      SocialSignInButton(
                        label: 'Continue with Apple',
                        icon: Icons.apple_rounded,
                        isLoading: state.isPending(AuthAction.apple),
                        onPressed: state.isBusy
                            ? null
                            : controller.signInWithApple,
                      ),
                    ],
                    AppSpacing.vMd,
                    SecondaryButton(
                      label: 'Continue with email',
                      icon: Icons.mail_outline_rounded,
                      onPressed: state.isBusy
                          ? null
                          : () => context.goNamed(AppRoutes.emailSignInName),
                    ),
                    AppSpacing.vXxl,
                    const _OrDivider(),
                    AppSpacing.vXxl,
                  ],

                  PrimaryButton(
                    label: 'Continue as guest',
                    icon: Icons.arrow_forward_rounded,
                    isLoading: state.isPending(AuthAction.anonymous),
                    onPressed: state.isBusy ? null : controller.continueAsGuest,
                  ),
                  AppSpacing.vLg,
                  Text(
                    accountsAvailable
                        ? 'Guest mode keeps everything on this device, with a '
                              'daily limit and the paid tools locked. You can '
                              'sign in later without losing anything.'
                        : 'Guest mode keeps everything on this device. You can '
                              'sign in later without losing anything.',
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXxxl,
                  const _LegalFootnote(),
                ],
              ),
            ),
          ),
        ).animate().fadeIn(duration: AppMotion.normal),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 80,
        height: 80,
        decoration: const BoxDecoration(
          borderRadius: AppRadii.rXl,
          gradient: LinearGradient(
            colors: AppColors.brandGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const Icon(
          Icons.picture_as_pdf_rounded,
          size: 40,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            'or',
            style: context.texts.labelMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class _LegalFootnote extends StatelessWidget {
  const _LegalFootnote();

  @override
  Widget build(BuildContext context) {
    return Text(
      'By continuing you agree to our Terms of Service and Privacy Policy.',
      style: context.texts.bodySmall?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
      textAlign: TextAlign.center,
    );
  }
}
