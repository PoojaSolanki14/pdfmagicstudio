import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:printing/printing.dart';

import '../../../core/logging/app_logger.dart';

/// One rendered page image.
class RasteredPage {
  const RasteredPage({
    required this.pageIndex,
    required this.png,
    required this.width,
    required this.height,
  });

  final int pageIndex;
  final Uint8List png;
  final int width;
  final int height;

  double get aspectRatio => height == 0 ? 1 : width / height;
}

/// Renders individual pages for the page-picker grids.
///
/// Distinct from `ThumbnailService`, which caches one cover image per document
/// on disk. This one renders *arbitrary* pages, holds them in memory only, and
/// exists to make a 200-page organise grid scroll without stuttering.
///
/// Two things make that work:
///
///  * **Request coalescing.** Every visible tile asks for its own page, so a
///    grid scroll produces a burst of twenty requests within a frame. Rendering
///    them one at a time would send the whole document across the platform
///    channel twenty times. Requests are instead collected for [_batchWindow]
///    and issued as a single `Printing.raster` call.
///  * **A byte-budgeted cache.** Keyed by page and by the file's size and
///    modification time, so a document edited by a tool re-renders rather than
///    showing the pre-edit page. Eviction is least-recently-used against a
///    total-bytes ceiling, not an entry count, because page images vary by
///    two orders of magnitude between a text page and a full-bleed scan.
class PageRasterService {
  PageRasterService({this.dpi = 36, this.cacheBudgetBytes = 24 * 1024 * 1024});

  /// Roughly 150 × 210 px for an A4 page — enough for a grid tile at 3x
  /// without paying for a full-resolution render of every page.
  final double dpi;

  final int cacheBudgetBytes;

  /// How long requests are gathered before a batch is issued. One frame at
  /// 60 Hz: long enough to catch a scroll's worth of tiles, short enough that
  /// a single tap-to-open still feels immediate.
  static const Duration _batchWindow = Duration(milliseconds: 16);

  /// Pages per platform call. Rasterising is done natively and the results
  /// arrive as decoded bitmaps, so an unbounded batch on a large document is a
  /// memory spike rather than a speed-up.
  static const int _maxBatchSize = 12;

  final LinkedHashMap<String, RasteredPage> _cache =
      LinkedHashMap<String, RasteredPage>();
  int _cacheBytes = 0;

  final Map<String, _Batch> _batches = <String, _Batch>{};

  /// True when [pageIndex] is already in memory, so a widget can paint it
  /// without a frame of placeholder.
  RasteredPage? peek(File pdf, int pageIndex) =>
      _cache[_key(_documentKey(pdf), pageIndex)];

  /// Renders one page, batching with any other request made in the same frame.
  ///
  /// Returns null rather than throwing when the page cannot be rendered — an
  /// unrenderable page should show a placeholder tile, not take down the grid.
  Future<RasteredPage?> page(File pdf, int pageIndex) {
    final String docKey = _documentKey(pdf);
    final RasteredPage? cached = _cache[_key(docKey, pageIndex)];
    if (cached != null) {
      _touch(_key(docKey, pageIndex));
      return Future<RasteredPage?>.value(cached);
    }

    final _Batch batch = _batches.putIfAbsent(docKey, () => _Batch(pdf));
    final Completer<RasteredPage?> completer = batch.waiters[pageIndex] ??=
        Completer<RasteredPage?>();

    batch.timer ??= Timer(_batchWindow, () => unawaited(_flush(docKey)));
    return completer.future;
  }

  /// Drops every cached page of [pdf]. Called after a tool rewrites a document
  /// in place, which nothing in Phase 3 does — but Phase 5 will.
  void invalidate(File pdf) {
    final String prefix = '${_documentKey(pdf)}#';
    final List<String> stale = _cache.keys
        .where((String k) => k.startsWith(prefix))
        .toList();
    for (final String key in stale) {
      _cacheBytes -= _cache.remove(key)?.png.lengthInBytes ?? 0;
    }
  }

  void clear() {
    _cache.clear();
    _cacheBytes = 0;
  }

