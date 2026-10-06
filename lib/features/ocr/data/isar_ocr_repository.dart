import 'dart:io';

import 'package:isar_community/isar.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/services/file_system_service.dart';
import '../../../database/entities/ocr_result_entity.dart';
import '../../../database/isar_service.dart';
import '../domain/ocr_repository.dart';
import '../domain/ocr_result.dart';
import 'text_recognition_service.dart';

/// Recognition plus persistence.
///
/// Results are cached against the document's content hash rather than its id,
/// so a document that has been edited by a tool re-runs while one that has
/// merely been renamed or moved does not. OCR over forty pages takes tens of
/// seconds; making a user sit through it twice for the same bytes would be the
/// most obvious avoidable cost in the app.
class IsarOcrRepository implements OcrRepository {
  // Dart forbids named parameters beginning with an underscore, so the
  // initializing formal this lint asks for (`this._isarService`) cannot be
  // written for a named constructor. The suppression is the accurate response.
  // ignore_for_file: prefer_initializing_formals
  IsarOcrRepository({
    required IsarService isarService,
    required FileSystemService fileSystem,
    required TextRecognitionService recogniser,
  }) : _isarService = isarService,
       _fileSystem = fileSystem,
       _recogniser = recogniser;

  final IsarService _isarService;
  final FileSystemService _fileSystem;
  final TextRecognitionService _recogniser;

  Isar get _isar => _isarService.isar;

  IsarCollection<OcrResultEntity> get _results => _isar.ocrResultEntitys;

  @override
  Future<Result<OcrResult?>> cachedFor(int fileId, File file) =>
      guardAsync<OcrResult?>(() async {
        if (!file.existsSync()) return null;

        final OcrResultEntity? stored = await _results
            .filter()
            .fileIdEqualTo(fileId)
            .findFirst();
        if (stored == null) return null;

        // A hash mismatch means the bytes changed under the record. The stale
        // row is dropped rather than kept, so the next run does not have to
        // decide between two results for the same file.
        final String hash = await _fileSystem.quickHash(file);
        if (stored.sourceHash != hash) {
          await _isar.writeTxn(() => _results.delete(stored.id));
          return null;
        }

        return OcrResult.fromEntity(stored);
      });

  @override
  Future<Result<OcrResult>> recognise({
    required int fileId,
    required File file,
    required List<int> pageIndices,
    OcrScript script = OcrScript.latin,
    bool useCache = true,
    JobProgressCallback? onProgress,
  }) => guardAsync<OcrResult>(() async {
    if (!file.existsSync()) {
      throw const StorageFailure(message: 'That file no longer exists.');
    }

    if (useCache) {
      final OcrResult? cached = (await cachedFor(fileId, file)).valueOrNull;
      // Only reuse a cached result that covers everything being asked for.
      if (cached != null && _covers(cached, pageIndices)) return cached;
    }

    final List<OcrBlock> blocks = await _recogniser.recognise(
      file,
      pageIndices: pageIndices,
      script: script,
      onProgress: onProgress,
    );

    if (blocks.isEmpty) {
      throw const PdfFailure(
        message:
            'No text was found. If this is a photograph of a page, try '
            'scanning it again with better lighting.',
        code: 'ocr_empty',
      );
    }

    final OcrResult result = OcrResult(
      fileId: fileId,
      sourceHash: await _fileSystem.quickHash(file),
      blocks: List<OcrBlock>.unmodifiable(blocks),
      pageCount: pageIndices.length,
      recognisedAt: DateTime.now(),
      languages: _languagesIn(blocks),
    );

    await _save(result);
    return result;
  });

  @override
  Future<Result<void>> markEmbedded(int fileId) => guardAsync<void>(() async {
    await _isar.writeTxn(() async {
      final OcrResultEntity? stored = await _results
          .filter()
          .fileIdEqualTo(fileId)
          .findFirst();
      if (stored == null) return;
      stored.isEmbeddedInPdf = true;
      await _results.put(stored);
    });
  });

  @override
  Future<Result<void>> forget(int fileId) => guardAsync<void>(() async {
    await _isar.writeTxn(() async {
      final List<OcrResultEntity> stored = await _results
          .filter()
          .fileIdEqualTo(fileId)
          .findAll();
      await _results.deleteAll(
        stored.map((OcrResultEntity e) => e.id).toList(),
      );
    });
  });

  @override
  Future<Result<List<int>>> fileIdsMatching(String query) =>
      guardAsync<List<int>>(() async {
        final String needle = query.trim().toLowerCase();
        if (needle.isEmpty) return const <int>[];

        // Isar has no case-insensitive substring index over a large text field,
        // so this filters in Dart over the stored text. Acceptable while the
        // library is personal-sized, and worth revisiting if it ever is not.
        final List<OcrResultEntity> all = await _results.where().findAll();
        return all
            .where(
              (OcrResultEntity e) => e.fullText.toLowerCase().contains(needle),
            )
            .map((OcrResultEntity e) => e.fileId)
            .toSet()
            .toList(growable: false);
      });

  /// Replaces any previous result for the same file, so a document has exactly
  /// one result row and re-running cannot accumulate duplicates.
  Future<void> _save(OcrResult result) async {
    await _isar.writeTxn(() async {
      final List<OcrResultEntity> previous = await _results
          .filter()
          .fileIdEqualTo(result.fileId)
          .findAll();
      if (previous.isNotEmpty) {
        await _results.deleteAll(
          previous.map((OcrResultEntity e) => e.id).toList(),
        );
      }
      await _results.put(result.toEntity());
    });
  }

  /// True when [result] already contains every page being asked for.
  static bool _covers(OcrResult result, List<int> pageIndices) {
    final Set<int> recognised = result.blocks
        .map((OcrBlock b) => b.pageIndex)
        .toSet();
    return pageIndices.every(recognised.contains);
  }

  static List<String> _languagesIn(List<OcrBlock> blocks) => blocks
      .expand((OcrBlock b) => b.languages)
      .where((String code) => code.isNotEmpty)
      .toSet()
      .toList(growable: false);
}
