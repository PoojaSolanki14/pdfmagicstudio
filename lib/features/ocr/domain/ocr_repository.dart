import 'dart:io';

import '../../../core/error/result.dart';
import '../../../core/services/isolate_runner.dart';
import 'ocr_result.dart';

/// Progress callback shared with the PDF operations layer.
typedef JobProgressCallback = void Function(JobProgress progress);

/// Text recognition and the results it produces.
///
/// Recognition is expensive and its output is worth keeping, so this interface
/// is as much about the cache as the recogniser: [cachedFor] is what lets the
/// viewer offer "search inside this document" without re-running anything.
///
/// [fileIdsMatching] is implemented and has no caller. It was written for a
/// library search that looks inside scans, and that search does not exist —
/// `IsarLibraryRepository` filters synchronously over the library collection
/// and cannot await this. It is left in place rather than deleted because it is
/// the right shape for that feature and is the half of it that is done; the
/// README records the gap so it is not mistaken for a working capability.
abstract interface class OcrRepository {
  /// The stored result for [fileId], or null when there is none or when the
  /// document has changed since it was recognised.
  Future<Result<OcrResult?>> cachedFor(int fileId, File file);

  /// Recognises [pageIndices] of [file] and stores the result.
  ///
  /// Reuses a cached result that already covers every requested page unless
  /// [useCache] is false — which is what the "run again" affordance passes when
  /// a user is dissatisfied with the output and has changed the script.
  Future<Result<OcrResult>> recognise({
    required int fileId,
    required File file,
    required List<int> pageIndices,
    OcrScript script,
    bool useCache,
    JobProgressCallback? onProgress,
  });

  /// Records that a searchable copy has been written from this result.
  Future<Result<void>> markEmbedded(int fileId);

  /// Drops the stored result, so the next run starts fresh.
  Future<Result<void>> forget(int fileId);

  /// Library file ids whose recognised text contains [query].
  Future<Result<List<int>>> fileIdsMatching(String query);
}
