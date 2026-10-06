import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/constants/app_constants.dart';
import 'package:pdf_magic_studio/features/premium/domain/entitlement.dart';

/// The gate every paid surface in the app asks.
///
/// Pure and total by design — facts in, a reason out — so the rules that decide
/// whether someone can use what they paid for are exercisable without a store,
/// a clock, or a device. Getting one of these wrong either takes money for
/// nothing or gives the product away.
void main() {
  final DateTime monday = DateTime(2026, 8, 3, 14);
  final DateTime tuesday = DateTime(2026, 8, 4, 9);

  Entitlement freeWith(int used, {DateTime? on}) => Entitlement(
    quota: DailyQuota(used: used, day: on ?? monday),
  );

  group('DailyQuota rollover', () {
    // The reset happens by noticing the day turned over, not by a scheduled
    // job — which would never run while the app was closed.
    test('a count from yesterday does not apply today', () {
      final DailyQuota spent = DailyQuota(
        used: AppConstants.freeDailyOperations,
        day: monday,
      );

      expect(spent.usedAt(monday), AppConstants.freeDailyOperations);
      expect(spent.isExhaustedAt(monday), isTrue);

      expect(spent.usedAt(tuesday), 0);
      expect(spent.isExhaustedAt(tuesday), isFalse);
      expect(spent.remainingAt(tuesday), AppConstants.freeDailyOperations);
    });

    test('a quota never touched is full', () {
      const DailyQuota fresh = DailyQuota.untouched();
      expect(fresh.usedAt(monday), 0);
      expect(fresh.remainingAt(monday), AppConstants.freeDailyOperations);
    });

    test('spending increments within the day and resets across it', () {
      const DailyQuota fresh = DailyQuota.untouched();

      final DailyQuota once = fresh.spentAt(monday);
      expect(once.usedAt(monday), 1);

      final DailyQuota twice = once.spentAt(monday);
      expect(twice.usedAt(monday), 2);

      // Spending on a new day starts that day's count at one, not at three.
      final DailyQuota nextDay = twice.spentAt(tuesday);
      expect(nextDay.usedAt(tuesday), 1);
    });

    test('remaining never goes negative', () {
      final DailyQuota over = DailyQuota(
        used: AppConstants.freeDailyOperations + 10,
        day: monday,
      );
      expect(over.remainingAt(monday), 0);
    });

    // "Resets tomorrow" has to mean the user's tomorrow. A quota rolling over
    // at 1am local because the device is east of Greenwich is a bug report
    // nobody can reproduce.
    test('the day boundary is local midnight', () {
      final DateTime lateMonday = DateTime(2026, 8, 3, 23, 59);
      final DateTime earlyTuesday = DateTime(2026, 8, 4, 0, 1);

      expect(DailyQuota.isSameDay(monday, lateMonday), isTrue);
      expect(DailyQuota.isSameDay(monday, earlyTuesday), isFalse);
      expect(DailyQuota.resetsAfter(lateMonday), DateTime(2026, 8, 4));
    });
  });

  group('Pro', () {
    test('a lifetime unlock never lapses', () {
      const Entitlement lifetime = Entitlement(tier: EntitlementTier.pro);
      expect(lifetime.isProAt(monday), isTrue);
      expect(lifetime.isProAt(DateTime(2099)), isTrue);
    });

    // Checked in one place rather than at each call site, so one gate cannot
    // honour an expiry the others miss.
    test('a lapsed subscription is not Pro', () {
      final Entitlement lapsed = Entitlement(
        tier: EntitlementTier.pro,
        expiresAt: monday.subtract(const Duration(days: 1)),
      );
      expect(lapsed.isProAt(monday), isFalse);
    });

    test('a live subscription is Pro', () {
      final Entitlement live = Entitlement(
        tier: EntitlementTier.pro,
        expiresAt: monday.add(const Duration(days: 30)),
      );
      expect(live.isProAt(monday), isTrue);
    });

    test('Pro passes every gate regardless of usage', () {
      final Entitlement pro = Entitlement(
        tier: EntitlementTier.pro,
        quota: DailyQuota(used: 999, day: monday),
      );

      expect(
        pro.blockFor(
          now: monday,
          isPremiumTool: true,
          fileSizeBytes: 1 << 30,
          batchCount: 500,
        ),
        isNull,
      );
    });

    test('Pro never spends the allowance', () {
      const Entitlement pro = Entitlement(tier: EntitlementTier.pro);
      expect(pro.spendsQuotaAt(monday), isFalse);
      expect(Entitlement.free.spendsQuotaAt(monday), isTrue);
    });
  });

  /// Pro given with a registered account rather than bought.
  ///
  /// The grant is a second, independent route to Pro, and the tests that matter
  /// are the ones about the two not interfering: a grant must survive the store
  /// reporting no purchase, and revoking it must not take a real purchase with
  /// it. Getting either wrong is silent — the app keeps working, for the wrong
  /// set of people.
  group('the account grant', () {
    const Entitlement granted = Entitlement(isComplimentary: true);

    test('a grant is Pro, and does not lapse', () {
      expect(granted.isProAt(monday), isTrue);
      expect(granted.isProAt(DateTime(2099)), isTrue);
    });

    // The store is re-read on every launch and reports `free` for someone who
    // never bought anything. If that answer could clear the grant, every
    // registered user would drop to the free tier a second after start-up.
    test('a grant stands while the store reports no purchase', () {
      const Entitlement afterStoreSaidFree = Entitlement(
        isComplimentary: true,
      );
      expect(afterStoreSaidFree.tier, EntitlementTier.free);
      expect(afterStoreSaidFree.isProAt(monday), isTrue);
    });

    test('a grant passes every gate regardless of usage', () {
      final Entitlement heavy = granted.copyWith(
        quota: DailyQuota(used: 999, day: monday),
      );

      expect(
        heavy.blockFor(
          now: monday,
          isPremiumTool: true,
          fileSizeBytes: 1 << 30,
          batchCount: 500,
        ),
        isNull,
      );
      expect(heavy.spendsQuotaAt(monday), isFalse);
    });

    // Signing out has to return the session to the guest limits — otherwise the
    // grant outlives the account it was attached to, on a shared device.
    test('withdrawing the grant returns the free-tier limits', () {
      final Entitlement signedOut = granted
          .copyWith(quota: DailyQuota(used: 999, day: monday))
          .copyWith(isComplimentary: false);

      expect(signedOut.isProAt(monday), isFalse);
      expect(
        signedOut.blockFor(now: monday, isPremiumTool: true),
        EntitlementBlock.paidTool,
      );
    });

    // Someone who bought Pro before it came free keeps it when the grant goes.
    // The two live in separate fields precisely so this holds.
    test('withdrawing the grant leaves a purchase intact', () {
      const Entitlement boughtAndGranted = Entitlement(
        tier: EntitlementTier.pro,
        isComplimentary: true,
      );

      expect(
        boughtAndGranted.copyWith(isComplimentary: false).isProAt(monday),
        isTrue,
      );
    });

    test('a lapsed subscription is not rescued by an absent grant', () {
      final Entitlement lapsed = Entitlement(
        tier: EntitlementTier.pro,
        expiresAt: monday.subtract(const Duration(days: 1)),
      );
      expect(lapsed.isProAt(monday), isFalse);
    });

    // Two entitlements that differ only in how Pro was obtained are not the
    // same value — the paywall renders a different sentence for each, and
    // Equatable is what decides whether it rebuilds to show it.
    test('the grant is part of the value', () {
      expect(granted, isNot(Entitlement.free));
    });
  });

  group('blockFor precedence', () {
    // A paid tool is unavailable however much allowance is left. Reporting the
    // quota for it would send the user back tomorrow to be refused again.
    test('a paid tool outranks a spent allowance', () {
      final Entitlement spent = freeWith(AppConstants.freeDailyOperations);

      expect(
        spent.blockFor(now: monday, isPremiumTool: true),
        EntitlementBlock.paidTool,
      );
    });

    // A document that could never go through should not also cost an operation
    // to discover that.
    test('size and batch limits are checked before the counter', () {
      final Entitlement spent = freeWith(AppConstants.freeDailyOperations);

      expect(
        spent.blockFor(
          now: monday,
          fileSizeBytes: AppConstants.freeMaxFileSizeBytes + 1,
        ),
        EntitlementBlock.fileSize,
      );
      expect(
        spent.blockFor(
          now: monday,
          batchCount: AppConstants.freeMaxBatchFiles + 1,
        ),
        EntitlementBlock.batchSize,
      );
    });

    test('a spent allowance blocks an otherwise fine run', () {
      expect(
        freeWith(AppConstants.freeDailyOperations).blockFor(now: monday),
        EntitlementBlock.dailyQuota,
      );
    });

    test('nothing blocks a free run within every limit', () {
      expect(freeWith(0).blockFor(now: monday), isNull);
      expect(
        freeWith(0).blockFor(
          now: monday,
          fileSizeBytes: AppConstants.freeMaxFileSizeBytes,
          batchCount: AppConstants.freeMaxBatchFiles,
        ),
        isNull,
        reason: 'the limits are inclusive',
      );
    });

    test('yesterday\'s exhausted quota does not block today', () {
      final Entitlement spentYesterday = freeWith(
        AppConstants.freeDailyOperations,
      );
      expect(spentYesterday.blockFor(now: tuesday), isNull);
    });
  });

  group('block copy', () {
    // Three cases needing three screens. Collapsing them into "upgrade to Pro"
    // would put a paywall in front of a problem upgrading does not always
    // solve.
    test('every block states a title and a way forward', () {
      for (final EntitlementBlock block in EntitlementBlock.values) {
        expect(block.title.trim(), isNotEmpty, reason: block.name);
        expect(block.message(monday).trim(), isNotEmpty, reason: block.name);
      }
    });

    test('only a paid tool is a wall the user cannot work around', () {
      expect(EntitlementBlock.paidTool.needsUpgrade, isTrue);
      expect(EntitlementBlock.dailyQuota.needsUpgrade, isFalse);
      expect(EntitlementBlock.fileSize.needsUpgrade, isFalse);
      expect(EntitlementBlock.batchSize.needsUpgrade, isFalse);
    });

    // Only a guest can reach a block now, so every one of them can name the
    // account as the way out — and must, or the app is asking for money for
    // something signing in gives away.
    test('no block asks the user to pay', () {
      for (final EntitlementBlock block in EntitlementBlock.values) {
        expect(
          block.message(monday).toLowerCase(),
          contains('account'),
          reason: block.name,
        );
      }
    });

    // The workaround has to be in the words, or "not now" is the only option a
    // user who cannot pay has.
    test('the workaround blocks name what to do instead', () {
      expect(
        EntitlementBlock.fileSize.message(monday).toLowerCase(),
        contains('splitting'),
      );
      expect(
        EntitlementBlock.batchSize.message(monday).toLowerCase(),
        contains('smaller groups'),
      );
      expect(
        EntitlementBlock.dailyQuota.message(monday).toLowerCase(),
        contains('midnight'),
      );
    });
  });
}
