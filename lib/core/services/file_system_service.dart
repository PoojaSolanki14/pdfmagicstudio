import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import '../logging/app_logger.dart';

/// Owns every path the app writes to, plus the hygiene rules around them.
///
/// Two invariants this class exists to guarantee:
///  * output files never silently overwrite a previous result — collisions get
///    a ` (2)` suffix, the way a desktop file manager behaves;
///  * intermediate artefacts are always written under [tempDir] so the cold-start
///    sweep can reclaim them, which matters because PDF work produces large
///    temporaries and users notice when an app grows to a gigabyte.
class FileSystemService {
  FileSystemService._(this._root, this._temp, this._cache);

  final Directory _root;
  final Directory _temp;
  final Directory _cache;

  static Future<FileSystemService> create() async {
    final Directory documents = await getApplicationDocumentsDirectory();
    final Directory cache = await getTemporaryDirectory();

    final Directory root = Directory(
      p.join(documents.path, AppConstants.documentsFolder),
    );
    final Directory temp = Directory(
      p.join(cache.path, AppConstants.tempFolder),
    );

    for (final Directory dir in <Directory>[root, temp]) {
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
    }

    final FileSystemService service = FileSystemService._(root, temp, cache);
    await service._ensureSubdirectories();
    return service;
  }

  Future<void> _ensureSubdirectories() async {
    for (final String name in <String>[
      AppConstants.outputFolder,
      AppConstants.scansFolder,
      AppConstants.signaturesFolder,
      AppConstants.thumbnailsFolder,
    ]) {
      final Directory dir = Directory(p.join(_root.path, name));
      if (!dir.existsSync()) await dir.create(recursive: true);
    }
  }

  // ---------------------------------------------------------------------------
  // Directories
  // ---------------------------------------------------------------------------

  /// User-visible root: `…/Documents/PDF Magic Studio`.
  Directory get rootDir => _root;

  /// Where finished documents land.
  Directory get outputDir =>
      Directory(p.join(_root.path, AppConstants.outputFolder));

  Directory get scansDir =>
      Directory(p.join(_root.path, AppConstants.scansFolder));

  Directory get signaturesDir =>
      Directory(p.join(_root.path, AppConstants.signaturesFolder));

  Directory get thumbnailsDir =>
      Directory(p.join(_root.path, AppConstants.thumbnailsFolder));

  /// Scratch space. Anything here may be deleted on the next cold start.
  Directory get tempDir => _temp;

  Directory get cacheDir => _cache;

  // ---------------------------------------------------------------------------
  // Naming
  // ---------------------------------------------------------------------------

  /// Strips characters that are illegal on Android, iOS or a synced desktop
  /// filesystem, and clamps the length so long titles cannot exceed PATH_MAX.
  static String sanitiseFileName(String name, {int maxLength = 120}) {
    final String withoutIllegal = name
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final String collapsed = withoutIllegal.replaceAll(RegExp(r'^\.+'), '');
    final String safe = collapsed.isEmpty ? 'Document' : collapsed;
    return safe.length <= maxLength
        ? safe
        : safe.substring(0, maxLength).trim();
  }

  /// Returns a path in [directory] that does not yet exist, appending ` (n)`
  /// before the extension when needed.
  File uniqueFileIn(Directory directory, String fileName, {String? extension}) {
    final String ext = extension ?? p.extension(fileName);
    final String stem = sanitiseFileName(p.basenameWithoutExtension(fileName));
    final String normalisedExt = ext.startsWith('.') || ext.isEmpty
        ? ext
        : '.$ext';

    File candidate = File(p.join(directory.path, '$stem$normalisedExt'));
    int counter = 2;
    while (candidate.existsSync()) {
      candidate = File(
        p.join(directory.path, '$stem ($counter)$normalisedExt'),
      );
      counter++;
    }
    return candidate;
  }

  /// A unique output path for a finished document.
  File outputFile(String fileName, {String extension = '.pdf'}) =>
      uniqueFileIn(outputDir, fileName, extension: extension);

