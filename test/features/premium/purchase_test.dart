import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/services/notification_service.dart';
import 'package:pdf_magic_studio/features/premium/domain/purchase.dart';

void main() {
  group('PremiumProduct', () {
    // A store product id is a contract: a receipt names the product it bought,
    // so renaming one after a single purchase exists orphans that purchase.
    // Pinned here so a rename is a test failure rather than a support queue.
    test('the product ids are the ones configured in the stores', () {
      expect(PremiumProduct.monthly.id, 'pms_pro_monthly');
      expect(PremiumProduct.yearly.id, 'pms_pro_yearly');
      expect(PremiumProduct.lifetime.id, 'pms_pro_lifetime');
    });

    test('the id set matches the enum exactly', () {
      expect(
        PremiumProduct.values.map((PremiumProduct p) => p.id).toSet(),
        PremiumProduct.ids,
      );
    });

    test('ids resolve back to their product', () {
      for (final PremiumProduct product in PremiumProduct.values) {
        expect(PremiumProduct.byId(product.id), product, reason: product.id);
      }
      expect(PremiumProduct.byId('pms_pro_weekly'), isNull);
      expect(PremiumProduct.byId(''), isNull);
    });

    // Two "best value" badges mean neither is.
    test('exactly one plan is marked best value', () {
      expect(
        PremiumProduct.values.where((PremiumProduct p) => p.isBestValue),
        hasLength(1),
      );
    });

    test('the one-off purchase is not a subscription', () {
      expect(PremiumProduct.lifetime.isSubscription, isFalse);
      expect(PremiumProduct.monthly.isSubscription, isTrue);
      expect(PremiumProduct.yearly.isSubscription, isTrue);
    });

    test('every plan carries a label and an explanation', () {
      for (final PremiumProduct product in PremiumProduct.values) {
        expect(product.label.trim(), isNotEmpty, reason: product.id);
        expect(product.detail.trim(), isNotEmpty, reason: product.id);
      }
    });
  });

  group('PremiumOffer', () {
    // Currency, symbol placement, tax inclusion and digit grouping all differ
    // by storefront. A price the app formats is a price that is wrong in
    // somebody's country — on a paywall, the one string that must not be.
    test('carries the store\'s formatted price verbatim', () {
      const PremiumOffer offer = PremiumOffer(
        product: PremiumProduct.yearly,
        price: '₹1,499.00',
        rawPrice: 1499,
        currencyCode: 'INR',
      );

      expect(offer.price, '₹1,499.00');
      expect(offer.rawPrice, 1499);
      expect(offer.currencyCode, 'INR');
    });
  });

  group('PurchaseOutcome', () {
    // Backing out is not a failure — the user did exactly what they meant to,
    // and an error for it would tell them they got something wrong. Nothing to
    // restore is not a failure either.
    test('cancelling and finding nothing are distinct from failing', () {
      const PurchaseOutcome cancelled = PurchaseCancelled();
      const PurchaseOutcome nothing = PurchaseNothingToRestore();

      expect(cancelled, isNot(isA<PurchaseFailed>()));
      expect(nothing, isNot(isA<PurchaseFailed>()));
      expect(cancelled, isNot(isA<PurchaseSucceeded>()));
    });

    test('a restore is distinguishable from a fresh purchase', () {
      const PurchaseOutcome restored = PurchaseRestored(
        PremiumProduct.lifetime,
      );
      expect(restored, isA<PurchaseRestored>());
      expect(restored, isNot(isA<PurchaseSucceeded>()));
    });
  });

  group('NotificationService.shouldNotify', () {
    const Duration longJob = Duration(seconds: 30);

    // A banner for something already on the user's screen is the behaviour
    // that gets an app's notifications disabled wholesale.
    test('never notifies while the app is in front of the user', () {
      expect(
        NotificationService.shouldNotify(
          isEnabled: true,
          isAppInForeground: true,
          jobDuration: longJob,
        ),
        isFalse,
      );
    });

    test('never notifies when the user has turned them off', () {
      expect(
        NotificationService.shouldNotify(
          isEnabled: false,
          isAppInForeground: false,
          jobDuration: longJob,
        ),
        isFalse,
      );
    });

    // A job that finished about as fast as the user could switch away and back
    // is not worth a banner.
    test('does not notify for a job too short to have left', () {
      expect(
        NotificationService.shouldNotify(
          isEnabled: true,
          isAppInForeground: false,
          jobDuration: const Duration(milliseconds: 400),
        ),
        isFalse,
      );
    });

    test('notifies for a long job the user walked away from', () {
      expect(
        NotificationService.shouldNotify(
          isEnabled: true,
          isAppInForeground: false,
          jobDuration: longJob,
        ),
        isTrue,
      );
    });

    // Repeat runs of one tool replace rather than stack — four compressions
    // should leave one banner, not four.
    test('a tool always maps to the same notification id', () {
      expect(
        NotificationService.idForTool('compress'),
        NotificationService.idForTool('compress'),
      );
      expect(
        NotificationService.idForTool('compress'),
        isNot(NotificationService.idForTool('merge')),
      );
    });

    test('notification ids are non-negative', () {
      for (final String toolId in <String>['compress', 'ocr', 'ai-chat']) {
        expect(
          NotificationService.idForTool(toolId),
          greaterThanOrEqualTo(0),
          reason: toolId,
        );
      }
    });
  });
}
