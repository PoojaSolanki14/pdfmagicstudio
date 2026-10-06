import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/error/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/secure_storage_service.dart';
import '../domain/entitlement.dart';
import '../domain/purchase.dart';

/// [PurchaseRepository] over Google Play Billing and StoreKit.
///
/// **The purchase stream is the source of truth, not the `buy` call.** Both
/// stores return from `buyNonConsumable` the moment the sheet opens, and deliver
/// the outcome asynchronously — minutes later for a pending payment method, or
/// on a completely different app launch if the process was killed while the
/// sheet was up. So every result arrives through [InAppPurchase.purchaseStream]
/// and `buy` waits on it. Treating the `buy` future as the answer is the classic
/// way an app takes someone's money and does not unlock.
///
/// **Every purchase is completed, including failed ones.** An uncompleted
/// purchase is redelivered on every launch forever on iOS, and refunded after
/// three days on Android. `completePurchase` is what tells the store the app has
/// delivered, and it is called on the error path too — the transaction is
/// finished either way; only the entitlement differs.
///
/// **Verification is on-device, and that is a stated limit.** There is no server
/// to validate a receipt against, so a rooted phone can defeat this. What that
/// unlocks is tools that already run locally; the capabilities that cost money
/// per use are gated by their own backends, which do not trust this client.
class StorePurchaseRepository implements PurchaseRepository {
  // Named parameters cannot begin with an underscore, so the initializing
  // formal this lint asks for is not expressible here.
  // ignore_for_file: prefer_initializing_formals
  StorePurchaseRepository({
    required SecureStorageService secureStorage,
    InAppPurchase? store,
  }) : _secureStorage = secureStorage,
       _store = store ?? InAppPurchase.instance {
    _subscription = _store.purchaseStream.listen(
      _onPurchases,
      onError: (Object error, StackTrace stackTrace) => AppLogger.warn(
        'Purchase stream error',
        error: error,
        stackTrace: stackTrace,
      ),
    );
  }

  final SecureStorageService _secureStorage;
  final InAppPurchase _store;

  /// Cancelled in [dispose]; the lint cannot see across that boundary.
  // ignore: cancel_subscriptions
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  /// Completed by the stream when a `buy` or `restore` resolves.
  Completer<PurchaseOutcome>? _pending;

  /// The product a purchase is currently being awaited for.
  PremiumProduct? _awaiting;

  /// How long to wait for the store to answer before giving up on *this*
  /// attempt.
  ///
  /// The purchase itself is not cancelled — it may well complete, and the stream
  /// listener will still record it. What this bounds is how long a user watches
  /// a spinner before being told plainly that the store has not answered.
  static const Duration purchaseTimeout = Duration(minutes: 3);

  /// Shorter: restore is a query, not a payment, and a store that has not
  /// answered in twenty seconds is not going to.
  static const Duration restoreTimeout = Duration(seconds: 20);

  @override
  Future<bool> get isAvailable async {
    try {
      return await _store.isAvailable();
    } catch (error, stackTrace) {
      // A device with no Play Services, or a platform with no billing. Not an
      // error to report — the paywall renders its unavailable state.
      AppLogger.debug('Store unavailable', data: '$error\n$stackTrace');
      return false;
    }
  }

