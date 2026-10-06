import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/preferences_service.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/store_purchase_repository.dart';
import '../domain/entitlement.dart';
import '../domain/purchase.dart';

final Provider<PurchaseRepository> purchaseRepositoryProvider =
    Provider<PurchaseRepository>((Ref ref) {
      final StorePurchaseRepository repository = StorePurchaseRepository(
        secureStorage: ref.watch(secureStorageServiceProvider),
      );
      // Holds a platform stream open for the life of the app; disposing here
      // rather than leaking it, as the conversion and AI clients do.
      ref.onDispose(() => unawaited(repository.dispose()));
      return repository;
    }, name: 'purchaseRepository');

/// The account's entitlement, and the daily allowance alongside it.
///
/// **Pro comes with a registered account, permanently and at no charge.** An
/// email, Google or Apple session is Pro for as long as it exists; a guest or
/// anonymous one is not. Signing up is the price, which is why every gate in the
/// app now points at the sign-in screen rather than at a purchase.
///
/// The grant is derived from the session on every build rather than persisted.
/// Nothing to write means nothing to migrate, nothing to fall out of step with
/// the account it belongs to, and nothing lost on reinstall — the next sign-in
/// re-establishes it. It also makes the grant reversible: dropping the watch
/// below restores a paid product without stranding anyone mid-subscription.
///
/// **The quota is read from preferences and written through on every spend.**
/// The date is stored with the count so the reset happens by noticing the day
/// turned over, rather than by a scheduled job that never runs while the app is
/// closed — see [DailyQuota].
///
/// **The store is re-read at start-up.** A subscription that lapsed while the
/// app was shut is noticed then, rather than trusted from local storage until
/// something downstream fails in a way the user cannot interpret. It runs even
/// for a granted session, so a user who bought Pro before the grant existed
/// still has their purchase honoured if the grant is ever taken away.
class EntitlementController extends Notifier<Entitlement> {
  @override
  Entitlement build() {
    // Watched, not read: signing in has to unlock Pro without a restart, and
    // signing out has to take it back. `canSync` is the same fact named from
    // the cloud side — an account durable enough to attach something to, which
    // is exactly what a lifetime grant needs to hang from.
    //
    // Null while the first auth event is still in flight, which reads as "not
    // registered" for that moment. Under-granting is the safe direction and it
    // corrects on the next build, the same bargain the store refresh makes.
    final bool isRegistered = ref.watch(currentUserProvider)?.canSync ?? false;

    final Entitlement initial = Entitlement(
      quota: _readQuota(),
      isComplimentary: isRegistered,
    );
    // Deferred: the store call is a platform round trip and the first frame
    // must not wait on it. Until it answers, the app behaves as free — the
    // conservative direction, and it corrects within a second.
    unawaited(_refreshFromStore());
    return initial;
  }

  PreferencesService get _prefs => ref.read(preferencesServiceProvider);

  PurchaseRepository get _store => ref.read(purchaseRepositoryProvider);

  DailyQuota _readQuota() => DailyQuota(
    used: _prefs.getInt(StorageKeys.dailyOperationCount),
    day: _prefs.getDateTime(StorageKeys.dailyOperationDate),
  );

