import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/isolate_runner.dart';
import '../../files/providers/library_providers.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../domain/batch_operation.dart';
import '../domain/batch_run.dart';

/// Runs one operation across a queue of documents, one at a time.
///
/// **Why sequentially.** Each document's work already occupies a background
/// isolate that is CPU-bound and, for a lossy compression, holds a rendered
/// page in memory. Running four at once on a phone would not be four times
/// faster — it would contend for the same cores and quadruple the peak
/// footprint, on the device class least able to absorb it. The queue is
/// therefore honest rather than clever: one document, then the next.
///
/// **Why a failure does not stop it.** The whole point of a batch is to leave
/// it running. Someone who queues fourteen documents and comes back to find the
/// run abandoned at the third — because that one file was encrypted — has been
/// given the worst of both worlds. Every document is attempted, and the
/// failures are reported alongside the successes rather than instead of them.
class BatchController extends Notifier<BatchRun> {
  @override
  BatchRun build() => BatchRun.empty;

  /// Incremented whenever a run is started, stopped or cleared, so a progress
  /// callback from a superseded run cannot write over the current one.
  int _generation = 0;

  /// Replaces the queue. Refused mid-run: changing what is being worked on
  /// while it is being worked on has no meaning the user could predict.
  void setQueue(List<SourceDocument> sources) {
    if (state.isRunning) return;
    _generation++;
    state = BatchRun(
      items: sources
          .map((SourceDocument s) => BatchItem(source: s))
          .toList(growable: false),
    );
  }

  void removeAt(int index) {
    if (state.isRunning || index < 0 || index >= state.items.length) return;
    final List<BatchItem> next = List<BatchItem>.of(state.items)
      ..removeAt(index);
    state = state.copyWith(items: next, hasFinished: false);
  }

  /// Clears everything, including a finished run's results.
  void clear() {
    if (state.isRunning) return;
    _generation++;
    state = BatchRun.empty;
  }

  /// Puts a finished queue back to waiting, keeping the documents.
  void resetResults() {
    if (state.isRunning) return;
    state = BatchRun(
      items: state.items.map((BatchItem i) => i.reset).toList(growable: false),
    );
  }

  /// Asks the run to stop after the document currently being processed.
  ///
  /// There is no way to abort a PDF job mid-write, and there should not be: the
  /// output file would be a truncated document that the library would then
  /// catalogue as a real one. So the in-flight item finishes and everything
  /// behind it is marked cancelled.
  void requestStop() {
    if (!state.isRunning) return;
    state = state.copyWith(isStopping: true);
  }

  /// Works through the queue. Returns when every item has been attempted.
  Future<BatchRun> run(BatchOperation operation) async {
    if (state.isRunning || state.isEmpty) return state;

    final int generation = ++_generation;
    state = state.copyWith(
      items: state.items.map((BatchItem i) => i.reset).toList(growable: false),
      isRunning: true,
      hasFinished: false,
      isStopping: false,
      activeIndex: -1,
      activeFraction: 0,
    );

    final PdfOperationsRepository repository = ref.read(
      pdfOperationsRepositoryProvider,
    );

    for (int index = 0; index < state.items.length; index++) {
      if (generation != _generation) return state;

      if (state.isStopping) {
        _finishItem(generation, index, status: BatchItemStatus.cancelled);
        continue;
      }

      _startItem(generation, index);

      final BatchItem item = state.items[index];
      final Result<OperationOutput> result = await operation.applyTo(
        repository,
        item.source,
        onProgress: (JobProgress progress) {
          if (generation != _generation) return;
          state = state.copyWith(
            activeFraction: progress.isIndeterminate
                ? state.activeFraction
                : progress.fraction.clamp(0.0, 1.0),
          );
        },
      );

      if (generation != _generation) return state;

      await result.fold(
        onSuccess: (OperationOutput output) async {
          await _catalogue(output, toolId: operation.toolId);
          _finishItem(
            generation,
            index,
            status: BatchItemStatus.succeeded,
            output: output,
            // Measured here, once, while the files are certainly still on
            // disk — the queue renders this number on every progress tick.
            outputBytes: output.outputBytes,
          );
        },
        onFailure: (Failure failure) async {
          AppLogger.warn(
            'Batch item "${item.source.displayName}" failed: '
            '${failure.message}',
          );
          _finishItem(
            generation,
            index,
            status: BatchItemStatus.failed,
            failure: failure,
          );
        },
      );
    }

    if (generation != _generation) return state;

    state = state.copyWith(
      isRunning: false,
      isStopping: false,
      hasFinished: true,
      activeIndex: -1,
      activeFraction: 0,
    );
    return state;
  }

  void _startItem(int generation, int index) {
    if (generation != _generation) return;
    state = state.copyWith(
      items: _replace(
        index,
        state.items[index].copyWith(status: BatchItemStatus.running),
      ),
      activeIndex: index,
      activeFraction: 0,
    );
  }

  void _finishItem(
    int generation,
    int index, {
    required BatchItemStatus status,
    OperationOutput? output,
    Failure? failure,
    int? outputBytes,
  }) {
    if (generation != _generation) return;
    state = state.copyWith(
      items: _replace(
        index,
        state.items[index].copyWith(
          status: status,
          output: output,
          failure: failure,
          outputBytes: outputBytes,
        ),
      ),
      activeFraction: 0,
    );
  }

  List<BatchItem> _replace(int index, BatchItem item) {
    final List<BatchItem> next = List<BatchItem>.of(state.items);
    next[index] = item;
    return next;
  }

  /// Files land in the library as each document finishes rather than in one
  /// sweep at the end, so a run stopped part-way still leaves the user with the
  /// work it had already done.
  ///
  /// A bookkeeping failure is logged and swallowed for the same reason it is in
  /// `PdfJobController`: the file exists, and calling the operation failed
  /// would be a lie about the thing the user actually cares about.
  Future<void> _catalogue(
    OperationOutput output, {
    required String toolId,
  }) async {
    try {
      await ref
          .read(libraryActionsProvider.notifier)
          .importFiles(output.files, producedByToolId: toolId);
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not catalogue batch output',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

final NotifierProvider<BatchController, BatchRun> batchRunProvider =
    NotifierProvider<BatchController, BatchRun>(
      BatchController.new,
      name: 'batchRun',
    );
