import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/features/cloud/domain/backup.dart';
import 'package:pdf_magic_studio/features/cloud/domain/backup_run.dart';
import 'package:pdf_magic_studio/features/files/domain/library_file.dart';

BackupTask uploadTask(String name) {
  final DateTime now = DateTime(2026, 6, 1);
  return BackupTask(
    action: BackupAction.upload,
    contentHash: name,
    fileName: name,
    sizeBytes: 1000,
    metadata: const BackupMetadata(),
    local: LibraryFile(
      id: 1,
      path: '/documents/$name',
      fileName: name,
      extension: 'pdf',
      sizeBytes: 1000,
      addedAt: now,
      lastOpenedAt: now,
      quickHash: name,
    ),
  );
}

BackupRun runWith(int taskCount) => BackupRun(
  phase: BackupPhase.running,
  plan: BackupPlan(
    List<BackupTask>.generate(taskCount, (int i) => uploadTask('doc-$i.pdf')),
  ),
);

void main() {
  group('BackupRun phases', () {
    test('idle offers no plan and is not busy', () {
      expect(BackupRun.idle.hasPlan, isFalse);
      expect(BackupRun.idle.isBusy, isFalse);
      expect(BackupRun.idle.totalTasks, 0);
    });

    test('planning is busy but has no plan yet', () {
      const BackupRun run = BackupRun(phase: BackupPhase.planning);
      expect(run.isBusy, isTrue);
      expect(run.hasPlan, isFalse);
    });

    test('ready, running and finished all have a plan on screen', () {
      for (final BackupPhase phase in <BackupPhase>[
        BackupPhase.ready,
        BackupPhase.running,
        BackupPhase.finished,
      ]) {
        expect(BackupRun(phase: phase).hasPlan, isTrue, reason: phase.name);
      }
    });
  });

  group('BackupRun.fraction', () {
    // Counting whole documents alone makes a bar that sits still for ninety
    // seconds on a large file, so progress within the current one counts too.
    test('blends finished documents with progress inside the current one', () {
      final BackupRun run = runWith(
        4,
      ).copyWith(completedTasks: 1, activeFraction: 0.5);
      expect(run.fraction, 0.375);
    });

    test(
      'an indeterminate transfer contributes nothing rather than jumping',
      () {
        final BackupRun run = runWith(
          4,
        ).copyWith(completedTasks: 2, activeFraction: -1);
        expect(run.fraction, 0.5);
      },
    );

    test('is zero for an empty plan and never exceeds one', () {
      expect(runWith(0).fraction, 0);
      expect(
        runWith(2).copyWith(completedTasks: 2, activeFraction: 1).fraction,
        1,
      );
    });
  });

  group('BackupRun.describeProgress', () {
    test('names the document being moved', () {
      expect(
        runWith(3).copyWith(activeLabel: 'Report.pdf').describeProgress(),
        'Report.pdf',
      );
    });

    test('falls back to a position when nothing is labelled', () {
      expect(
        runWith(3).copyWith(completedTasks: 1).describeProgress(),
        'Document 2 of 3',
      );
    });

    // A stop that takes effect immediately would leave an orphaned object in
    // cloud storage, so the message says what is actually happening.
    test('stopping says so, over the label', () {
      final BackupRun run = runWith(
        3,
      ).copyWith(activeLabel: 'Report.pdf', isStopping: true);
      expect(run.describeProgress(), contains('Stopping after this document'));
    });
  });

  group('BackupRun copyWith', () {
    test('clears a failure only when asked', () {
      const Failure failure = NetworkFailure();
      final BackupRun failed = BackupRun.idle.copyWith(failure: failure);

      expect(failed.copyWith(completedTasks: 1).failure, failure);
      expect(failed.copyWith(clearFailure: true).failure, isNull);
    });

    test('clears the active label only when asked', () {
      final BackupRun labelled = BackupRun.idle.copyWith(
        activeLabel: 'Report.pdf',
      );

      expect(labelled.copyWith(activeFraction: 0.2).activeLabel, 'Report.pdf');
      expect(labelled.copyWith(clearActiveLabel: true).activeLabel, isNull);
    });

    test('failures accumulate by name rather than by count', () {
      final BackupRun run = BackupRun.idle.copyWith(
        failures: <BackupFailureNote>[
          const BackupFailureNote(
            fileName: 'Report.pdf',
            failure: StorageFailure(),
          ),
        ],
      );

      expect(run.failures.single.fileName, 'Report.pdf');
    });
  });
}