  /// Cancels pending work. Call from the owning provider's dispose so a screen
  /// that is torn down mid-scroll does not keep rendering.
  void dispose() {
    for (final _Batch batch in _batches.values) {
      batch.timer?.cancel();
      for (final Completer<RasteredPage?> waiter in batch.waiters.values) {
        if (!waiter.isCompleted) waiter.complete(null);
      }
    }
    _batches.clear();
    clear();
  }

  // -------------------------------------------------------------------------

  Future<void> _flush(String docKey) async {
    final _Batch? batch = _batches.remove(docKey);
    if (batch == null) return;
    batch.timer?.cancel();

    final List<int> requested = batch.waiters.keys.toList()..sort();
    final List<int> wanted = requested.take(_maxBatchSize).toList();

    // Anything past the batch ceiling is re-queued rather than dropped, so a
    // fast scroll through a long document still resolves every tile.
    for (final int overflow in requested.skip(_maxBatchSize)) {
      final Completer<RasteredPage?> waiter = batch.waiters[overflow]!;
      unawaited(
        page(batch.file, overflow).then((RasteredPage? result) {
          if (!waiter.isCompleted) waiter.complete(result);
        }),
      );
    }

    try {
      if (!batch.file.existsSync()) {
        _completeRemaining(batch, wanted);
        return;
      }

      final Uint8List bytes = await batch.file.readAsBytes();
      int cursor = 0;

      await for (final PdfRaster raster in Printing.raster(
        bytes,
        pages: wanted,
        dpi: dpi,
      )) {
        if (cursor >= wanted.length) break;

        // `PdfRaster` carries no page number, so results are matched against
        // the ascending list that was requested. That holds because the
        // platform side rasterises the given pages in the order supplied.
        final int pageIndex = wanted[cursor++];
        final RasteredPage rendered = RasteredPage(
          pageIndex: pageIndex,
          png: await raster.toPng(),
          width: raster.width,
          height: raster.height,
        );

        _store(_key(docKey, pageIndex), rendered);
        final Completer<RasteredPage?>? waiter = batch.waiters[pageIndex];
        if (waiter != null && !waiter.isCompleted) waiter.complete(rendered);
      }
    } catch (error) {
      AppLogger.debug('Page raster failed for ${batch.file.path}', data: error);
    } finally {
      _completeRemaining(batch, wanted);
    }
  }

  /// Completes anything the render did not produce, so no tile waits forever.
  void _completeRemaining(_Batch batch, List<int> wanted) {
    for (final int index in wanted) {
      final Completer<RasteredPage?>? waiter = batch.waiters[index];
      if (waiter != null && !waiter.isCompleted) waiter.complete(null);
    }
  }

  void _store(String key, RasteredPage page) {
    final RasteredPage? previous = _cache.remove(key);
    if (previous != null) _cacheBytes -= previous.png.lengthInBytes;

    _cache[key] = page;
    _cacheBytes += page.png.lengthInBytes;

    while (_cacheBytes > cacheBudgetBytes && _cache.length > 1) {
      final String oldest = _cache.keys.first;
      _cacheBytes -= _cache.remove(oldest)?.png.lengthInBytes ?? 0;
    }
  }

  /// Moves an entry to the most-recent end of the insertion-ordered map.
  void _touch(String key) {
    final RasteredPage? entry = _cache.remove(key);
    if (entry != null) _cache[key] = entry;
  }

  static String _key(String docKey, int pageIndex) => '$docKey#$pageIndex';

  /// Identifies a document by path *and* its current bytes, so output written
  /// over a path the cache has seen before does not serve the old render.
  static String _documentKey(File file) {
    try {
      final FileStat stat = file.statSync();
      return '${file.path}|${stat.size}|${stat.modified.microsecondsSinceEpoch}';
    } on FileSystemException {
      return file.path;
    }
  }
}

class _Batch {
  _Batch(this.file);

  final File file;
  final Map<int, Completer<RasteredPage?>> waiters =
      <int, Completer<RasteredPage?>>{};
  Timer? timer;
}
