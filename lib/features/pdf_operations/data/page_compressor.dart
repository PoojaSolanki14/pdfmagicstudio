import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/services/isolate_runner.dart';
import '../domain/compression.dart';

/// A page rendered and re-encoded, waiting to become a page again.
@immutable
class CompressedPage {
  const CompressedPage({required this.pageIndex, required this.path});

  final int pageIndex;

  /// A JPEG on disk, in the orientation a reader sees.
  final String path;
}

/// Renders each page and re-encodes it as a JPEG.
///
/// The first half of lossy compression, and it lives on this side of the
/// isolate boundary for the same reason [PageFlattener] does: the rasteriser is
/// a platform channel — `PdfRenderer` on Android, CoreGraphics on iOS — and a
/// Dart isolate cannot reach one.
///
/// **Why this is not just [PageFlattener] with a dpi argument.** Redaction
/// renders the handful of pages someone drew a box on. Compression renders
/// *every* page, and a 300-page document at 150 dpi is roughly 3 GB of PNG if
/// the renders are kept as renders. So each page is encoded to JPEG immediately
/// and only the JPEG is written — one page's pixels exist at a time, and the
/// scratch directory holds the output rather than the input.
///
/// The encode itself runs in a short-lived isolate per page. JPEG-encoding an
/// A4 page at 150 dpi costs tens of milliseconds; doing three hundred of them on
/// the platform thread would drop frames for the whole run, and the isolate's
/// spawn cost is small beside the encode it is there to move.
class PageCompressor {
  PageCompressor(this._fileSystem);

  final FileSystemService _fileSystem;

  /// Renders every page of [pdf] at the resolution [settings] asks for.
  ///
  /// A page that will not render is *omitted*. The caller must treat a short
  /// result as a failure — see [CompressionRender.isComplete] — because a
  /// document that came back with three of its forty pages is not a compressed
  /// document, it is a lost one.
  ///
  /// There is no password parameter, and that is a real limit rather than an
  /// oversight: the platform rasterisers take bytes and nothing else, so an
  /// encrypted document cannot be rendered even when the user has told us the
  /// password. The repository turns that into an answer the user can act on
  /// before any work starts.
  Future<CompressionRender> render(
    File pdf, {
    required int pageCount,
    required CompressionSettings settings,
    void Function(JobProgress progress)? onProgress,
  }) async {
    final Directory scratch = await _fileSystem.tempSubdirectory(
      prefix: 'compress',
    );

    if (pageCount < 1 || !pdf.existsSync() || !settings.isLossy) {
      return CompressionRender(
        pages: const <CompressedPage>[],
        requested: pageCount,
        scratch: scratch,
      );
    }

    final Uint8List bytes = await pdf.readAsBytes();
    final List<CompressedPage> done = <CompressedPage>[];

    for (int index = 0; index < pageCount; index++) {
      onProgress?.call(
        JobProgress(
          // Rendering is the slow half, so it owns the first 70% of the bar
          // rather than finishing at 100% and leaving the user watching a full
          // bar while the document is still being assembled.
          fraction: (index / pageCount) * 0.7,
          label: 'Compressing page ${index + 1} of $pageCount',
          step: index + 1,
          total: pageCount,
        ),
      );

      final CompressedPage? page = await _renderOne(
        bytes: bytes,
        pageIndex: index,
        directory: scratch,
        settings: settings,
      );
      if (page != null) done.add(page);
    }

    return CompressionRender(
      pages: done,
      requested: pageCount,
      scratch: scratch,
    );
  }

  Future<CompressedPage?> _renderOne({
    required Uint8List bytes,
    required int pageIndex,
    required Directory directory,
    required CompressionSettings settings,
  }) async {
    try {
      PdfRaster? raster;
      await for (final PdfRaster page in Printing.raster(
        bytes,
        pages: <int>[pageIndex],
        dpi: settings.level.dpi.toDouble(),
      )) {
        raster = page;
        break;
      }

      if (raster == null || raster.width == 0 || raster.height == 0) {
        return null;
      }

      final Uint8List? jpeg = await compute(
        encodeRasterAsJpeg,
        RasterEncodeRequest(
          pixels: raster.pixels,
          width: raster.width,
          height: raster.height,
          quality: settings.level.jpegQuality,
          greyscale: settings.isGreyscaleApplied,
        ),
        debugLabel: 'jpeg-encode',
      );
      if (jpeg == null) return null;

      final File target = File(p.join(directory.path, 'page_$pageIndex.jpg'));
      await target.writeAsBytes(jpeg, flush: true);

      return CompressedPage(pageIndex: pageIndex, path: target.path);
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not render page ${pageIndex + 1} for compression',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}

/// Raw pixels on their way to a JPEG.
///
/// Primitive and sendable, like every other isolate argument in this feature.
@immutable
class RasterEncodeRequest {
  const RasterEncodeRequest({
    required this.pixels,
    required this.width,
    required this.height,
    required this.quality,
    required this.greyscale,
  });

  /// RGBA, four bytes per pixel — what `PdfRaster` hands back.
  final Uint8List pixels;

  final int width;
  final int height;

  /// 0–100.
  final int quality;

  final bool greyscale;
}

/// Encodes a rendered page as a JPEG. Top-level so it can cross to an isolate.
///
/// Returns null rather than throwing: a page that will not encode is a page the
/// caller must drop, and an uncaught throw here would take the whole run with
/// it.
Uint8List? encodeRasterAsJpeg(RasterEncodeRequest request) {
  try {
    img.Image image = img.Image.fromBytes(
      width: request.width,
      height: request.height,
      bytes: request.pixels.buffer,
      numChannels: 4,
    );

    // Before the encode, not after: greyscaling a JPEG would mean decoding it
    // again, and the second encode would cost a generation of quality for a
    // result the first one could have produced directly.
    if (request.greyscale) image = img.grayscale(image);

    return img.encodeJpg(image, quality: request.quality);
  } catch (_) {
    return null;
  }
}

/// What a compression render produced, and what it was asked for.
///
/// The two counts stay apart for the same reason they do in `FlattenResult`:
/// the difference between them is the number of pages that would silently
/// vanish from the output if the caller did not check.
@immutable
class CompressionRender {
  const CompressionRender({
    required this.pages,
    required this.requested,
    required this.scratch,
  });

  final List<CompressedPage> pages;
  final int requested;

  /// Where the JPEGs live. The caller deletes it once the job is done.
  final Directory scratch;

  bool get isComplete => pages.length == requested && requested > 0;
}
