import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/services/isolate_runner.dart';

/// One page rendered to a file, ready to be rebuilt from.
@immutable
class FlattenedPage {
  const FlattenedPage({
    required this.pageIndex,
    required this.path,
    required this.width,
    required this.height,
  });

  final int pageIndex;
  final String path;
  final int width;
  final int height;
}

/// Renders pages to bitmaps so a tool can rebuild them.
///
/// Only redaction needs this today, and it needs it for a reason no other tool
/// has: removing content from a page means replacing the page, and there is no
/// way to replace one without first having its pixels.
///
/// **This cannot run in an isolate.** The rasteriser is a platform channel —
/// `PdfRenderer` on Android, CoreGraphics on iOS — and a Dart isolate has no
/// access to one. It is the same constraint OCR works under, and it stays
/// responsive for the same reason: the native side does the rendering on its
/// own background threads, so only the marshalling happens on the platform
/// thread.
class PageFlattener {
  PageFlattener(this._fileSystem);

  final FileSystemService _fileSystem;

  /// 200dpi. A redacted page becomes an image, so this is the resolution the
  /// user is left reading at — below about 150 the text starts to look like a
  /// bad fax, and above 200 the page costs megabytes for detail a phone screen
  /// cannot show. It matches the OCR rasteriser, which is not a coincidence:
  /// both are "good enough to read the page as a picture".
  static const double dpi = 200;

  /// Renders [pageIndices] of [pdf] into a fresh temporary directory.
  ///
  /// Pages are rendered one at a time rather than in a single call: a 200dpi A4
  /// page decodes to roughly 15 MB, and a redaction spanning twenty pages would
  /// otherwise hold all of them at once.
  ///
  /// A page that fails to render is *omitted*, and the caller is expected to
  /// treat a short result as a failure — see the note on [FlattenResult].
  Future<FlattenResult> render(
    File pdf, {
    required List<int> pageIndices,
    void Function(JobProgress progress)? onProgress,
  }) async {
    final Directory scratch = await _fileSystem.tempSubdirectory(
      prefix: 'flatten',
    );

    if (pageIndices.isEmpty || !pdf.existsSync()) {
      return FlattenResult(
        pages: const <FlattenedPage>[],
        requested: pageIndices.length,
        scratch: scratch,
      );
    }

    final Uint8List bytes = await pdf.readAsBytes();
    final List<FlattenedPage> rendered = <FlattenedPage>[];

    for (int done = 0; done < pageIndices.length; done++) {
      final int pageIndex = pageIndices[done];
      onProgress?.call(
        JobProgress(
          fraction: done / pageIndices.length,
          label: 'Rendering page ${pageIndex + 1}',
          step: done + 1,
          total: pageIndices.length,
        ),
      );

      final FlattenedPage? page = await _renderOne(
        bytes: bytes,
        pageIndex: pageIndex,
        directory: scratch,
      );
      if (page != null) rendered.add(page);
    }

    return FlattenResult(
      pages: rendered,
      requested: pageIndices.length,
      scratch: scratch,
    );
  }

  Future<FlattenedPage?> _renderOne({
    required Uint8List bytes,
    required int pageIndex,
    required Directory directory,
  }) async {
    try {
      // One page was requested, so the stream yields at most one raster.
      // Breaking rather than awaiting `.first` avoids throwing when the page
      // fails to render and the stream closes empty.
      PdfRaster? raster;
      await for (final PdfRaster page in Printing.raster(
        bytes,
        pages: <int>[pageIndex],
        dpi: dpi,
      )) {
        raster = page;
        break;
      }

      if (raster == null || raster.width == 0 || raster.height == 0) {
        return null;
      }

      final File target = File(p.join(directory.path, 'page_$pageIndex.png'));
      await target.writeAsBytes(await raster.toPng(), flush: true);

      return FlattenedPage(
        pageIndex: pageIndex,
        path: target.path,
        width: raster.width,
        height: raster.height,
      );
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not render page ${pageIndex + 1} for flattening',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}

/// What a flattening pass produced, and what it was asked for.
///
/// The two counts are kept apart deliberately. A caller that redacts must
/// insist on [isComplete]: a page that failed to render would otherwise be
/// copied into the output with its content intact, producing a document that
/// looks redacted and is not. That is the one failure mode of this feature that
/// must never be silent.
@immutable
class FlattenResult {
  const FlattenResult({
    required this.pages,
    required this.requested,
    required this.scratch,
  });

  final List<FlattenedPage> pages;
  final int requested;

  /// Where the renders live. The caller deletes it once the job is done.
  final Directory scratch;

  bool get isComplete => pages.length == requested && requested > 0;
}