  /// Adopts what the storefront says about [tier] and [expiresAt].
  ///
  /// Deliberately leaves `isComplimentary` alone. The store knows about
  /// purchases and nothing else, so letting it write that field would have it
  /// revoke a grant it was never told about — a registered user dropped back to
  /// the free tier a second after every launch.
  Future<void> _refreshFromStore() async {
    try {
      final Entitlement fromStore = await _store.currentEntitlement();
      state = state.copyWith(
        tier: fromStore.tier,
        expiresAt: fromStore.expiresAt,
        clearExpiry: fromStore.expiresAt == null,
        isStoreAvailable: fromStore.isStoreAvailable,
      );
    } catch (error, stackTrace) {
      // Staying on the free tier is the safe failure: it under-grants rather
      // than over-grants, and Restore is one tap away on the paywall.
      AppLogger.warn(
        'Could not read the entitlement from the store',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// What stops this run, or null when nothing does.
  ///
  /// The one question every gate asks. Takes the clock so the rollover rule is
  /// exercised by tests rather than by waiting for midnight.
  EntitlementBlock? blockFor({
    bool isPremiumTool = false,
    int fileSizeBytes = 0,
    int batchCount = 0,
    DateTime? now,
  }) => state.blockFor(
    now: now ?? DateTime.now(),
    isPremiumTool: isPremiumTool,
    fileSizeBytes: fileSizeBytes,
    batchCount: batchCount,
  );

  /// Records one free operation.
  ///
  /// Called after a run succeeds, never before. Charging for work that failed —
  /// or that the gate refused — is the kind of thing that shows up in reviews,
  /// and it is easy to get wrong by decrementing at the point of intent rather
  /// than the point of delivery.
  Future<void> spendOperation({DateTime? now}) async {
    final DateTime moment = now ?? DateTime.now();
    if (!state.spendsQuotaAt(moment)) return;

    final DailyQuota next = state.quota.spentAt(moment);
    state = state.copyWith(quota: next);

    await _prefs.setInt(StorageKeys.dailyOperationCount, next.used);
    if (next.day != null) {
      await _prefs.setDateTime(StorageKeys.dailyOperationDate, next.day!);
    }
  }

  /// Buys a plan and adopts the entitlement it grants.
  Future<PurchaseOutcome> buy(PremiumProduct product) async {
    final PurchaseOutcome outcome = await _store.buy(product);
    if (outcome is PurchaseSucceeded || outcome is PurchaseRestored) {
      await _refreshFromStore();
    }
    return outcome;
  }

  Future<PurchaseOutcome> restore() async {
    final PurchaseOutcome outcome = await _store.restore();
    if (outcome is PurchaseRestored || outcome is PurchaseSucceeded) {
      await _refreshFromStore();
    }
    return outcome;
  }

  /// Re-reads the store. For the paywall's pull-to-refresh and for app resume.
  Future<void> refresh() => _refreshFromStore();
}

final NotifierProvider<EntitlementController, Entitlement> entitlementProvider =
    NotifierProvider<EntitlementController, Entitlement>(
      EntitlementController.new,
      name: 'entitlement',
    );

/// Whether Pro is active. The narrow selector most widgets want.
final Provider<bool> isProProvider = Provider<bool>(
  (Ref ref) => ref.watch(entitlementProvider).isProAt(DateTime.now()),
  name: 'isPro',
);

/// Whether the way out of a gate is to sign up rather than to pay.
///
/// True only where there is something to sign up *to*. A build without Firebase
/// credentials falls back to `GuestAuthRepository`, which cannot register anyone
/// — offering an account there would be a button leading to a screen whose only
/// possible answer is that accounts are unavailable. Those builds keep the
/// store, which is the one case where Pro is still something to buy.
final Provider<bool> proComesWithAccountProvider = Provider<bool>(
  (Ref ref) => ref.watch(firebaseAvailableProvider),
  name: 'proComesWithAccount',
);

/// Operations left today. Zero for Pro, where the concept does not apply.
final Provider<int> remainingOperationsProvider = Provider<int>((Ref ref) {
  final Entitlement entitlement = ref.watch(entitlementProvider);
  final DateTime now = DateTime.now();
  return entitlement.isProAt(now) ? 0 : entitlement.quota.remainingAt(now);
}, name: 'remainingOperations');

/// The plans the store will sell, with local prices.
///
/// A `FutureProvider` because it is a platform round trip that can fail, and the
/// paywall has three genuinely different things to render — loading, a list, and
/// "the store is not answering".
final FutureProvider<List<PremiumOffer>> premiumOffersProvider =
    FutureProvider<List<PremiumOffer>>(
      (Ref ref) => ref.watch(purchaseRepositoryProvider).offers(),
      name: 'premiumOffers',
    );

/// What the paywall is doing right now.
@immutable
class PaywallState {
  const PaywallState({this.pending, this.isRestoring = false, this.message});

  /// The plan being bought, or null when nothing is.
  final PremiumProduct? pending;

  final bool isRestoring;

  /// The last thing worth telling the user. Cleared when they act again.
  final String? message;

  bool get isBusy => pending != null || isRestoring;

  bool isPending(PremiumProduct product) => pending == product;
}

/// Drives the paywall's buttons.
///
/// Success is not pushed into this state — the entitlement provider is the one
/// place that decides whether Pro is active, and the paywall reacts to it. That
/// is the arrangement `AuthController` has with `authStateProvider`, and for the
/// same reason: two sources of truth about whether someone has paid is one too
/// many.
class PaywallController extends Notifier<PaywallState> {
  @override
  PaywallState build() => const PaywallState();

  Future<bool> buy(PremiumProduct product) async {
    if (state.isBusy) return false;
    state = PaywallState(pending: product);

    final PurchaseOutcome outcome = await ref
        .read(entitlementProvider.notifier)
        .buy(product);

    return _adopt(outcome);
  }

  Future<bool> restore() async {
    if (state.isBusy) return false;
    state = const PaywallState(isRestoring: true);

    final PurchaseOutcome outcome = await ref
        .read(entitlementProvider.notifier)
        .restore();

    return _adopt(outcome);
  }

  bool _adopt(PurchaseOutcome outcome) {
    switch (outcome) {
      case PurchaseSucceeded():
        state = const PaywallState(message: 'Pro is active. Thank you.');
        return true;

      case PurchaseRestored():
        state = const PaywallState(message: 'Your purchase has been restored.');
        return true;

      // Backing out is exactly what the user meant to do. Saying anything
      // about it would be telling them they got something wrong.
      case PurchaseCancelled():
        state = const PaywallState();
        return false;

      case PurchaseNothingToRestore():
        state = const PaywallState(
          message:
              'No previous purchase was found on this store account. If you '
              'bought Pro with a different account — or on the other platform '
              '— sign in with that one and try again.',
        );
        return false;

      case PurchaseFailed(:final failure):
        state = PaywallState(message: failure.message);
        return false;
    }
  }
}

final NotifierProvider<PaywallController, PaywallState> paywallProvider =
    NotifierProvider<PaywallController, PaywallState>(
      PaywallController.new,
      name: 'paywall',
    );