  /// A scratch file guaranteed unique within this session.
  File tempFile({String extension = '.pdf', String prefix = 'pms'}) {
    final int stamp = DateTime.now().microsecondsSinceEpoch;
    final String ext = extension.startsWith('.') ? extension : '.$extension';
    return File(p.join(_temp.path, '${prefix}_$stamp$ext'));
  }

  /// A scratch directory guaranteed unique within this session.
  Future<Directory> tempSubdirectory({String prefix = 'job'}) async {
    final Directory dir = Directory(
      p.join(_temp.path, '${prefix}_${DateTime.now().microsecondsSinceEpoch}'),
    );
    await dir.create(recursive: true);
    return dir;
  }

  // ---------------------------------------------------------------------------
  // Inspection
  // ---------------------------------------------------------------------------

  Future<int> sizeOf(Directory directory) async {
    if (!directory.existsSync()) return 0;
    int total = 0;
    await for (final FileSystemEntity entity in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is File) {
        try {
          total += await entity.length();
        } on FileSystemException {
          // Raced with a delete; skip it.
        }
      }
    }
    return total;
  }

  /// SHA-256 over the first and last 256 KB plus the length. Full hashing of a
  /// 200 MB PDF would block for seconds; this is enough to key a thumbnail
  /// cache or a remembered password without reading the whole file.
  Future<String> quickHash(File file) async {
    const int window = 256 * 1024;
    final int length = await file.length();
    final RandomAccessFile handle = await file.open();
    try {
      final List<int> head = await handle.read(
        length < window ? length : window,
      );
      List<int> tail = const <int>[];
      if (length > window * 2) {
        await handle.setPosition(length - window);
        tail = await handle.read(window);
      }
      return sha256.convert(<int>[
        ...head,
        ...tail,
        ...'$length'.codeUnits,
      ]).toString();
    } finally {
      await handle.close();
    }
  }

  // ---------------------------------------------------------------------------
  // Hygiene
  // ---------------------------------------------------------------------------

  /// Deletes temp artefacts older than [AppConstants.tempFileTtl].
  ///
  /// Called during bootstrap, off the critical path — a failure here must never
  /// prevent the app from starting, so everything is caught and logged.
  Future<int> sweepTemp({Duration? olderThan}) async {
    final Duration ttl = olderThan ?? AppConstants.tempFileTtl;
    final DateTime cutoff = DateTime.now().subtract(ttl);
    int reclaimed = 0;

    if (!_temp.existsSync()) return 0;

    try {
      await for (final FileSystemEntity entity in _temp.list(
        followLinks: false,
      )) {
        try {
          final FileStat stat = entity.statSync();
          if (stat.modified.isAfter(cutoff)) continue;
          if (entity is File) reclaimed += stat.size;
          await entity.delete(recursive: true);
        } on FileSystemException {
          // Locked or already gone — nothing to do.
        }
      }
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Temp sweep did not complete',
        error: error,
        stackTrace: stackTrace,
      );
    }

    if (reclaimed > 0) {
      AppLogger.info('Temp sweep reclaimed $reclaimed bytes');
    }
    return reclaimed;
  }

  /// Immediately removes everything under [tempDir]. Used by "Clear cache".
  Future<void> purgeTemp() async {
    if (!_temp.existsSync()) return;
    try {
      await _temp.delete(recursive: true);
      await _temp.create(recursive: true);
    } catch (error, stackTrace) {
      AppLogger.warn('Temp purge failed', error: error, stackTrace: stackTrace);
    }
  }

  /// Best-effort delete that never throws — for cleaning up after a cancelled
  /// or failed operation.
  Future<void> deleteQuietly(FileSystemEntity? entity) async {
    if (entity == null) return;
    try {
      if (entity.existsSync()) {
        await entity.delete(recursive: true);
      }
    } catch (_) {
      // Intentionally swallowed: cleanup failure is never worth surfacing.
    }
  }
}
