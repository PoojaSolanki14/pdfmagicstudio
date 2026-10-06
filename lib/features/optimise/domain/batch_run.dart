import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import '../../pdf_operations/domain/pdf_operation.dart';

/// Where one document in a queue has got to.
enum BatchItemStatus {
  waiting('Waiting'),
  running('Working'),
  succeeded('Done'),
  failed('Failed'),

  /// Never started, because the run was stopped before reaching it.
  cancelled('Not run');

  const BatchItemStatus(this.label);

  final String label;

  bool get isFinished =>
      this == succeeded || this == failed || this == cancelled;
}

/// One document's place in the queue, and what became of it.
@immutable
class BatchItem {
  const BatchItem({
    required this.source,
    this.status = BatchItemStatus.waiting,
    this.output,
    this.failure,
    this.outputBytes = 0,
  });

  final SourceDocument source;
  final BatchItemStatus status;

  /// Set once the item has succeeded.
  final OperationOutput? output;

  /// Why this one failed, while the others carried on.
  final Failure? failure;

  /// Size of what this item produced, measured once when it finished.
  ///
  /// Stored rather than read back off [output], whose own getter stats the
  /// files every time it is called. The queue rebuilds on every progress tick
  /// of the document currently running, and a fourteen-row list would otherwise
  /// touch the filesystem fourteen times a frame to render numbers that stopped
  /// changing when the file was written.
  final int outputBytes;

  BatchItem copyWith({
    BatchItemStatus? status,
    OperationOutput? output,
    Failure? failure,
    int? outputBytes,
  }) => BatchItem(
    source: source,
    status: status ?? this.status,
    output: output ?? this.output,
    failure: failure ?? this.failure,
    outputBytes: outputBytes ?? this.outputBytes,
  );

  BatchItem get reset => BatchItem(source: source);
}

/// The state of a whole batch run.
///
/// Deliberately not a [PdfJobState]. A single-document tool has one outcome —
/// it worked or it did not — and the sheet that reports it can be the same for
/// every tool. A batch has an outcome *per document*, and the run's value to
/// the user is precisely that list: which twelve worked, which two did not, and
/// why. Collapsing it into one success or one failure would throw away the
/// answer they came for.
@immutable
class BatchRun {
  const BatchRun({
    this.items = const <BatchItem>[],
    this.activeIndex = -1,
    this.activeFraction = 0,
    this.isRunning = false,
    this.hasFinished = false,
    this.isStopping = false,
  });

  static const BatchRun empty = BatchRun();

  final List<BatchItem> items;

  /// Index of the document being worked on, or -1 when none is.
  final int activeIndex;

  /// 0.0–1.0 within the active document, for the row's own progress bar.
  final double activeFraction;

  final bool isRunning;

  /// True once a run has gone all the way through, so the screen can show the
  /// summary rather than the queue it was built from.
  final bool hasFinished;

  /// The user has asked to stop and the current document is being allowed to
  /// finish. A half-written PDF helps nobody, so the in-flight item always
  /// completes and only the ones after it are cancelled.
  final bool isStopping;

  bool get isEmpty => items.isEmpty;

  int get total => items.length;

  int get succeededCount => items
      .where((BatchItem i) => i.status == BatchItemStatus.succeeded)
      .length;

  int get failedCount =>
      items.where((BatchItem i) => i.status == BatchItemStatus.failed).length;

  int get cancelledCount => items
      .where((BatchItem i) => i.status == BatchItemStatus.cancelled)
      .length;

  int get finishedCount =>
      items.where((BatchItem i) => i.status.isFinished).length;

  /// Overall progress, counting the part-finished document.
  ///
  /// Without the fractional term the bar would sit still for the whole of a
  /// large document and then jump — which on a queue of three big scans is most
  /// of the run spent looking frozen.
  double get fraction {
    if (total == 0) return 0;
    final double done = finishedCount + (isRunning ? activeFraction : 0);
    return (done / total).clamp(0.0, 1.0);
  }

  int get sourceBytes =>
      items.fold(0, (int sum, BatchItem i) => sum + i.source.sizeBytes);

  /// Total size of what was produced, counting only the items that succeeded.
  int get outputBytes =>
      items.fold(0, (int sum, BatchItem i) => sum + i.outputBytes);

  /// Every file the run produced, in queue order.
  List<OperationOutput> get outputs => items
      .map((BatchItem i) => i.output)
      .whereType<OperationOutput>()
      .toList(growable: false);

  BatchRun copyWith({
    List<BatchItem>? items,
    int? activeIndex,
    double? activeFraction,
    bool? isRunning,
    bool? hasFinished,
    bool? isStopping,
  }) => BatchRun(
    items: items ?? this.items,
    activeIndex: activeIndex ?? this.activeIndex,
    activeFraction: activeFraction ?? this.activeFraction,
    isRunning: isRunning ?? this.isRunning,
    hasFinished: hasFinished ?? this.hasFinished,
    isStopping: isStopping ?? this.isStopping,
  );

  /// One line for the summary: what happened, without making the user count.
  String describeOutcome() {
    if (total == 0) return 'Nothing to do';
    if (failedCount == 0 && cancelledCount == 0) {
      return total == 1
          ? 'One document processed'
          : 'All $total documents processed';
    }
    return <String>[
      '$succeededCount of $total succeeded',
      if (failedCount > 0) '$failedCount failed',
      if (cancelledCount > 0) '$cancelledCount not run',
    ].join(' · ');
  }
}
