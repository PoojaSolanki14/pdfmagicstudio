import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';

/// What the account is entitled to.
///
/// Deliberately a small closed enum rather than a bag of booleans. Every gate in
/// the app asks one of two questions — "may they use this tool" and "have they
/// used up today's allowance" — and both are answered from this plus the
/// counter below. A per-feature flag set would let the two drift, and the
/// drift would show up as a tool that is free on the home grid and paid at the
/// point of use.
enum EntitlementTier {
  /// No purchase. Every on-device tool works; the paid ones are gated and the
  /// free ones carry a daily ceiling.
  free('Free'),

  /// Bought. Everything is unlocked and the ceiling is lifted.
  pro('Pro');

  const EntitlementTier(this.label);

  final String label;

  bool get isPro => this == EntitlementTier.pro;
}

/// Why a gate refused.
///
/// Named rather than boolean because the three cases need three different
/// screens: a paid tool needs the paywall, a spent allowance needs "it resets
/// at midnight" and a size limit needs "split it first". Collapsing them into
/// "upgrade to Pro" would be a paywall in front of a problem upgrading does not
/// always solve.
enum EntitlementBlock {
  /// The tool itself is part of Pro.
  paidTool,

  /// Today's free operations are used up.
  dailyQuota,

  /// The file is larger than the free tier accepts.
  fileSize,

  /// More documents in one batch than the free tier accepts.
  batchSize,
}

/// How many free operations have been used today.
///
/// **Counted per calendar day, and the date is stored with the count.** Storing
/// a count alone would need a scheduled reset that never runs when the app is
/// closed; storing the date makes the reset happen by simply noticing the day
/// changed, which works whether the app was open at midnight or not.
///
/// **Local time, not UTC.** "Resets tomorrow" has to mean the user's tomorrow —
/// a quota that rolls over at 1am local because the device is east of Greenwich
/// is a bug report nobody can reproduce.
@immutable
class DailyQuota extends Equatable {
  const DailyQuota({required this.used, required this.day});

  /// A quota that has never been touched.
  const DailyQuota.untouched() : used = 0, day = null;

  /// Operations spent on [day].
  final int used;

  /// The local calendar day the count belongs to. Null when nothing has ever
  /// been counted.
  final DateTime? day;

  int get limit => AppConstants.freeDailyOperations;

  /// The count as it applies to [now] — zero once the day has turned over.
  ///
  /// Pure, so the rollover rule is testable without a clock or preferences.
  int usedAt(DateTime now) => isSameDay(day, now) ? used : 0;

  int remainingAt(DateTime now) => (limit - usedAt(now)).clamp(0, limit);

  bool isExhaustedAt(DateTime now) => remainingAt(now) <= 0;

  /// The quota after spending one operation at [now].
  DailyQuota spentAt(DateTime now) =>
      DailyQuota(used: usedAt(now) + 1, day: _dayOf(now));

  /// When the allowance comes back — the next local midnight.
  static DateTime resetsAfter(DateTime now) =>
      DateTime(now.year, now.month, now.day).add(const Duration(days: 1));

  static bool isSameDay(DateTime? a, DateTime b) =>
      a != null && a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime _dayOf(DateTime now) =>
      DateTime(now.year, now.month, now.day);

  @override
  List<Object?> get props => <Object?>[used, day];
}

/// The whole entitlement picture, as every gate in the app sees it.
@immutable
class Entitlement extends Equatable {
  const Entitlement({
    this.tier = EntitlementTier.free,
    this.quota = const DailyQuota.untouched(),
    this.expiresAt,
    this.isStoreAvailable = true,
    this.isComplimentary = false,
  });

  static const Entitlement free = Entitlement();

  final EntitlementTier tier;
  final DailyQuota quota;

  /// When a subscription lapses. Null for a lifetime unlock, and null on the
  /// free tier where there is nothing to lapse.
  final DateTime? expiresAt;

  /// False when this build cannot reach a store — no products configured, or a
  /// device without Play Services. The paywall says so rather than offering a
  /// button that fails.
  final bool isStoreAvailable;

  /// Pro granted with the account rather than bought.
  ///
  /// **Its own field rather than a value of [tier].** The store is re-read on
  /// every launch and overwrites [tier] with whatever the storefront reports, so
  /// a grant written into [tier] would be erased a second after start-up, every
  /// time. Held apart, the two coexist: the grant decides Pro while it stands,
  /// and a real purchase still decides it if the grant is ever withdrawn.
  ///
  /// Set by `EntitlementController` from the session — see the note there for
  /// who qualifies.
  final bool isComplimentary;

