import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/providers/auth_providers.dart';
import '../domain/entitlement.dart';
import '../domain/purchase.dart';
import '../providers/premium_providers.dart';

/// The upgrade screen.
///
/// **Pro comes with an account, so this is a sign-up screen wherever accounts
/// exist.** The plans are shown only in a build with no account system to offer
/// instead — see `proComesWithAccountProvider`. Listing prices beside "it is
/// free if you sign in" would be asking for money for something the next
/// paragraph gives away, which is the kind of thing a store reviewer reads as
/// dark-pattern and a user reads as a trick.
///
/// **Prices come from the store, never from the app.** Currency, symbol
/// placement, tax inclusion and digit grouping all differ by storefront; a price
/// this app formats itself is a price that is wrong in somebody's country, and
/// on a paywall that is the one string that must not be.
///
/// **Restore stays, whichever way Pro is offered.** Someone who bought Pro
/// before it came free still has a purchase to recover onto a new phone, and
/// the grant does not reach a guest session — burying Restore would strand
/// exactly the people who paid earliest.
///
/// **What Pro does not do is on the screen too.** A screen that lists only
/// benefits invites someone to expect the two things it cannot give them: the
/// AI and conversion tools still need a service to be configured, and Pro does
/// not conjure one.
class PaywallScreen extends ConsumerWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Entitlement entitlement = ref.watch(entitlementProvider);
    final PaywallState paywall = ref.watch(paywallProvider);
    final bool isPro = ref.watch(isProProvider);

    ref.listen<PaywallState>(paywallProvider, (
      PaywallState? previous,
      PaywallState next,
    ) {
      final String? message = next.message;
      if (message == null || message == previous?.message) return;
      AppFeedback.info(context, message);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Magic Studio Pro'),
        actions: <Widget>[
          if (!isPro)
            TextButton(
              onPressed: paywall.isBusy
                  ? null
                  : () =>
                        unawaited(ref.read(paywallProvider.notifier).restore()),
              child: const Text('Restore'),
            ),
        ],
      ),
      body: SafeArea(
        child: isPro
            ? _AlreadyPro(entitlement: entitlement)
            : _Offer(entitlement: entitlement, paywall: paywall),
      ),
    );
  }
}

class _Offer extends ConsumerWidget {
  const _Offer({required this.entitlement, required this.paywall});

  final Entitlement entitlement;
  final PaywallState paywall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<PremiumOffer>> offers = ref.watch(
      premiumOffersProvider,
    );

