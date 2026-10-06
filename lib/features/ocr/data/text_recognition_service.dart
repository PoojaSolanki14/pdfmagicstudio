import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:printing/printing.dart';

import '../../../core/error/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/services/isolate_runner.dart';
import '../domain/ocr_result.dart';

/// Runs ML Kit text recognition over the pages of a PDF.
///
/// Two constraints shape everything here:
///
///  * **ML Kit takes images, not PDFs.** Each page is rasterised first, through
///    the same native renderer the thumbnails use. The resolution is a real
///    trade-off — see [_dpi].
///  * **ML Kit is a platform channel, so it cannot run in a Dart isolate.**
///    `IsolateRunner` is unusable here. That is fine in practice: both the
///    rasteriser and the recogniser do their work on native background threads
///    and only the marshalling happens on the platform thread, so the UI stays
///    responsive without any isolate of ours.
///
/// The consequence worth knowing is that this is the one long-running operation
/// in the app that is not cancellable mid-page.
class TextRecognitionService {
  TextRecognitionService(this._fileSystem);

  final FileSystemService _fileSystem;

  /// 200dpi. Below about 150 the recogniser starts dropping 8pt footnotes; much
  /// above 200 the accuracy gain is negligible and every page costs
  /// proportionally more memory and time. A 40-page document at 200dpi is
  /// roughly 1700×2200 per page, which ML Kit handles comfortably.
  static const double _dpi = 200;

  /// Recognises text across [pageIndices] of [pdf].
  ///
  /// Pages are processed one at a time and reported through [onProgress]; a
  /// page that fails to rasterise or recognise contributes no blocks rather
  /// than aborting the run, because one bad page out of forty should not cost
  /// the other thirty-nine.
  Future<List<OcrBlock>> recognise(
    File pdf, {
    required List<int> pageIndices,
    OcrScript script = OcrScript.latin,
    void Function(JobProgress progress)? onProgress,
  }) async {
    if (!pdf.existsSync()) {
      throw const StorageFailure(message: 'That file no longer exists.');
    }
    if (pageIndices.isEmpty) return const <OcrBlock>[];

    final TextRecognizer recogniser = TextRecognizer(
      script: _scriptFor(script),
    );
    final List<OcrBlock> blocks = <OcrBlock>[];
    final Uint8List bytes = await pdf.readAsBytes();

    try {
      int done = 0;
      for (final int pageIndex in pageIndices) {
        onProgress?.call(
          JobProgress(
            fraction: done / pageIndices.length,
            label: 'Reading page ${pageIndex + 1}',
            step: done + 1,
            total: pageIndices.length,
          ),
        );

        blocks.addAll(
          await _recognisePage(
            bytes: bytes,
            pageIndex: pageIndex,
            recogniser: recogniser,
          ),
        );
        done++;
      }

      onProgress?.call(const JobProgress(fraction: 1, label: 'Finishing up'));
      return blocks;
    } finally {
      // The native recogniser holds a model in memory until it is closed.
      await recogniser.close();
    }
  }

  /// Rasterises one page and recognises it.
  Future<List<OcrBlock>> _recognisePage({
    required Uint8List bytes,
    required int pageIndex,
    required TextRecognizer recogniser,
  }) async {
    File? scratch;
    try {
      // One page was requested, so the stream yields at most one raster.
      // Breaking rather than awaiting `.first` avoids throwing when the page
      // fails to render and the stream closes empty.
      PdfRaster? raster;
      await for (final PdfRaster page in Printing.raster(
        bytes,
        pages: <int>[pageIndex],
        dpi: _dpi,
      )) {
        raster = page;
        break;
      }

      if (raster == null || raster.width == 0 || raster.height == 0) {
        return const <OcrBlock>[];
      }

      // `InputImage.fromBytes` needs a platform-specific pixel format and
      // row stride that differ between Android and iOS. Handing ML Kit a PNG
      // on disk sidesteps the whole question, and the write is cheap next to
      // the inference.
      scratch = _fileSystem.tempFile(extension: '.png', prefix: 'ocr');
      await scratch.writeAsBytes(await raster.toPng(), flush: true);

      final RecognizedText recognised = await recogniser.processImage(
        InputImage.fromFilePath(scratch.path),
      );

      return _toBlocks(
        recognised,
        pageIndex: pageIndex,
        rasterWidth: raster.width.toDouble(),
        rasterHeight: raster.height.toDouble(),
      );
    } catch (error, stackTrace) {
      AppLogger.warn(
        'OCR failed on page ${pageIndex + 1}',
        error: error,
        stackTrace: stackTrace,
      );
      return const <OcrBlock>[];
    } finally {
      await _fileSystem.deleteQuietly(scratch);
    }
  }

  /// Converts ML Kit's pixel geometry into normalised page geometry.
  static List<OcrBlock> _toBlocks(
    RecognizedText recognised, {
    required int pageIndex,
    required double rasterWidth,
    required double rasterHeight,
  }) {
    final List<OcrBlock> blocks = <OcrBlock>[];

    for (final TextBlock block in recognised.blocks) {
      // Lines, not blocks, are the unit stored. A block can span a whole
      // column, and a text layer drawn at block granularity would put one long
      // string across the page — selectable, but selecting it would highlight
      // the wrong region and copying it would lose the line breaks.
      for (final TextLine line in block.lines) {
        if (line.text.trim().isEmpty) continue;

        blocks.add(
          OcrBlock(
            text: line.text,
            pageIndex: pageIndex,
            bounds: _normalise(line.boundingBox, rasterWidth, rasterHeight),
            confidence: line.confidence ?? 0,
            languages: List<String>.unmodifiable(block.recognizedLanguages),
          ),
        );
      }
    }

    return blocks;
  }

  static Rect _normalise(Rect pixels, double width, double height) {
    if (width <= 0 || height <= 0) return Rect.zero;
    return Rect.fromLTRB(
      (pixels.left / width).clamp(0.0, 1.0),
      (pixels.top / height).clamp(0.0, 1.0),
      (pixels.right / width).clamp(0.0, 1.0),
      (pixels.bottom / height).clamp(0.0, 1.0),
    );
  }

  static TextRecognitionScript _scriptFor(OcrScript script) => switch (script) {
    OcrScript.latin => TextRecognitionScript.latin,
    OcrScript.chinese => TextRecognitionScript.chinese,
    OcrScript.devanagari => TextRecognitionScript.devanagiri,
    OcrScript.japanese => TextRecognitionScript.japanese,
    OcrScript.korean => TextRecognitionScript.korean,
  };
}