  @override
  Future<List<PremiumOffer>> offers() async {
    try {
      final ProductDetailsResponse response = await _store.queryProductDetails(
        PremiumProduct.ids,
      );

      if (response.error != null) {
        AppLogger.warn(
          'Product query failed: ${response.error!.code} '
          '${response.error!.message}',
        );
      }

      // A product this build knows about but the store will not sell is
      // omitted, not shown at a guessed price. An unbuyable row on a paywall is
      // worse than a shorter list.
      if (response.notFoundIDs.isNotEmpty) {
        AppLogger.warn(
          'Products missing from the store: ${response.notFoundIDs.join(', ')}',
        );
      }

      final List<PremiumOffer> offers =
          <PremiumOffer>[
            for (final ProductDetails details in response.productDetails)
              if (PremiumProduct.byId(details.id)
                  case final PremiumProduct product)
                PremiumOffer(
                  product: product,
                  // The store's own formatted string. Currency, symbol placement,
                  // tax inclusion and digit grouping all differ by storefront, and
                  // a price this app formats is a price that is wrong in somebody's
                  // country.
                  price: details.price,
                  rawPrice: details.rawPrice,
                  currencyCode: details.currencyCode,
                ),
          ]..sort(
            (PremiumOffer a, PremiumOffer b) =>
                a.product.index.compareTo(b.product.index),
          );

      return offers;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not read store products',
        error: error,
        stackTrace: stackTrace,
      );
      return const <PremiumOffer>[];
    }
  }

  @override
  Future<PurchaseOutcome> buy(PremiumProduct product) async {
    if (_pending != null) {
      return const PurchaseFailed(
        ValidationFailure(
          message: 'A purchase is already in progress.',
          code: 'purchase_in_flight',
        ),
      );
    }

    final ProductDetails? details = await _detailsFor(product);
    if (details == null) {
      return const PurchaseFailed(
        ValidationFailure(
          message:
              'That plan is not available from the store right now. It may not '
              'be offered in your country yet.',
          code: 'purchase_product_missing',
        ),
      );
    }

    final Completer<PurchaseOutcome> completer = Completer<PurchaseOutcome>();
    _pending = completer;
    _awaiting = product;

    try {
      // Non-consumable for all three. A subscription is bought this way too in
      // this plugin — `buyConsumable` is for things that can be bought again,
      // and buying Pro twice is not a thing that should be possible.
      await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: details),
      );

      return await completer.future.timeout(
        purchaseTimeout,
        onTimeout: () => const PurchaseFailed(
          NetworkFailure(
            message:
                'The store has not confirmed the purchase yet. If it went '
                'through you will not be charged twice — reopen this screen or '
                'use Restore in a moment.',
            code: 'purchase_timeout',
          ),
        ),
      );
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Purchase of ${product.id} failed',
        error: error,
        stackTrace: stackTrace,
      );
      return PurchaseFailed(
        UnknownFailure(
          message: 'The purchase could not be started.',
          code: 'purchase_start_failed',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      _pending = null;
      _awaiting = null;
    }
  }

  @override
  Future<PurchaseOutcome> restore() async {
    if (_pending != null) {
      return const PurchaseFailed(
        ValidationFailure(
          message: 'A purchase is already in progress.',
          code: 'purchase_in_flight',
        ),
      );
    }

    final Completer<PurchaseOutcome> completer = Completer<PurchaseOutcome>();
    _pending = completer;

    try {
      await _store.restorePurchases();

      // Nothing to restore is a valid answer, not a failure. The stream simply
      // never fires, so the timeout *is* the answer here rather than an error.
      return await completer.future.timeout(
        restoreTimeout,
        onTimeout: () => const PurchaseNothingToRestore(),
      );
    } catch (error, stackTrace) {
      AppLogger.warn('Restore failed', error: error, stackTrace: stackTrace);
      return PurchaseFailed(
        UnknownFailure(
          message: 'Purchases could not be restored.',
          code: 'restore_failed',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      _pending = null;
    }
  }

  @override
  Future<Entitlement> currentEntitlement() async {
    final bool available = await isAvailable;
    final String? receipt = await _readReceipt();

    return Entitlement(
      tier: receipt == null ? EntitlementTier.free : EntitlementTier.pro,
      isStoreAvailable: available,
    );
  }

  @override
  Future<void> dispose() async {
    final StreamSubscription<List<PurchaseDetails>>? subscription =
        _subscription;
    _subscription = null;
    await subscription?.cancel();
  }

  // ---------------------------------------------------------------------------
  // Stream handling
  // ---------------------------------------------------------------------------

  /// Every purchase outcome arrives here, including ones this app did not just
  /// ask for — a purchase completed on another device, or one that resolved
  /// after the process was killed mid-sheet.
  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final PurchaseDetails purchase in purchases) {
      // Still in flight. Reported so a paywall can say "waiting for the store"
      // rather than looking hung, and deliberately not completed — a pending
      // purchase is not a purchase.
      if (purchase.status == PurchaseStatus.pending) continue;

      final PremiumProduct? product = PremiumProduct.byId(purchase.productID);

      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (product != null) await _grant(product);
          _resolve(
            purchase.status == PurchaseStatus.restored
                ? PurchaseRestored(
                    product ?? _awaiting ?? PremiumProduct.yearly,
                  )
                : PurchaseSucceeded(
                    product ?? _awaiting ?? PremiumProduct.yearly,
                  ),
          );

        case PurchaseStatus.canceled:
          _resolve(const PurchaseCancelled());

        case PurchaseStatus.error:
          AppLogger.warn(
            'Purchase error: ${purchase.error?.code} '
            '${purchase.error?.message}',
          );
          _resolve(
            PurchaseFailed(
              UnknownFailure(
                message: _messageFor(purchase.error),
                code: 'purchase_${purchase.error?.code ?? 'failed'}',
              ),
            ),
          );

        case PurchaseStatus.pending:
          continue;
      }

      // Always, on every terminal status. An uncompleted purchase is
      // redelivered on every launch forever on iOS and auto-refunded after
      // three days on Android — including the failed ones, where the
      // transaction still needs finishing even though nothing is granted.
      if (purchase.pendingCompletePurchase) {
        try {
          await _store.completePurchase(purchase);
        } catch (error) {
          AppLogger.warn('Could not complete purchase: $error');
        }
      }
    }
  }

  void _resolve(PurchaseOutcome outcome) {
    final Completer<PurchaseOutcome>? pending = _pending;
    if (pending == null || pending.isCompleted) return;
    pending.complete(outcome);
  }

  /// Records the entitlement locally.
  ///
  /// Secure storage rather than preferences: it is not a secret worth much, but
  /// it is the one value a user has an incentive to edit, and plain preferences
  /// are a text file on a rooted device.
  Future<void> _grant(PremiumProduct product) async {
    try {
      await _secureStorage.write(_receiptKey, product.id);
    } catch (error) {
      // The purchase is real and the store will report it again on the next
      // launch. Failing the purchase over a failed cache write would be the
      // wrong answer to the thing the user actually cares about.
      AppLogger.warn('Could not persist the entitlement: $error');
    }
  }

  Future<String?> _readReceipt() async {
    try {
      return await _secureStorage.read(_receiptKey);
    } catch (error) {
      AppLogger.debug('Could not read the stored entitlement', data: error);
      return null;
    }
  }

  Future<ProductDetails?> _detailsFor(PremiumProduct product) async {
    final ProductDetailsResponse response = await _store.queryProductDetails(
      <String>{product.id},
    );
    return response.productDetails.isEmpty
        ? null
        : response.productDetails.first;
  }

  /// What to show for a store error.
  ///
  /// The store's own message is usually a developer string — "BillingResponse
  /// 6", "SKErrorDomain 2" — so it is logged and not shown. The user gets one
  /// honest sentence instead.
  static String _messageFor(IAPError? error) {
    if (error?.code == 'storekit_duplicate_product_object') {
      return 'That purchase is already being processed.';
    }
    return 'The store could not complete that purchase. You have not been '
        'charged.';
  }

  static const String _receiptKey = StorageKeys.premiumReceipt;
}