    final bool comesWithAccount = ref.watch(proComesWithAccountProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Header(comesWithAccount: comesWithAccount),
              AppSpacing.vXxl,
              const _Benefits(),
              AppSpacing.vXxl,

              if (comesWithAccount)
                const _FreeWithAccount()
              else if (!entitlement.isStoreAvailable)
                const _StoreUnavailable()
              else
                offers.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xxl),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  // A store that answers with nothing is not an error state to
                  // retry forever — most often it means the products are not
                  // configured for this build yet.
                  error: (Object error, StackTrace stackTrace) =>
                      const _StoreUnavailable(),
                  data: (List<PremiumOffer> available) => available.isEmpty
                      ? const _StoreUnavailable()
                      : _Plans(offers: available, paywall: paywall),
                ),

              AppSpacing.vXxl,
              _SmallPrint(comesWithAccount: comesWithAccount),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.comesWithAccount});

  final bool comesWithAccount;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      AppSpacing.vLg,
      Container(
        width: 88,
        height: 88,
        decoration: const BoxDecoration(
          borderRadius: AppRadii.rXxl,
          gradient: LinearGradient(colors: AppColors.premiumGradient),
        ),
        child: const Icon(
          Icons.workspace_premium_rounded,
          size: 42,
          color: Colors.white,
        ),
      ),
      AppSpacing.vXl,
      Text(
        comesWithAccount ? 'Everything unlocked, free' : 'Everything unlocked',
        style: context.texts.headlineSmall,
        textAlign: TextAlign.center,
      ),
      AppSpacing.vSm,
      Text(
        comesWithAccount
            ? 'Pro comes with an account. The paid tools, no daily limit on '
                  'the free ones, and nothing to pay — now or later.'
            : 'The paid tools, and no daily limit on the free ones.',
        style: context.texts.bodyMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
        textAlign: TextAlign.center,
      ),
    ],
  );
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  @override
  Widget build(BuildContext context) {
    final int paidTools = PdfToolCatalog.all
        .where((PdfTool t) => t.isPremium)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _BenefitRow(
          icon: Icons.lock_open_rounded,
          title: '$paidTools paid tools',
          detail:
              'Redaction, watermarks, batch processing, cloud backup, and the '
              'AI tools.',
        ),
        const _BenefitRow(
          icon: Icons.all_inclusive_rounded,
          title: 'No daily limit',
          detail:
              'The free tier includes ${AppConstants.freeDailyOperations} '
              'operations a day. Pro removes the count entirely.',
        ),
        const _BenefitRow(
          icon: Icons.straighten_rounded,
          title: 'No size or batch limits',
          detail:
              'Free handles documents up to '
              '${AppConstants.freeMaxFileSizeBytes ~/ (1024 * 1024)} MB and '
              '${AppConstants.freeMaxBatchFiles} at a time. Pro lifts both.',
        ),
      ],
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 22, color: context.colors.primary),
        AppSpacing.hLg,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(title, style: context.texts.titleSmall),
              AppSpacing.vXxs,
              Text(
                detail,
                style: context.texts.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The offer, where Pro is given away with an account.
///
/// Stands where the plan cards would be, and takes the same job: it is the one
/// thing on the screen to act on.
class _FreeWithAccount extends ConsumerWidget {
  const _FreeWithAccount();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppUser? user = ref.watch(currentUserProvider);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.primary.withValues(alpha: 0.06),
        border: Border.all(color: context.colors.primary, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Pro is free with an account', style: context.texts.titleSmall),
          AppSpacing.vXxs,
          Text(
            'Sign in with Google, Apple or an email address and every paid '
            'tool unlocks for good. No trial, no card, nothing that renews and '
            'nothing that expires.',
            style: context.texts.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          AppSpacing.vLg,
          GradientButton(
            label: 'Get Pro with a free account',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () => unawaited(_startSignIn(context, ref, user)),
          ),
        ],
      ),
    );
  }

  /// Sends the user to the sign-in screen, by way of ending the session that is
  /// keeping them off it.
  ///
  /// `RedirectPolicy` sends any signed-in user home from the auth flow, and a
  /// guest counts as signed in — so the door only opens once the guest session
  /// is closed. That is asked for plainly rather than done underneath them: a
  /// button labelled "get Pro" that silently signs someone out is alarming even
  /// when nothing is lost.
  Future<void> _startSignIn(
    BuildContext context,
    WidgetRef ref,
    AppUser? user,
  ) async {
    if (user != null) {
      final bool confirmed = await AppFeedback.confirm(
        context,
        title: 'End the guest session?',
        message:
            'Creating an account starts from the sign-in screen, and this '
            'guest session has to end to get there. Everything saved on this '
            'device stays exactly where it is.',
        confirmLabel: 'Continue',
        icon: Icons.person_add_alt_1_rounded,
      );
      if (!confirmed) return;
    }

    // No navigation here: signing out moves the router, which is the one place
    // that decides where an unauthenticated user lands.
    await ref.read(authControllerProvider.notifier).signOut();
  }
}

class _Plans extends ConsumerWidget {
  const _Plans({required this.offers, required this.paywall});

  final List<PremiumOffer> offers;
  final PaywallState paywall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final PremiumOffer offer in offers) ...<Widget>[
          _PlanCard(
            offer: offer,
            isPending: paywall.isPending(offer.product),
            isEnabled: !paywall.isBusy,
            onBuy: () => unawaited(
              ref.read(paywallProvider.notifier).buy(offer.product),
            ),
          ),
          AppSpacing.vSm,
        ],
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.offer,
    required this.isPending,
    required this.isEnabled,
    required this.onBuy,
  });

  final PremiumOffer offer;
  final bool isPending;
  final bool isEnabled;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final bool highlight = offer.product.isBestValue;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: highlight
            ? context.colors.primary.withValues(alpha: 0.06)
            : context.colors.surfaceContainerLow,
        border: Border.all(
          color: highlight
              ? context.colors.primary
              : context.colors.outlineVariant,
          width: highlight ? 2 : 1,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(offer.product.label, style: context.texts.titleSmall),
                    if (highlight) ...<Widget>[
                      AppSpacing.hSm,
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.rPill,
                          color: context.colors.primary,
                        ),
                        child: Text(
                          'Best value',
                          style: context.texts.labelSmall?.copyWith(
                            color: context.colors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                AppSpacing.vXxs,
                Text(
                  offer.product.detail,
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.hLg,
          // The store's string, verbatim.
          Text(offer.price, style: context.texts.titleMedium),
          AppSpacing.hMd,
          FilledButton(
            onPressed: isEnabled ? onBuy : null,
            child: isPending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Get'),
          ),
        ],
      ),
    );
  }
}

