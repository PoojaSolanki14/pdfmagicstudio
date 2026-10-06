import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/isolate_runner.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../data/isar_ocr_repository.dart';
import '../data/text_recognition_service.dart';
import '../domain/ocr_repository.dart';
import '../domain/ocr_result.dart';

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final Provider<TextRecognitionService> textRecognitionServiceProvider =
    Provider<TextRecognitionService>(
      (Ref ref) => TextRecognitionService(ref.watch(fileSystemServiceProvider)),
      name: 'textRecognitionService',
    );

final Provider<OcrRepository> ocrRepositoryProvider = Provider<OcrRepository>(
  (Ref ref) => IsarOcrRepository(
    isarService: ref.watch(isarServiceProvider),
    fileSystem: ref.watch(fileSystemServiceProvider),
    recogniser: ref.watch(textRecognitionServiceProvider),
  ),
  name: 'ocrRepository',
);

/// The stored result for a library document, if recognition has already run
/// against its current bytes.
final ocrResultProvider = FutureProvider.family<OcrResult?, SourceDocument>((
  Ref ref,
  SourceDocument source,
) async {
  final int? fileId = source.libraryFileId;
  if (fileId == null) return null;
  return (await ref.watch(ocrRepositoryProvider).cachedFor(fileId, source.file))
      .valueOrNull;
}, name: 'ocrResult');

// ---------------------------------------------------------------------------
// Recognition state
// ---------------------------------------------------------------------------

@immutable
sealed class OcrState {
  const OcrState();

  bool get isRunning => this is OcrRunning;
}

final class OcrIdle extends OcrState {
  const OcrIdle();
}

final class OcrRunning extends OcrState {
  const OcrRunning({required this.progress, required this.label});

  /// 0–1, or null while the work cannot report a fraction.
  final double? progress;
  final String label;
}

final class OcrDone extends OcrState {
  const OcrDone(this.result);

  final OcrResult result;
}

final class OcrFailed extends OcrState {
  const OcrFailed(this.failure);

  final Failure failure;
}

/// Runs recognition and publishes its progress.
///
/// Separate from `PdfJobController` because the two are genuinely different
/// jobs: OCR does not run in a Dart isolate, does not write a file, and its
/// result is a text document rather than an output PDF. Writing the searchable
/// copy afterwards *is* a normal PDF job and goes through the usual controller.
class OcrController extends Notifier<OcrState> {
  @override
  OcrState build() => const OcrIdle();

  int _generation = 0;

  void reset() {
    _generation++;
    state = const OcrIdle();
  }

  /// Recognises every page of [source].
  ///
  /// [force] re-runs even when a cached result exists, which is what the user
  /// wants after switching script — the cache is keyed on the document, not on
  /// the settings recognition ran with.
  Future<OcrState> run(
    SourceDocument source, {
    OcrScript script = OcrScript.latin,
    bool force = false,
  }) async {
    final int generation = ++_generation;
    state = const OcrRunning(progress: null, label: 'Getting ready');

    // A document picked from the device rather than the library has no id to
    // cache against. Recognition still runs; only the result is not stored.
    final int fileId = source.libraryFileId ?? -1;

    final Result<OcrResult> result = await ref
        .read(ocrRepositoryProvider)
        .recognise(
          fileId: fileId,
          file: source.file,
          pageIndices: List<int>.generate(source.pageCount, (int i) => i),
          script: script,
          useCache: !force && fileId >= 0,
          onProgress: (JobProgress progress) {
            if (generation != _generation) return;
            state = OcrRunning(
              progress: progress.isIndeterminate ? null : progress.fraction,
              label: progress.label ?? 'Reading',
            );
          },
        );

    if (generation != _generation) return state;

    state = result.fold(onSuccess: OcrDone.new, onFailure: OcrFailed.new);
    return state;
  }

  /// Converts a result into the lines the PDF writer expects.
  static List<TextLayerLine> toTextLayer(OcrResult result) => result.blocks
      .where((OcrBlock b) => !b.isEmpty)
      .map(
        (OcrBlock b) => TextLayerLine(
          text: b.text,
          pageIndex: b.pageIndex,
          bounds: b.bounds,
        ),
      )
      .toList(growable: false);
}

final NotifierProvider<OcrController, OcrState> ocrControllerProvider =
    NotifierProvider<OcrController, OcrState>(
      OcrController.new,
      name: 'ocrController',
    );
