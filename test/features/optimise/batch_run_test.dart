import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/features/optimise/domain/batch_operation.dart';
import 'package:pdf_magic_studio/features/optimise/domain/batch_run.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/compression.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/document_settings.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_overlay.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_plan.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/pdf_operation.dart';

SourceDocument documentNamed(String name, {int sizeBytes = 1000}) =>
    SourceDocument(
      file: File('/tmp/$name.pdf'),
      displayName: name,
      pageCount: 4,
      sizeBytes: sizeBytes,
    );

BatchItem itemNamed(
  String name, {
  BatchItemStatus status = BatchItemStatus.waiting,
  int sizeBytes = 1000,
  int outputBytes = 0,
}) => BatchItem(
  source: documentNamed(name, sizeBytes: sizeBytes),
  status: status,
  outputBytes: outputBytes,
  failure: status == BatchItemStatus.failed
      ? const PdfFailure(message: 'That document is locked.')
      : null,
);

void main() {
  group('BatchRun counting', () {
    final BatchRun run = BatchRun(
      items: <BatchItem>[
        itemNamed('a', status: BatchItemStatus.succeeded),
        itemNamed('b', status: BatchItemStatus.failed),
        itemNamed('c', status: BatchItemStatus.succeeded),
        itemNamed('d', status: BatchItemStatus.cancelled),
        itemNamed('e'),
      ],
    );

    test('separates the four outcomes', () {
      expect(run.total, 5);
      expect(run.succeededCount, 2);
      expect(run.failedCount, 1);
      expect(run.cancelledCount, 1);
      expect(run.finishedCount, 4);
    });

    test('a cancelled item counts as finished, not as failed', () {
      // Stopping a run is the user's decision, and reporting it as a failure
      // would tell them something went wrong when nothing did.
      expect(run.items[3].status.isFinished, isTrue);
      expect(run.failedCount, isNot(2));
    });
  });

  group('BatchRun.fraction', () {
    test('counts the part-finished document', () {
      // Without the fractional term a queue of three large scans would show a
      // bar that sits still for a third of the run and then jumps.
      const BatchRun run = BatchRun(items: <BatchItem>[]);
      expect(run.fraction, 0);

      final BatchRun midway = BatchRun(
        items: <BatchItem>[
          itemNamed('a', status: BatchItemStatus.succeeded),
          itemNamed('b', status: BatchItemStatus.running),
          itemNamed('c'),
          itemNamed('d'),
        ],
        activeIndex: 1,
        activeFraction: 0.5,
        isRunning: true,
      );
      expect(midway.fraction, closeTo(0.375, 0.0001));
    });

    test('ignores the active fraction when nothing is running', () {
      // A stale fraction left over from the last document must not push a
      // finished run past 100%.
      final BatchRun finished = BatchRun(
        items: <BatchItem>[
          itemNamed('a', status: BatchItemStatus.succeeded),
          itemNamed('b', status: BatchItemStatus.succeeded),
        ],
        activeFraction: 0.9,
        hasFinished: true,
      );
      expect(finished.fraction, 1);
    });
  });

  group('BatchRun sizes', () {
    test('totals the sources but only the outputs that exist', () {
      // The summary compares like with like: a document that failed produced
      // no file, so counting its input against a total output it contributed
      // nothing to would overstate the saving.
      final BatchRun run = BatchRun(
        items: <BatchItem>[
          itemNamed(
            'a',
            status: BatchItemStatus.succeeded,
            sizeBytes: 4000,
            outputBytes: 1000,
          ),
          itemNamed('b', status: BatchItemStatus.failed, sizeBytes: 2000),
        ],
      );

      expect(run.sourceBytes, 6000);
      expect(run.outputBytes, 1000);
    });
  });

  group('BatchRun.describeOutcome', () {
    test('says so plainly when everything worked', () {
      final BatchRun all = BatchRun(
        items: <BatchItem>[
          itemNamed('a', status: BatchItemStatus.succeeded),
          itemNamed('b', status: BatchItemStatus.succeeded),
        ],
      );
      expect(all.describeOutcome(), 'All 2 documents processed');
    });

    test('leads with the count that succeeded when some did not', () {
      final BatchRun mixed = BatchRun(
        items: <BatchItem>[
          itemNamed('a', status: BatchItemStatus.succeeded),
          itemNamed('b', status: BatchItemStatus.failed),
          itemNamed('c', status: BatchItemStatus.cancelled),
        ],
      );
      final String described = mixed.describeOutcome();

      expect(described, contains('1 of 3 succeeded'));
      expect(described, contains('1 failed'));
      expect(described, contains('1 not run'));
    });
  });

  group('BatchOperation', () {
    test('every kind has a default that can be built', () {
      for (final BatchOperationKind kind in BatchOperationKind.values) {
        expect(BatchOperation.defaultFor(kind).kind, kind);
      }
    });

    test('attributes output to the tool that made it, not to batch', () {
      // The library row should say the file was compressed. "Batch" is how the
      // user got there, not what happened to the document.
      expect(
        BatchOperation.defaultFor(BatchOperationKind.compress).toolId,
        'compress',
      );
      expect(
        BatchOperation.defaultFor(BatchOperationKind.unlock).toolId,
        'unlock',
      );
    });

    test('a rotation of none is refused before the queue starts', () {
      // It would run to completion on every document and change nothing.
      expect(const BatchRotate(PageTurn.none).validate(), isNotNull);
      expect(const BatchRotate(PageTurn.half).validate(), isNull);
    });

    test('an empty watermark is refused', () {
      expect(const BatchWatermark(Watermark()).validate(), isNotNull);
      expect(const BatchWatermark(Watermark(text: 'DRAFT')).validate(), isNull);
    });

    test(
      'protection is validated by the same rules as the single-file tool',
      () {
        expect(const BatchProtect(DocumentProtection()).validate(), isNotNull);
        expect(
          const BatchProtect(
            DocumentProtection(openPassword: 'longenough'),
          ).validate(),
          isNull,
        );
      },
    );

    test('operations with nothing to configure are always runnable', () {
      expect(const BatchUnlock().validate(), isNull);
      expect(const BatchCompress(CompressionSettings()).validate(), isNull);
    });
  });
}
