import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/services/isolate_runner.dart';
import '../domain/conversion.dart';

/// One page written out as an image file.
@immutable
class ExportedPage {
  const ExportedPage({
    required this.pageIndex,
    required this.file,
    required this.width,
    required this.height,
  });

  /// Zero-based index in the source document.
  final int pageIndex;

  final File file;

  /// Pixel dimensions of what was written, for the screen's summary.
  final int width;
  final int height;
}

/// Renders pages and writes each one out as a JPEG or PNG.
///
/// Lives on this side of the isolate boundary for the reason [PageCompressor]
/// does: the rasteriser is a platform channel — `PdfRenderer` on Android,
/// CoreGraphics on iOS — and a Dart isolate cannot reach one. The *encode* does
/// cross into an isolate, one page at a time, because encoding an A4 page at
/// 300 dpi is tens of milliseconds of pure CPU and three hundred of them on the
/// platform thread would drop frames for the whole run.
///
/// **Why this is not [PageCompressor] with a format argument.** Compression
/// renders every page to feed them straight back into one PDF, so its output is
/// scratch, its names do not matter and its quality is dictated by a compression
/// level. This writes files the *user* keeps: they go to the output directory,
/// they are numbered so a directory listing sorts correctly, and the format and
/// quality are the user's choice. Merging the two would mean a class with a
/// scratch mode and a keep mode, which is two classes wearing one name.
///
/// **There is no password parameter, and that is a real limit.** The platform
/// rasterisers take bytes and nothing else, so an encrypted document cannot be
/// rendered even by someone who has already unlocked it here. The repository
/// turns that into an answer the user can act on before any work starts.
class PageImageExporter {
  PageImageExporter(this._fileSystem);

  final FileSystemService _fileSystem;

  /// Renders [pageIndices] of [pdf] into [settings.format] files.
  ///
  /// Pages that will not render are *omitted*, and the caller must treat a short
  /// result as a failure — see [PageImageExport.isComplete]. An export that came
  /// back with 37 of 40 pages is not an export, it is a silent hole in the
  /// middle of someone's document.
  ///
  /// [stem] names the files: `Report — page 3.jpg`. Numbering is one-based and
  /// follows the *source* page, not the position in the export, so a selection
  /// of pages 8–10 produces files named 8, 9 and 10 rather than 1, 2 and 3.
  Future<PageImageExport> export(
    File pdf, {
    required List<int> pageIndices,
    required ImageExportSettings settings,
    required String stem,
    void Function(JobProgress progress)? onProgress,
  }) async {
    final Directory scratch = await _fileSystem.tempSubdirectory(
      prefix: 'export',
    );

    if (pageIndices.isEmpty || !pdf.existsSync()) {
      return PageImageExport(
        pages: const <ExportedPage>[],
        requested: pageIndices.length,
        scratch: scratch,
      );
    }

    final Uint8List bytes = await pdf.readAsBytes();
    final List<ExportedPage> done = <ExportedPage>[];
    final int total = pageIndices.length;

    for (int position = 0; position < total; position++) {
      final int pageIndex = pageIndices[position];

      onProgress?.call(
        JobProgress(
          fraction: position / total,
          label: 'Rendering page ${pageIndex + 1} of ${total > 1 ? total : 1}',
          step: position + 1,
          total: total,
        ),
      );

      final ExportedPage? page = await _exportOne(
        bytes: bytes,
        pageIndex: pageIndex,
        directory: scratch,
        settings: settings,
        stem: stem,
      );
      if (page != null) done.add(page);
    }

    return PageImageExport(pages: done, requested: total, scratch: scratch);
  }

  Future<ExportedPage?> _exportOne({
    required Uint8List bytes,
    required int pageIndex,
    required Directory directory,
    required ImageExportSettings settings,
    required String stem,
  }) async {
    try {
      PdfRaster? raster;
      await for (final PdfRaster page in Printing.raster(
        bytes,
        pages: <int>[pageIndex],
        dpi: settings.resolution.dpi.toDouble(),
      )) {
        raster = page;
        break;
      }

      if (raster == null || raster.width == 0 || raster.height == 0) {
        return null;
      }

      final Uint8List? encoded = await compute(
        encodePageImage,
        PageEncodeRequest(
          pixels: raster.pixels,
          width: raster.width,
          height: raster.height,
          asPng: settings.format == ImageFormat.png,
          quality: settings.effectiveQuality,
          greyscale: settings.greyscale,
        ),
        debugLabel: 'page-image-encode',
      );
      if (encoded == null) return null;

      // Written into scratch first and moved by the repository, so a run that
      // fails half-way leaves nothing in the user's output directory.
      final File target = File(
        p.join(
          directory.path,
          '${_pad(pageIndex + 1)}_$stem.${settings.format.extension}',
        ),
      );
      await target.writeAsBytes(encoded, flush: true);

      return ExportedPage(
        pageIndex: pageIndex,
        file: target,
        width: raster.width,
        height: raster.height,
      );
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not export page ${pageIndex + 1} as an image',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Zero-pads the scratch name so the directory sorts in page order while the
  /// job is running. The user-facing name is built by the repository.
  static String _pad(int page) => page.toString().padLeft(4, '0');
}

/// Raw pixels on their way to a file. Primitive and sendable, like every other
/// isolate argument in this app.
@immutable
class PageEncodeRequest {
  const PageEncodeRequest({
    required this.pixels,
    required this.width,
    required this.height,
    required this.asPng,
    required this.quality,
    required this.greyscale,
  });

  /// RGBA, four bytes per pixel — what `PdfRaster` hands back.
  final Uint8List pixels;

  final int width;
  final int height;
  final bool asPng;

  /// 0–100. Ignored when [asPng] is set.
  final int quality;

  final bool greyscale;
}

/// Encodes a rendered page. Top-level so it can cross to an isolate.
///
/// Returns null rather than throwing: a page that will not encode is a page the
/// caller must count as missing, and an uncaught throw here would take the whole
/// run with it.
Uint8List? encodePageImage(PageEncodeRequest request) {
  try {
    img.Image image = img.Image.fromBytes(
      width: request.width,
      height: request.height,
      bytes: request.pixels.buffer,
      numChannels: 4,
    );

    // Before the encode rather than after. Greyscaling an encoded JPEG means
    // decoding it again, and the second encode costs a generation of quality
    // for a result the first one could have produced directly.
    if (request.greyscale) image = img.grayscale(image);

    return request.asPng
        ? img.encodePng(image)
        : img.encodeJpg(image, quality: request.quality);
  } catch (_) {
    return null;
  }
}

/// What an export produced, and what it was asked for.
///
/// The two counts stay apart for the same reason they do in [CompressionRender]:
/// the difference between them is the number of pages that would silently vanish
/// from the result if the caller did not check.
@immutable
class PageImageExport {
  const PageImageExport({
    required this.pages,
    required this.requested,
    required this.scratch,
  });

  final List<ExportedPage> pages;
  final int requested;

  /// Where the files live until the repository moves them. The caller deletes
  /// it once the job is done.
  final Directory scratch;

  bool get isComplete => pages.length == requested && requested > 0;

  int get missingCount => requested - pages.length;
}
