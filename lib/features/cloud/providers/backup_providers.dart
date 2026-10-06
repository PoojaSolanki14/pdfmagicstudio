import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/isolate_runner.dart';
import '../../../core/services/preferences_service.dart';
import '../../files/domain/library_file.dart';
import '../../files/domain/library_repository.dart';
import '../../files/providers/library_providers.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../data/firebase_backup_repository.dart';
import '../domain/backup.dart';
import '../domain/backup_repository.dart';
import '../domain/backup_run.dart';

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final Provider<BackupRepository> backupRepositoryProvider =
    Provider<BackupRepository>(
      (Ref ref) => FirebaseBackupRepository(
        isFirebaseAvailable: ref.watch(firebaseAvailableProvider),
      ),
      name: 'backupRepository',
    );

/// Whether this build has a backup service at all.
///
/// Compile-time, and deliberately *not* routed through
/// [backupRepositoryProvider]. That repository needs `firebaseAvailableProvider`,
/// which only exists after bootstrap has run, so asking it would make merely
/// rendering the backup screen require a fully booted app. The same reasoning
/// keeps `conversionServiceAvailableProvider` off its repository.
///
/// Being signed in with a durable account is a second, run-time condition, and
/// it is [BackupRepository.isConfigured] that answers it.
final Provider<bool> backupAvailableProvider = Provider<bool>(
  (Ref ref) => AppConfig.isCloudBackupConfigured,
  name: 'backupAvailable',
);

/// When the last pass finished, or null if there has never been one.
final Provider<DateTime?> lastBackupAtProvider = Provider<DateTime?>(
  (Ref ref) => ref
      .watch(preferencesServiceProvider)
      .getDateTime(StorageKeys.lastBackupAt),
  name: 'lastBackupAt',
);

// ---------------------------------------------------------------------------
// The pass
// ---------------------------------------------------------------------------

/// Plans and runs library backup.
///
/// **The plan is separate from the run, and shown before it.** Working out what
/// would move is pure, cheap and total — two lists in, a decision per document
/// out — so the screen can say "eleven to upload, 240 MB, two skipped and why"
/// *before* anything is committed to on a metered connection. Most sync UIs make
/// the user press a button and find out; this one does not have to.
///
/// **Sequential, like the batch runner, and for a related reason.** Four
/// concurrent uploads on a phone contend for one radio and one uplink, so they
/// do not finish sooner; they just make the progress bar meaningless and the
/// failure modes harder to report. One document, then the next.
///
/// **A failure costs one document, not the pass.** Every task is attempted and
/// the ones that failed are named at the end. Someone who leaves forty documents
/// backing up and comes back to a run abandoned at the third — because that one
/// file had been deleted from disk — has been given the worst of both worlds.
///
/// **Nothing is ever deleted by a sync.** A document present remotely and absent
/// locally is downloaded, never removed from the cloud, because "missing from
/// this device" is far more often a device that has not synced yet than a
/// deliberate removal. Deletion is its own button and says what it does.
class BackupController extends Notifier<BackupRun> {
  @override
  BackupRun build() => BackupRun(
    lastRunAt: ref
        .read(preferencesServiceProvider)
        .getDateTime(StorageKeys.lastBackupAt),
  );

  /// Guards against a callback from a superseded pass writing over the current
  /// one — the same generation counter `BatchController` uses.
  int _generation = 0;

  BackupRepository get _repository => ref.read(backupRepositoryProvider);

  LibraryRepository get _library => ref.read(libraryRepositoryProvider);

  PreferencesService get _prefs => ref.read(preferencesServiceProvider);

  /// Discards a finished pass without touching anything remote.
  void clear() {
    if (state.isBusy) return;
    _generation++;
    state = BackupRun(lastRunAt: state.lastRunAt);
  }

  /// Changes which way the next pass may move data. Refused mid-run.
  Future<void> setDirection(BackupDirection direction) async {
    if (state.isBusy || direction == state.direction) return;
    state = state.copyWith(direction: direction);
    if (state.hasPlan) await plan();
  }