/// Shown when the store cannot be reached or sells none of these products.
///
/// A real state rather than a spinner that never resolves: the common causes are
/// a build whose products are not configured yet and a device without Play
/// Services, and neither is fixed by waiting.
class _StoreUnavailable extends StatelessWidget {
  const _StoreUnavailable();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      borderRadius: AppRadii.rMd,
      color: context.colors.surfaceContainerLow,
      border: Border.all(color: context.colors.outlineVariant),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.storefront_outlined,
          size: 20,
          color: context.colors.onSurfaceVariant,
        ),
        AppSpacing.hMd,
        Expanded(
          child: Text(
            'Pro is not on sale from this build. The store is either '
            'unreachable on this device or has no products configured yet — '
            'nothing is wrong with your account, and every free tool keeps '
            'working.',
            style: context.texts.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

/// The things Pro does *not* do.
///
/// On this screen rather than in a help article, because these are exactly the
/// misreadings that produce a support mail: that Pro includes a conversion or AI
/// service, that a free account is a trial with a bill behind it, and that a
/// subscription is managed here.
class _SmallPrint extends StatelessWidget {
  const _SmallPrint({required this.comesWithAccount});

  final bool comesWithAccount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Text('Worth knowing', style: context.texts.titleSmall),
      AppSpacing.vSm,
      Text(
        'Pro unlocks the tools in this app. It does not include a conversion '
        'or AI service — those are supplied per build, and where one is not '
        'configured the tool says so whether you have Pro or not.\n\n'
        '${comesWithAccount ? 'Pro stays active for as long as the account '
              'does. It is not a trial, there is no card to add and no '
              'renewal — signing out returns the session to the guest limits, '
              'and signing back in returns Pro.' : 'Subscriptions renew '
              'through your store account and are cancelled there, not here. A '
              'one-off purchase never renews.'}',
        style: context.texts.bodySmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    ],
  );
}

class _AlreadyPro extends StatelessWidget {
  const _AlreadyPro({required this.entitlement});

  final Entitlement entitlement;

  @override
  Widget build(BuildContext context) => EmptyStateView(
    icon: Icons.workspace_premium_rounded,
    title: 'Pro is active',
    message: switch (entitlement) {
      // Named separately from a bought lifetime unlock, because the two answer
      // different follow-up questions: a purchaser wants to know nothing
      // renews, and someone who signed up wants to know they will not be
      // billed for what they were told was free.
      Entitlement(isComplimentary: true) =>
        'Everything is unlocked and there is no daily limit. It comes with '
            'your account — there is nothing to pay and nothing to renew.',
      Entitlement(expiresAt: null) =>
        'Everything is unlocked and there is no daily limit. Nothing renews.',
      _ =>
        'Everything is unlocked and there is no daily limit. Your subscription '
            'renews through your store account.',
    },
    accent: context.colors.primary,
    actionLabel: 'Back to the tools',
    onAction: () => context.pop(),
  );
}

/// The sheet a blocked gate shows.
///
/// One sheet for all four blocks, because the difference between them is a
/// sentence and a button — and four sheets would be four places for the wording
/// to drift. `EntitlementBlockCopy` owns the words so the tool host, the batch
/// screen and this sheet cannot disagree about the same limit.
class UpgradeSheet extends ConsumerWidget {
  const UpgradeSheet({required this.block, super.key});

  final EntitlementBlock block;

  /// Shows the sheet and returns true when the user chose to see the offer.
  static Future<bool> show(BuildContext context, EntitlementBlock block) async {
    final bool? wantsUpgrade = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => UpgradeSheet(block: block),
    );
    return wantsUpgrade ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = DateTime.now();
    final bool comesWithAccount = ref.watch(proComesWithAccountProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                borderRadius: AppRadii.rXl,
                gradient: LinearGradient(colors: AppColors.premiumGradient),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                size: 30,
                color: Colors.white,
              ),
            ),
          ),
          AppSpacing.vXl,
          Text(
            block.title,
            style: context.texts.titleLarge,
            textAlign: TextAlign.center,
          ),
          AppSpacing.vSm,
          Text(
            block.message(now),
            style: context.texts.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          AppSpacing.vXxl,
          GradientButton(
            label: comesWithAccount
                ? 'Unlock it with a free account'
                : 'See what Pro includes',
            icon: comesWithAccount
                ? Icons.person_add_alt_1_rounded
                : Icons.workspace_premium_rounded,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          AppSpacing.vSm,
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            // A limit the user can work around gets a different dismissal than
            // a wall — "not now" reads as a deferral, "OK" as an acceptance.
            child: Text(block.needsUpgrade ? 'Not now' : 'OK'),
          ),
        ],
      ),
    );
  }
}
