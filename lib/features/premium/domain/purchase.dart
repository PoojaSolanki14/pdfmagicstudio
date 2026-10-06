import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import 'entitlement.dart';

/// What Pro is sold as.
///
/// Three products, and the identifiers are contracts: they are configured in
/// Play Console and App Store Connect and can never be renamed after a single
/// purchase exists, because a receipt names the product it bought.
enum PremiumProduct {
  monthly(
    id: 'pms_pro_monthly',
    label: 'Monthly',
    detail: 'Cancel any time',
    isSubscription: true,
  ),
  yearly(
    id: 'pms_pro_yearly',
    label: 'Yearly',
    detail: 'Two months cheaper than paying monthly',
    isSubscription: true,
    isBestValue: true,
  ),
  lifetime(
    id: 'pms_pro_lifetime',
    label: 'One-off',
    detail: 'Buy once, keep it — no subscription',
    isSubscription: false,
  );

  const PremiumProduct({
    required this.id,
    required this.label,
    required this.detail,
    required this.isSubscription,
    this.isBestValue = false,
  });

  /// Store product identifier. **Never rename after release.**
  final String id;

  final String label;
  final String detail;
  final bool isSubscription;

  /// Marked on the paywall. Exactly one, or the badge means nothing.
  final bool isBestValue;

  static const Set<String> ids = <String>{
    'pms_pro_monthly',
    'pms_pro_yearly',
    'pms_pro_lifetime',
  };

  static PremiumProduct? byId(String id) {
    for (final PremiumProduct product in PremiumProduct.values) {
      if (product.id == id) return product;
    }
    return null;
  }
}

/// One product as the store describes it.
///
/// The price is the store's string, never one the app formats. Currency,
/// symbol placement, tax inclusion and digit grouping all differ by
/// storefront, and a price the app renders itself is a price that is wrong in
/// somebody's country — which for a paywall is the one string that must not be.
@immutable
class PremiumOffer extends Equatable {
  const PremiumOffer({
    required this.product,
    required this.price,
    this.rawPrice = 0,
    this.currencyCode = '',
  });

  final PremiumProduct product;

  /// Formatted by the store, shown verbatim.
  final String price;

  /// Numeric price, for comparing plans rather than for display.
  final double rawPrice;

  final String currencyCode;

  @override
  List<Object?> get props => <Object?>[product, price, rawPrice, currencyCode];
}

/// How a purchase attempt ended.
sealed class PurchaseOutcome {
  const PurchaseOutcome();
}

/// Bought, and the entitlement is now active.
final class PurchaseSucceeded extends PurchaseOutcome {
  const PurchaseSucceeded(this.product);

  final PremiumProduct product;
}

/// A previous purchase was found and restored.
final class PurchaseRestored extends PurchaseOutcome {
  const PurchaseRestored(this.product);

  final PremiumProduct product;
}

/// The user backed out.
///
/// A distinct outcome rather than a failure: they did exactly what they meant
/// to, and an error snackbar for it would be telling them they got something
/// wrong. The paywall stays open and says nothing.
final class PurchaseCancelled extends PurchaseOutcome {
  const PurchaseCancelled();
}

/// The store refused or something broke.
final class PurchaseFailed extends PurchaseOutcome {
  const PurchaseFailed(this.failure);

  final Failure failure;
}

/// Restore found nothing to restore.
///
/// Not a failure either — "you have not bought this on this account" is a valid
/// answer to "restore my purchase", and the common causes are a different store
/// account or a different platform, which the message names.
final class PurchaseNothingToRestore extends PurchaseOutcome {
  const PurchaseNothingToRestore();
}

/// Buying and restoring Pro.
///
/// **The app holds no server.** Receipts are verified by the platform and read
/// on-device, which a rooted phone can defeat. That is an accepted limit rather
/// than an oversight: what a defeated check unlocks is tools that already run
/// locally, so the loss is a licence rather than a service. The capabilities
/// that cost real money per use — the conversion service, the AI gateway, cloud
/// backup — are gated by their own backends, which do not trust this client.
abstract interface class PurchaseRepository {
  /// False when this build cannot reach a store: no products configured, a
  /// device without Play Services, or a platform with no billing. Checked
  /// before the paywall offers anything.
  Future<bool> get isAvailable;

  /// The products the store will actually sell, with their local prices.
  ///
  /// A product configured in the app but missing from the store is omitted
  /// rather than shown at a guessed price — an unbuyable row on a paywall is
  /// worse than a shorter list.
  Future<List<PremiumOffer>> offers();

  /// Opens the platform purchase sheet.
  Future<PurchaseOutcome> buy(PremiumProduct product);

  /// Re-reads past purchases for the signed-in store account.
  ///
  /// Required by both stores, and the thing users reach for after reinstalling
  /// or changing phone.
  Future<PurchaseOutcome> restore();

  /// The entitlement implied by whatever the store currently reports.
  ///
  /// Read at start-up so a subscription that lapsed while the app was closed is
  /// noticed, rather than trusted from local storage until something fails.
  Future<Entitlement> currentEntitlement();

  /// Releases store listeners.
  Future<void> dispose();
}