  /// Works out what a pass would do, and shows it.
  Future<void> plan() async {
    if (state.isRunning) return;

    final int generation = ++_generation;
    state = state.copyWith(
      phase: BackupPhase.planning,
      clearFailure: true,
      completedTasks: 0,
      activeFraction: 0,
      clearActiveLabel: true,
      failures: const <BackupFailureNote>[],
      summary: const BackupSummary(),
    );

    if (!_repository.isConfigured) {
      state = state.copyWith(phase: BackupPhase.idle, failure: _noAccount);
      return;
    }

    // Missing rows are included on purpose. A document whose file has gone is
    // exactly the thing a backup screen should be reporting, and leaving it out
    // would make the count quietly disagree with the Files tab.
    final Result<List<LibraryFile>> local = await _library.list(
      const LibraryQuery(includeMissing: true),
    );
    if (generation != _generation) return;

    final Failure? localFailure = local.failureOrNull;
    if (localFailure != null) {
      state = state.copyWith(phase: BackupPhase.idle, failure: localFailure);
      return;
    }

    final Result<List<BackupItem>> remote = await _repository.manifest();
    if (generation != _generation) return;

    final Failure? remoteFailure = remote.failureOrNull;
    if (remoteFailure != null) {
      state = state.copyWith(phase: BackupPhase.idle, failure: remoteFailure);
      return;
    }

    final List<BackupItem> items = remote.valueOrNull ?? const <BackupItem>[];

    state = state.copyWith(
      phase: BackupPhase.ready,
      plan: BackupPlan.between(
        local: local.valueOrNull ?? const <LibraryFile>[],
        remote: items,
        maxFileSizeBytes: AppConfig.backupMaxFileSizeBytes,
        direction: state.direction,
      ),
      quota: BackupQuota(
        usedBytes: items
            .where((BackupItem i) => i.hasBytes)
            .fold(0, (int sum, BackupItem i) => sum + i.sizeBytes),
        itemCount: items.where((BackupItem i) => i.hasBytes).length,
      ),
    );
  }

  /// Asks the pass to stop after the document currently transferring.
  ///
  /// There is no safe way to abort an upload mid-object: the row that says a
  /// document is backed up is written only after its bytes land, so a hard stop
  /// would leave an orphaned object nothing can find. The in-flight document
  /// finishes; everything behind it is left untouched and reported as skipped.
  void requestStop() {
    if (!state.isRunning) return;
    state = state.copyWith(isStopping: true);
  }

  /// Executes the current plan. Returns when every task has been attempted.
  Future<BackupRun> run() async {
    if (state.isBusy || !state.hasPlan || state.plan.isEmpty) return state;

    final int generation = ++_generation;
    final List<BackupTask> tasks = state.plan.work;

    state = state.copyWith(
      phase: BackupPhase.running,
      isStopping: false,
      completedTasks: 0,
      activeFraction: 0,
      clearActiveLabel: true,
      clearFailure: true,
      summary: const BackupSummary(),
      failures: const <BackupFailureNote>[],
    );

    for (int index = 0; index < tasks.length; index++) {
      if (generation != _generation) return state;

      if (state.isStopping) {
        state = state.copyWith(
          summary: state.summary.plus(skipped: tasks.length - index),
        );
        break;
      }

      final BackupTask task = tasks[index];
      state = state.copyWith(activeLabel: task.fileName, activeFraction: 0);

      final Result<void> outcome = await _apply(task, generation);
      if (generation != _generation) return state;

      outcome.fold(
        onSuccess: (_) => state = state.copyWith(
          summary: switch (task.action) {
            BackupAction.upload => state.summary.plus(
              uploaded: 1,
              bytesTransferred: task.sizeBytes,
            ),
            BackupAction.download => state.summary.plus(
              downloaded: 1,
              bytesTransferred: task.sizeBytes,
            ),
            BackupAction.mergeMetadata => state.summary.plus(
              metadataUpdated: 1,
            ),
            BackupAction.skip => state.summary.plus(skipped: 1),
          },
          completedTasks: index + 1,
          activeFraction: 0,
        ),
        onFailure: (Failure failure) {
          AppLogger.warn(
            'Backup task for "${task.fileName}" failed: ${failure.message}',
          );
          state = state.copyWith(
            summary: state.summary.plus(failed: 1),
            completedTasks: index + 1,
            activeFraction: 0,
            failures: <BackupFailureNote>[
              ...state.failures,
              BackupFailureNote(fileName: task.fileName, failure: failure),
            ],
          );
        },
      );
    }

    if (generation != _generation) return state;

    final DateTime finishedAt = DateTime.now();
    state = state.copyWith(
      phase: BackupPhase.finished,
      isStopping: false,
      clearActiveLabel: true,
      activeFraction: 0,
      summary: state.summary
          .plus(skipped: state.plan.notableSkips.length)
          .completedAt(finishedAt),
      lastRunAt: finishedAt,
    );

    // Recorded even for a pass with failures: it is when the app last *tried*,
    // which is what the settings row is actually telling the user.
    await _prefs.setDateTime(StorageKeys.lastBackupAt, finishedAt);

    // The library changed if anything came down, and the manifest changed if
    // anything went up.
    await _refreshQuota(generation);

    return state;
  }

  /// Removes everything the account has backed up.
  ///
  /// The only path by which anything leaves cloud storage. Local documents are
  /// untouched — this deletes the copy in the cloud, not the user's library.
  Future<Result<void>> deleteBackup() async {
    if (state.isBusy) {
      return const Result<void>.failure(
        ValidationFailure(
          message: 'Wait for the current pass to finish first.',
          code: 'backup_busy',
        ),
      );
    }

    final Result<void> result = await _repository.removeAll();
    if (result.isSuccess) {
      _generation++;
      state = BackupRun(lastRunAt: state.lastRunAt);
    }
    return result;
  }

