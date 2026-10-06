import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/isolate_runner.dart';
import '../../../core/services/notification_service.dart';
import '../../files/domain/library_file.dart';
import '../../files/providers/library_providers.dart';
import '../../premium/providers/premium_providers.dart';
import '../../settings/providers/app_settings_controller.dart';
import '../data/page_raster_service.dart';
import '../data/syncfusion_pdf_operations_repository.dart';
import '../domain/pdf_operation.dart';
import '../domain/pdf_operations_repository.dart';

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final Provider<PdfOperationsRepository> pdfOperationsRepositoryProvider =
    Provider<PdfOperationsRepository>(
      (Ref ref) => SyncfusionPdfOperationsRepository(
        ref.watch(fileSystemServiceProvider),
      ),
      name: 'pdfOperationsRepository',
    );

/// Page images for the picker grids.
///
/// Auto-disposed, and its cache goes with it: the images are only useful while
/// a page-picking tool is open, and tens of megabytes of decoded bitmaps is not
/// something to keep alive for a user who has moved on to the Files tab.
///
/// The type is inferred rather than annotated because Riverpod does not export
/// the auto-dispose provider types, the same reason the family providers in
/// `library_providers.dart` are written this way.
final pageRasterServiceProvider = Provider.autoDispose<PageRasterService>((
  Ref ref,
) {
  final PageRasterService service = PageRasterService();
  ref.onDispose(service.dispose);
  return service;
}, name: 'pageRasterService');

/// Page images for the canvases a user has to *read* rather than recognise.
///
/// A separate service, not a parameter on the one above, because the two have
/// opposite budgets: the grid renders forty thumbnails at a glance and can
/// afford none of them to be sharp, while redaction and the overlay previews
/// show one page at a time and the user has to be able to read the words they
/// are blacking out. 110dpi is roughly 900×1270 for A4 — legible on a phone
/// without paying for a print-resolution render of a page nobody will print.
final pagePreviewRasterProvider = Provider.autoDispose<PageRasterService>((
  Ref ref,
) {
  final PageRasterService service = PageRasterService(
    dpi: 110,
    cacheBudgetBytes: 16 * 1024 * 1024,
  );
  ref.onDispose(service.dispose);
  return service;
}, name: 'pagePreviewRaster');

// ---------------------------------------------------------------------------
// Job state
// ---------------------------------------------------------------------------

/// Where a tool's operation has got to.
///
/// Sealed so a tool screen's `switch` cannot forget the failure branch — which
/// is the branch that gets forgotten, because it is the one nobody sees while
/// building the happy path.
@immutable
sealed class PdfJobState {
  const PdfJobState();

  bool get isRunning => this is PdfJobRunning;
}

final class PdfJobIdle extends PdfJobState {
  const PdfJobIdle();
}

final class PdfJobRunning extends PdfJobState {
  const PdfJobRunning({required this.progress, required this.toolId});

  final JobProgressSnapshot progress;
  final String toolId;
}

final class PdfJobSucceeded extends PdfJobState {
  const PdfJobSucceeded(this.output, {this.savedTo = const <LibraryFile>[]});

  final OperationOutput output;

  /// The library rows created for [OperationOutput.files]. Empty when the
  /// records could not be written — the files still exist, and saying so is
  /// better than claiming the operation failed.
  final List<LibraryFile> savedTo;

  List<File> get files => output.files;
}

final class PdfJobFailed extends PdfJobState {
  const PdfJobFailed(this.failure);

  final Failure failure;
}

/// A progress reading in a form the UI can render directly.
///
/// Distinct from `JobProgress`, which is the isolate's wire type: this one
/// resolves "indeterminate" into a nullable double, because that is what
/// `CircularProgressIndicator.value` wants and translating it in every widget
/// is how a progress bar ends up pinned at 0% in one screen and 100% in
/// another.
@immutable
class JobProgressSnapshot {
  const JobProgressSnapshot({this.value, this.label});

  static const JobProgressSnapshot starting = JobProgressSnapshot(
    label: 'Getting ready',
  );

  /// 0.0–1.0, or null while the work cannot report a fraction.
  final double? value;

  final String? label;

  int? get percent => value == null ? null : (value! * 100).round();
}

// ---------------------------------------------------------------------------
// Controller
// ---------------------------------------------------------------------------

/// Runs one PDF operation at a time and publishes its progress.
///
/// Tool screens hand it a closure rather than calling the repository
/// themselves, so that the progress plumbing, the library import and the error
/// mapping are written once. Seven tools in this phase and roughly thirty by
/// Phase 10 make that worth the indirection.
class PdfJobController extends Notifier<PdfJobState> {
  @override
  PdfJobState build() => const PdfJobIdle();

  /// Incremented on every run. A late progress report or a completion from a
  /// superseded job is discarded rather than overwriting the current one —
  /// which is what happens when a user cancels out of a slow merge and starts a
  /// quick one before the first isolate has noticed.
  int _generation = 0;

  /// Clears the last result. Call when a tool screen is entered so a previous
  /// tool's success sheet does not greet the user.
  void reset() {
    _generation++;
    state = const PdfJobIdle();
  }

