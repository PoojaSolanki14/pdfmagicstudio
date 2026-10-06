import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../core/error/result.dart';
import '../../pdf_operations/domain/compression.dart';
import '../../pdf_operations/domain/document_settings.dart';
import '../../pdf_operations/domain/page_overlay.dart';
import '../../pdf_operations/domain/page_plan.dart';
import '../../pdf_operations/domain/page_selection.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';

/// The operations a batch run can apply, as a list the UI can offer.
///
/// Not every tool belongs here, and the rule for what does is narrow: the
/// settings have to mean the same thing for every document in the queue. "Turn
/// every page 90° right" does. "Keep pages 3–7" does not — against a 40-page
/// report and a 3-page receipt that is two different requests wearing one set
/// of numbers, and the user would find out which by looking at the output.
enum BatchOperationKind {
  compress('Compress', 'Shrink every document'),
  rotate('Rotate', 'Turn every page of every document'),
  watermark('Watermark', 'Stamp the same mark on all of them'),
  protect('Protect', 'Give them all the same password'),
  unlock('Unlock', 'Write unprotected copies');

  const BatchOperationKind(this.label, this.detail);

  final String label;
  final String detail;
}

/// One configured operation, ready to be applied to any number of documents.
///
/// Sealed and self-applying: each variant knows how to run itself against the
/// repository, so the batch controller is a loop rather than a switch that has
/// to be extended in step with this file. Adding an operation is one subclass
/// and one entry in [BatchOperationKind].
@immutable
sealed class BatchOperation extends Equatable {
  const BatchOperation();

  /// A sensible starting configuration for [kind], so the screen can switch
  /// between operations without inventing defaults of its own.
  factory BatchOperation.defaultFor(BatchOperationKind kind) => switch (kind) {
    BatchOperationKind.compress => const BatchCompress(CompressionSettings()),
    BatchOperationKind.rotate => const BatchRotate(PageTurn.quarter),
    BatchOperationKind.watermark => const BatchWatermark(
      Watermark(text: 'DRAFT'),
    ),
    BatchOperationKind.protect => const BatchProtect(DocumentProtection()),
    BatchOperationKind.unlock => const BatchUnlock(),
  };

  BatchOperationKind get kind;

  /// The tool the produced files are attributed to in the library. The batch
  /// tool is how the user got there; compress is what actually made the file,
  /// and that is what belongs on the row.
  String get toolId;

  /// Why this cannot run, or null when it can. Checked once before the queue
  /// starts rather than per document — a misconfigured operation would fail
  /// identically on all of them, and failing forty times is not more
  /// informative than failing once.
  String? validate() => null;

  /// One line describing what is about to happen to every document.
  String describe();

  /// Runs against a single document. The queue calls this once per item.
  Future<Result<OperationOutput>> applyTo(
    PdfOperationsRepository repository,
    SourceDocument source, {
    JobProgressCallback? onProgress,
  });

  @override
  List<Object?> get props => <Object?>[kind];
}

final class BatchCompress extends BatchOperation {
  const BatchCompress(this.settings);

  final CompressionSettings settings;

  @override
  BatchOperationKind get kind => BatchOperationKind.compress;

  @override
  String get toolId => 'compress';

  @override
  String describe() => settings.describe();

  @override
  Future<Result<OperationOutput>> applyTo(
    PdfOperationsRepository repository,
    SourceDocument source, {
    JobProgressCallback? onProgress,
  }) => repository.compress(
    source,
    settings,
    outputName: '${source.displayName} — compressed',
    onProgress: onProgress,
  );

  @override
  List<Object?> get props => <Object?>[kind, settings];
}

final class BatchRotate extends BatchOperation {
  const BatchRotate(this.turn);

  final PageTurn turn;

  @override
  BatchOperationKind get kind => BatchOperationKind.rotate;

  @override
  String get toolId => 'rotate';

  @override
  String? validate() =>
      turn == PageTurn.none ? 'Choose a rotation to apply.' : null;

  @override
  String describe() => 'Every page ${turn.label.toLowerCase()}';

  @override
  Future<Result<OperationOutput>> applyTo(
    PdfOperationsRepository repository,
    SourceDocument source, {
    JobProgressCallback? onProgress,
  }) => repository.rotatePages(
    source,
    PageSelection.empty,
    turn,
    outputName: '${source.displayName} — rotated',
    onProgress: onProgress,
  );

  @override
  List<Object?> get props => <Object?>[kind, turn];
}

final class BatchWatermark extends BatchOperation {
  const BatchWatermark(this.watermark);

  final Watermark watermark;

  @override
  BatchOperationKind get kind => BatchOperationKind.watermark;

  @override
  String get toolId => 'watermark';

  @override
  String? validate() =>
      watermark.isUsable ? null : 'Type the text to stamp on each document.';

  @override
  String describe() => watermark.describe();

  @override
  Future<Result<OperationOutput>> applyTo(
    PdfOperationsRepository repository,
    SourceDocument source, {
    JobProgressCallback? onProgress,
  }) => repository.addWatermark(
    source,
    watermark,
    outputName: '${source.displayName} — watermarked',
    onProgress: onProgress,
  );

  @override
  List<Object?> get props => <Object?>[kind, watermark];
}

final class BatchProtect extends BatchOperation {
  const BatchProtect(this.protection);

  final DocumentProtection protection;

  @override
  BatchOperationKind get kind => BatchOperationKind.protect;

  @override
  String get toolId => 'protect';

  @override
  String? validate() => protection.validate();

  @override
  String describe() => protection.describe();

  @override
  Future<Result<OperationOutput>> applyTo(
    PdfOperationsRepository repository,
    SourceDocument source, {
    JobProgressCallback? onProgress,
  }) => repository.protect(
    source,
    protection,
    outputName: '${source.displayName} — protected',
    onProgress: onProgress,
  );

  @override
  List<Object?> get props => <Object?>[kind, protection];
}

final class BatchUnlock extends BatchOperation {
  const BatchUnlock();

  @override
  BatchOperationKind get kind => BatchOperationKind.unlock;

  @override
  String get toolId => 'unlock';

  @override
  String describe() => 'Remove the password from each document';

  @override
  Future<Result<OperationOutput>> applyTo(
    PdfOperationsRepository repository,
    SourceDocument source, {
    JobProgressCallback? onProgress,
  }) => repository.removeProtection(
    source,
    outputName: '${source.displayName} — unlocked',
    onProgress: onProgress,
  );
}