  // -------------------------------------------------------------------------
  // Internals
  // -------------------------------------------------------------------------

  Future<Result<void>> _apply(BackupTask task, int generation) async {
    void report(JobProgress progress) {
      if (generation != _generation) return;
      state = state.copyWith(
        activeFraction: progress.isIndeterminate
            ? state.activeFraction
            : progress.fraction.clamp(0.0, 1.0),
      );
    }

    return switch (task.action) {
      BackupAction.upload => _upload(task, report),
      BackupAction.download => _download(task, report),
      BackupAction.mergeMetadata => _mergeMetadata(task),
      // Never reached: `plan.work` filters skips out. Handled rather than
      // asserted so a future action cannot silently do nothing.
      BackupAction.skip => Future<Result<void>>.value(
        const Result<void>.success(null),
      ),
    };
  }

  Future<Result<void>> _upload(BackupTask task, JobProgressCallback report) {
    final LibraryFile? file = task.local;
    if (file == null) {
      return Future<Result<void>>.value(
        const Result<void>.failure(
          ValidationFailure(
            message: 'That document is no longer in the library.',
            code: 'backup_no_local',
          ),
        ),
      );
    }

    return _repository
        .upload(
          file,
          contentHash: task.contentHash,
          metadata: task.metadata,
          onProgress: report,
        )
        .then((Result<BackupItem> result) => result.map((BackupItem _) {}));
  }

  Future<Result<void>> _download(
    BackupTask task,
    JobProgressCallback report,
  ) async {
    final BackupItem? item = task.remote;
    if (item == null) {
      return const Result<void>.failure(
        ValidationFailure(
          message: 'That document is not in the backup after all.',
          code: 'backup_no_remote',
        ),
      );
    }

    // Straight into the output folder under a unique name: a restore must never
    // overwrite a document already on this device, even one that looks like the
    // same file, because "looks like" is not a guarantee anybody should act on.
    final File target = ref
        .read(fileSystemServiceProvider)
        .outputFile(item.fileName, extension: '.pdf');

    final Result<File> downloaded = await _repository.download(
      item,
      target,
      onProgress: report,
    );

    final Failure? failure = downloaded.failureOrNull;
    if (failure != null) return Result<void>.failure(failure);

    final Result<LibraryFile> imported = await _library.import(
      downloaded.valueOrNull!,
      origin: FileOriginHint.cloud,
    );

    return imported.flatMap<void>((LibraryFile file) async {
      // The restored document arrives with the metadata the backup carried —
      // otherwise a favourite and a set of tags would survive the trip to the
      // cloud and be lost on the way back.
      await _applyLocally(file, item.metadata);
      return const Result<void>.success(null);
    });
  }

  Future<Result<void>> _mergeMetadata(BackupTask task) async {
    final Result<void> remote = await _repository.writeMetadata(
      task.contentHash,
      task.metadata,
    );
    if (remote.isFailure) return remote;

    final LibraryFile? local = task.local;
    if (local != null) await _applyLocally(local, task.metadata);

    return const Result<void>.success(null);
  }

  /// Writes merged metadata onto the local record.
  ///
  /// Best-effort by design: the bytes are what a backup exists to protect, and
  /// failing a document that transferred perfectly because its favourite flag
  /// would not save would be reporting the wrong thing.
  Future<void> _applyLocally(LibraryFile file, BackupMetadata metadata) async {
    try {
      if (metadata.isFavourite && !file.isFavourite) {
        await _library.setFavourite(file.id, favourite: true);
      }

      final Set<String> merged = <String>{
        ...file.tags.map((String t) => t.toLowerCase()),
        ...metadata.tags,
      };
      if (merged.length != file.tags.length) {
        await _library.setTags(file.id, merged.toList()..sort());
      }

      if (metadata.lastReadPage > file.lastReadPage) {
        await _library.saveReadPosition(file.id, metadata.lastReadPage);
      }
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not apply backup metadata to ${file.fileName}',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _refreshQuota(int generation) async {
    final Result<BackupQuota> quota = await _repository.quota();
    if (generation != _generation) return;
    final BackupQuota? value = quota.valueOrNull;
    if (value != null) state = state.copyWith(quota: value);
  }

  static const AuthFailure _noAccount = AuthFailure(
    message:
        'Backup needs an account that survives a reinstall. A guest session '
        'does not, so there would be nothing to restore from on a new device. '
        'Sign in with Google, Apple or an email address to turn it on.',
    code: 'backup_no_durable_account',
  );
}

final NotifierProvider<BackupController, BackupRun> backupRunProvider =
    NotifierProvider<BackupController, BackupRun>(
      BackupController.new,
      name: 'backupRun',
    );
