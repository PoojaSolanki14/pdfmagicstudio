import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';

/// Renders and caches first-page thumbnails.
///
/// Rasterising goes through `printing`, which delegates to the platform PDF
/// renderer (Android `PdfRenderer`, iOS `PDFKit`) rather than a Dart parser.
/// That matters for two reasons: the native renderers handle malformed
/// documents that a pure-Dart parser rejects, and they do the work off the
/// Dart heap, so a 300-page document does not spike memory.
///
/// Thumbnails are keyed by the source file's content hash, so a document that
/// is renamed keeps its cached image and one that is edited gets a new one.
class ThumbnailService {
  ThumbnailService(this._fileSystem);

  final FileSystemService _fileSystem;

  /// Long edge in pixels. 320 covers the list tile (44pt) and the grid card
  /// (~150pt) at 3x without a second render pass.
  static const double _targetDpi = 48;

  /// Guards against a burst of imports rasterising twenty documents at once.
  /// The native renderers are not free-threaded and contending on them makes
  /// every one of them slower.
  static const int _maxConcurrent = 3;
  int _inFlight = 0;
  final List<Completer<void>> _queue = <Completer<void>>[];

  /// Cached thumbnail path for [sourceHash], or null when not yet rendered.
  File? cached(String sourceHash) {
    final File file = _fileFor(sourceHash);
    return file.existsSync() ? file : null;
  }

  File _fileFor(String sourceHash) =>
      File(p.join(_fileSystem.thumbnailsDir.path, '$sourceHash.png'));

  /// Renders the first page of [pdf] and returns the cached image.
  ///
  /// Returns null rather than throwing when the document cannot be rendered:
  /// a missing thumbnail is a cosmetic problem, and an encrypted or corrupt
  /// file should still appear in the library with a placeholder.
  Future<File?> generate(File pdf, {required String sourceHash}) async {
    final File target = _fileFor(sourceHash);
    if (target.existsSync()) return target;

    await _acquireSlot();
    try {
      if (!pdf.existsSync()) return null;

      final Uint8List bytes = await pdf.readAsBytes();

      await for (final PdfRaster raster in Printing.raster(
        bytes,
        pages: const <int>[0],
        dpi: _targetDpi,
      )) {
        final Uint8List png = await raster.toPng();
        if (!_fileSystem.thumbnailsDir.existsSync()) {
          await _fileSystem.thumbnailsDir.create(recursive: true);
        }
        await target.writeAsBytes(png, flush: true);
        return target;
      }

      return null;
    } catch (error) {
      AppLogger.debug(
        'Thumbnail failed for ${p.basename(pdf.path)}',
        data: error,
      );
      // Leave no partial file behind — a truncated PNG would be cached forever.
      await _fileSystem.deleteQuietly(target);
      return null;
    } finally {
      _releaseSlot();
    }
  }

  /// Drops the cached image for [sourceHash], forcing a re-render.
  Future<void> invalidate(String sourceHash) =>
      _fileSystem.deleteQuietly(_fileFor(sourceHash));

  /// Removes every cached thumbnail. Used by "clear cache".
  Future<int> clearAll() async {
    final Directory dir = _fileSystem.thumbnailsDir;
    if (!dir.existsSync()) return 0;

    int reclaimed = 0;
    await for (final FileSystemEntity entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      try {
        reclaimed += entity.statSync().size;
        await entity.delete();
      } on FileSystemException {
        // Raced with another render; nothing to do.
      }
    }
    return reclaimed;
  }

  /// Total bytes held by the thumbnail cache.
  Future<int> cacheSize() => _fileSystem.sizeOf(_fileSystem.thumbnailsDir);

  Future<void> _acquireSlot() async {
    if (_inFlight < _maxConcurrent) {
      _inFlight++;
      return;
    }
    final Completer<void> waiter = Completer<void>();
    _queue.add(waiter);
    await waiter.future;
    _inFlight++;
  }

  void _releaseSlot() {
    _inFlight--;
    if (_queue.isNotEmpty && _inFlight < _maxConcurrent) {
      _queue.removeAt(0).complete();
    }
  }
}