  /// Whether Pro is active *right now*.
  ///
  /// A lapsed subscription is not Pro, and checking the date here rather than at
  /// each call site is what stops one gate honouring an expiry the others miss.
  bool isProAt(DateTime now) {
    // A grant has no expiry to check: there is no subscription behind it, so
    // there is nothing that can lapse while the account still exists.
    if (isComplimentary) return true;

    if (!tier.isPro) return false;
    final DateTime? expiry = expiresAt;
    return expiry == null || expiry.isAfter(now);
  }

  /// What stops [isPremiumTool] running now, or null when nothing does.
  ///
  /// The single place the gate is decided. Pure and total: it takes the facts
  /// and returns a reason, touching nothing — which is what lets the paywall,
  /// the tool host and the batch runner all ask the same question and get the
  /// same answer.
  EntitlementBlock? blockFor({
    required DateTime now,
    bool isPremiumTool = false,
    int fileSizeBytes = 0,
    int batchCount = 0,
  }) {
    if (isProAt(now)) return null;

    // Checked first: a paid tool is unavailable regardless of how much
    // allowance is left, and reporting "you have used up today's operations"
    // for it would send the user back tomorrow to be refused again.
    if (isPremiumTool) return EntitlementBlock.paidTool;

    // Size and count before the counter, so a document that could never go
    // through does not also cost an operation to find that out.
    if (fileSizeBytes > AppConstants.freeMaxFileSizeBytes) {
      return EntitlementBlock.fileSize;
    }
    if (batchCount > AppConstants.freeMaxBatchFiles) {
      return EntitlementBlock.batchSize;
    }

    if (quota.isExhaustedAt(now)) return EntitlementBlock.dailyQuota;

    return null;
  }

  /// Whether a run should decrement the allowance.
  ///
  /// Pro never spends, and neither does a run that was blocked — charging for a
  /// refusal is the kind of thing that shows up in a one-star review.
  bool spendsQuotaAt(DateTime now) => !isProAt(now);

  Entitlement copyWith({
    EntitlementTier? tier,
    DailyQuota? quota,
    DateTime? expiresAt,
    bool clearExpiry = false,
    bool? isStoreAvailable,
    bool? isComplimentary,
  }) => Entitlement(
    tier: tier ?? this.tier,
    quota: quota ?? this.quota,
    expiresAt: clearExpiry ? null : (expiresAt ?? this.expiresAt),
    isStoreAvailable: isStoreAvailable ?? this.isStoreAvailable,
    isComplimentary: isComplimentary ?? this.isComplimentary,
  );

  @override
  List<Object?> get props => <Object?>[
    tier,
    quota,
    expiresAt,
    isStoreAvailable,
    isComplimentary,
  ];
}

/// The sentence a blocked gate shows.
///
/// Kept beside the enum rather than in the widgets so the wording cannot differ
/// between the tool host, the batch screen and the paywall — three places a
/// user can meet the same limit.
///
/// **Every one of these names the account as the way out**, and can, because a
/// registered session is Pro: the only person who ever reads a block is someone
/// browsing as a guest. Wording that pointed at a purchase would be asking them
/// to pay for what signing in gives away.
extension EntitlementBlockCopy on EntitlementBlock {
  String get title => switch (this) {
    EntitlementBlock.paidTool => 'This one is part of Pro',
    EntitlementBlock.dailyQuota => "That is today's free operations used",
    EntitlementBlock.fileSize => 'That document is over the free size limit',
    EntitlementBlock.batchSize =>
      'That is more documents than the free tier runs',
  };

  String message(DateTime now) => switch (this) {
    EntitlementBlock.paidTool =>
      'Pro unlocks it along with every other paid tool, and lifts the daily '
          'limit on the free ones. Pro comes with an account, free and for '
          'good — signing in is the whole of it.',
    EntitlementBlock.dailyQuota =>
      'Browsing as a guest includes ${AppConstants.freeDailyOperations} '
          'operations a day and yours come back at midnight. An account '
          'removes the limit, at no cost.',
    EntitlementBlock.fileSize =>
      'A guest session handles documents up to '
          '${AppConstants.freeMaxFileSizeBytes ~/ (1024 * 1024)} MB. Splitting '
          'this one first will get it through, or a free account removes the '
          'limit.',
    EntitlementBlock.batchSize =>
      'A guest session runs ${AppConstants.freeMaxBatchFiles} documents at a '
          'time. Running them in smaller groups works, or a free account '
          'removes the limit.',
  };

  /// True where the block is a wall until the user has an account, as opposed to
  /// one they can work around or wait out. Decides whether the sheet offers a
  /// way forward that is not signing in.
  bool get needsUpgrade => this == EntitlementBlock.paidTool;
}
