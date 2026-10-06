import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import 'backup.dart';

/// Where a backup pass has got to.
enum BackupPhase {
  /// Nothing has been asked for yet.
  idle,

  /// Reading the library and the remote manifest to work out what would move.
  planning,

  /// A plan is on screen and the user has not committed to it.
  ready,

  /// Moving files.
  running,

  /// Everything in the plan has been attempted.
  finished,
}

/// One document that a pass could not move, kept for the report.
///
/// A count is not enough. "Three failed" tells a user they have lost something
/// without telling them what, and the file that failed is usually the one they
/// care most about.
@immutable
class BackupFailureNote extends Equatable {
  const BackupFailureNote({required this.fileName, required this.failure});

  final String fileName;
  final Failure failure;

  @override
  List<Object?> get props => <Object?>[fileName, failure];
}

/// The whole state of the backup screen.
///
/// Modelled as one immutable value rather than six flags, for the same reason
/// `BatchRun` is: a screen that shows a plan, a progress bar and a report is
/// really showing one thing in three states, and letting those states be set
/// independently is how a UI ends up showing a progress bar over a finished
/// report.
@immutable
class BackupRun extends Equatable {
  const BackupRun({
    this.phase = BackupPhase.idle,
    this.direction = BackupDirection.both,
    this.plan = BackupPlan.empty,
    this.summary = const BackupSummary(),
    this.quota = BackupQuota.unknown,
    this.failures = const <BackupFailureNote>[],
    this.completedTasks = 0,
    this.activeLabel,
    this.activeFraction = 0,
    this.failure,
    this.isStopping = false,
    this.lastRunAt,
  });

  static const BackupRun idle = BackupRun();

  final BackupPhase phase;
  final BackupDirection direction;

  /// What the pass has decided to do, worked out before any of it happens.
  final BackupPlan plan;

  /// What it actually did. Counted as it goes, never inferred from [plan].
  final BackupSummary summary;

  final BackupQuota quota;

  final List<BackupFailureNote> failures;

  /// Tasks attempted so far, successful or not.
  final int completedTasks;

  final String? activeLabel;

  /// 0–1 within the document currently moving. Negative means the transfer
  /// reports no size, which is an indeterminate bar rather than a stuck one.
  final double activeFraction;

  /// A failure that stopped the pass as a whole — no manifest, no account —
  /// rather than one that cost a single document.
  final Failure? failure;

  final bool isStopping;

  final DateTime? lastRunAt;

  bool get isBusy =>
      phase == BackupPhase.planning || phase == BackupPhase.running;

  bool get isRunning => phase == BackupPhase.running;

  bool get hasPlan =>
      phase == BackupPhase.ready ||
      phase == BackupPhase.running ||
      phase == BackupPhase.finished;

  bool get hasFinished => phase == BackupPhase.finished;

  int get totalTasks => plan.work.length;

  /// Overall progress across the pass: whole documents done, plus how far into
  /// the current one. Counting documents alone makes a bar that sits still for
  /// ninety seconds on a large file.
  double get fraction {
    if (totalTasks == 0) return 0;
    final double within = activeFraction < 0
        ? 0
        : activeFraction.clamp(0.0, 1.0);
    final double done = (completedTasks + within) / totalTasks;
    return done.clamp(0.0, 1.0);
  }

  /// The line under the progress bar.
  String describeProgress() {
    if (isStopping) {
      return 'Stopping after this document — an interrupted upload would leave '
          'a file that is neither here nor there';
    }
    if (totalTasks == 0) return 'Nothing to do';
    return activeLabel ?? 'Document ${completedTasks + 1} of $totalTasks';
  }

  BackupRun copyWith({
    BackupPhase? phase,
    BackupDirection? direction,
    BackupPlan? plan,
    BackupSummary? summary,
    BackupQuota? quota,
    List<BackupFailureNote>? failures,
    int? completedTasks,
    String? activeLabel,
    bool clearActiveLabel = false,
    double? activeFraction,
    Failure? failure,
    bool clearFailure = false,
    bool? isStopping,
    DateTime? lastRunAt,
  }) => BackupRun(
    phase: phase ?? this.phase,
    direction: direction ?? this.direction,
    plan: plan ?? this.plan,
    summary: summary ?? this.summary,
    quota: quota ?? this.quota,
    failures: failures ?? this.failures,
    completedTasks: completedTasks ?? this.completedTasks,
    activeLabel: clearActiveLabel ? null : (activeLabel ?? this.activeLabel),
    activeFraction: activeFraction ?? this.activeFraction,
    failure: clearFailure ? null : (failure ?? this.failure),
    isStopping: isStopping ?? this.isStopping,
    lastRunAt: lastRunAt ?? this.lastRunAt,
  );

  @override
  List<Object?> get props => <Object?>[
    phase,
    direction,
    plan,
    summary,
    quota,
    failures,
    completedTasks,
    activeLabel,
    activeFraction,
    failure,
    isStopping,
    lastRunAt,
  ];
}