  /// Runs [operation], reporting progress and saving the output to the library.
  ///
  /// Returns the terminal state so a caller can react without watching, which
  /// is what a button's `onPressed` wants.
  Future<PdfJobState> run({
    required String toolId,
    required Future<Result<OperationOutput>> Function(
      JobProgressCallback onProgress,
    )
    operation,
    bool saveToLibrary = true,
  }) async {
    final int generation = ++_generation;
    final DateTime startedAt = DateTime.now();

    state = PdfJobRunning(
      progress: JobProgressSnapshot.starting,
      toolId: toolId,
    );

    final Result<OperationOutput> result = await operation((
      JobProgress progress,
    ) {
      if (generation != _generation) return;
      state = PdfJobRunning(
        progress: JobProgressSnapshot(
          value: progress.isIndeterminate ? null : progress.fraction,
          label: progress.label,
        ),
        toolId: toolId,
      );
    });

    if (generation != _generation) return state;

    final PdfJobState terminal = await result.fold(
      onSuccess: (OperationOutput output) async {
        final List<LibraryFile> saved = saveToLibrary
            ? await _saveToLibrary(output)
            : const <LibraryFile>[];
        return PdfJobSucceeded(output, savedTo: saved);
      },
      onFailure: (Failure failure) async => PdfJobFailed(failure),
    );

    if (generation != _generation) return state;
    state = terminal;

    // Both only on success, and both after the work landed rather than before
    // it started. Charging an operation for something that failed — or
    // announcing a job that did not produce anything — is the kind of thing
    // that shows up in reviews rather than in a bug tracker.
    if (terminal is PdfJobSucceeded) {
      await ref.read(entitlementProvider.notifier).spendOperation();
      await _notifyIfLeft(toolId: toolId, startedAt: startedAt);
    }

    return terminal;
  }

  /// Posts a "that finished" notification, if the user asked for them and is
  /// not watching.
  ///
  /// Best-effort throughout: a job that succeeded must never be reported as
  /// failed because the OS declined to show a banner.
  Future<void> _notifyIfLeft({
    required String toolId,
    required DateTime startedAt,
  }) async {
    try {
      final bool isEnabled = ref.read(appSettingsProvider).notificationsEnabled;

      // `AppLifecycleState.resumed` means the app is in front of the user, and
      // a banner for something already on their screen is the behaviour that
      // gets an app's notifications turned off wholesale.
      final bool isForeground =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

      if (!NotificationService.shouldNotify(
        isEnabled: isEnabled,
        isAppInForeground: isForeground,
        jobDuration: DateTime.now().difference(startedAt),
      )) {
        return;
      }

      final PdfTool? tool = PdfToolCatalog.byId(toolId);

      await ref
          .read(notificationServiceProvider)
          .showJobFinished(
            id: NotificationService.idForTool(toolId),
            title: '${tool?.label ?? 'Your document'} finished',
            body: 'Tap to open PDF Magic Studio and see the result.',
          );
    } catch (error, stackTrace) {
      AppLogger.debug(
        'Could not post a completion notification',
        data: '$error\n$stackTrace',
      );
    }
  }

  /// Catalogues the output so it appears in the Files tab.
  ///
  /// A failure here is logged and swallowed: the files are on disk and the user
  /// can still open and share them, so turning a bookkeeping problem into a
  /// failed operation would be a lie.
  Future<List<LibraryFile>> _saveToLibrary(OperationOutput output) async {
    try {
      final ImportOutcome outcome = await ref
          .read(libraryActionsProvider.notifier)
          .importFiles(output.files, producedByToolId: output.toolId);
      return outcome.imported;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not catalogue output of ${output.toolId}',
        error: error,
        stackTrace: stackTrace,
      );
      return const <LibraryFile>[];
    }
  }
}

final NotifierProvider<PdfJobController, PdfJobState> pdfJobProvider =
    NotifierProvider<PdfJobController, PdfJobState>(
      PdfJobController.new,
      name: 'pdfJob',
    );

// ---------------------------------------------------------------------------
// Source documents
// ---------------------------------------------------------------------------

/// Turns a library record into an operation input.
///
/// Takes the repository rather than a `Ref` so that widgets (which hold a
/// `WidgetRef`) and providers (which hold a `Ref`) can both call it — the two
/// are unrelated types and a helper parameterised on either shuts out the other.
///
/// [LibraryFile.pageCount] is null for a document that could not be inspected
/// at import — an encrypted one, usually — so the count is read on demand
/// rather than assumed to be zero, which would make every page selection empty.
Future<SourceDocument?> sourceFromLibraryFile(
  PdfOperationsRepository repository,
  LibraryFile file, {
  String? password,
}) async {
  int? pages = file.pageCount;
  if (pages == null || pages <= 0) {
    pages = (await repository.pageCountOf(
      file.path,
      password: password,
    )).getOrElse(0);
  }
  if (pages <= 0) return null;

  return SourceDocument(
    file: file.file,
    displayName: file.displayName,
    pageCount: pages,
    libraryFileId: file.id,
    sizeBytes: file.sizeBytes,
    password: password,
  );
}

/// Turns a file picked outside the library into an operation input.
Future<SourceDocument?> sourceFromFile(
  PdfOperationsRepository repository,
  File file, {
  String? password,
}) async {
  if (!file.existsSync()) return null;

  final int pages = (await repository.pageCountOf(
    file.path,
    password: password,
  )).getOrElse(0);
  if (pages <= 0) return null;

  return SourceDocument(
    file: file,
    displayName: sourceNameFromPath(file.path),
    pageCount: pages,
    sizeBytes: file.lengthSync(),
    password: password,
  );
}
