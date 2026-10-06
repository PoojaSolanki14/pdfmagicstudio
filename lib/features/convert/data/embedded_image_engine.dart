import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../../core/services/isolate_runner.dart';
import '../../pdf_operations/data/pdf_engine.dart';
import 'pdf_image_streams.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------

@immutable
class ExtractImagesRequest {
  const ExtractImagesRequest({
    required this.sourcePath,
    required this.outputDirectoryPath,
    required this.stem,
  });

  final String sourcePath;

  /// A scratch directory. The repository moves what lands here into the output
  /// folder, so a run that fails half-way leaves nothing behind for the user to
  /// clear up.
  final String outputDirectoryPath;

  /// Stem for the written files: `Report — image 3.jpg`.
  final String stem;
}

/// What an extraction found.
@immutable
class EmbeddedImageOutcome {
  const EmbeddedImageOutcome({
    required this.engine,
    this.extracted = 0,
    this.unsupported = 0,
    this.trivial = 0,
  });

  const EmbeddedImageOutcome.failed(this.engine)
    : extracted = 0,
      unsupported = 0,
      trivial = 0;

  final EngineOutcome engine;

  final int extracted;

  /// Images found and identified but in an encoding this cannot decode. Reported
  /// rather than hidden: "we got 3 of 11" is a usable answer, and "we got 3" when
  /// there were 11 is not.
  final int unsupported;

  /// Rules, spacers and gradient strips below [PdfImageStream.minimumEdge].
  /// Counted so the summary can say why a page visibly full of graphics produced
  /// two files, but not treated as a failure — nobody wants a 1×3 sliver.
  final int trivial;

  int get found => extracted + unsupported + trivial;
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

/// Writes out the images embedded in a PDF.
///
/// The parsing lives in `pdf_image_streams.dart`, which explains why raw byte
/// work is the only route available and what it refuses to guess at. This is the
/// part that turns located streams into files:
///
///  * a JPEG stream is written byte-for-byte, so the file the user gets is the
///    file the document's author embedded — no re-encode, no generation loss;
///  * a deflate stream is inflated, un-predicted and re-encoded as PNG, which is
///    lossless, so the pixels are exact even though the container changed;
///  * anything else is counted as unsupported and reported.
///
/// **An encrypted document cannot be read here at all,** and that is checked
/// before any parsing starts. Stream data in an encrypted PDF is ciphertext, so
/// the inflate would fail and the JPEG passthrough would silently write files
/// full of noise — the one outcome worse than refusing.
EmbeddedImageOutcome runExtractImagesJob(IsolateJob<ExtractImagesRequest> job) {
  final ExtractImagesRequest request = job.argument;
  final File source = File(request.sourcePath);

  if (!source.existsSync()) {
    return const EmbeddedImageOutcome.failed(
      EngineOutcome.failure(EngineError.sourceMissing),
    );
  }

  final Uint8List bytes;
  try {
    bytes = source.readAsBytesSync();
  } catch (_) {
    return const EmbeddedImageOutcome.failed(
      EngineOutcome.failure(EngineError.sourceMissing),
    );
  }
  if (bytes.isEmpty) {
    return const EmbeddedImageOutcome.failed(
      EngineOutcome.failure(EngineError.corruptDocument),
    );
  }

  if (looksEncrypted(bytes)) {
    return const EmbeddedImageOutcome.failed(
      EngineOutcome.failure(
        EngineError.passwordRequired,
        detail: 'trailer declares /Encrypt',
      ),
    );
  }

  job.report(
    const JobProgress(fraction: 0.1, label: 'Looking for embedded images'),
  );

  final List<PdfImageStream> streams;
  try {
    streams = findImageStreams(bytes);
  } catch (error) {
    return EmbeddedImageOutcome.failed(
      EngineOutcome.failure(
        EngineError.corruptDocument,
        detail: error.toString(),
      ),
    );
  }

  if (streams.isEmpty) {
    return const EmbeddedImageOutcome.failed(
      EngineOutcome.failure(
        EngineError.emptyResult,
        detail: 'no image XObjects',
      ),
    );
  }

  final Directory directory = Directory(request.outputDirectoryPath);
  try {
    directory.createSync(recursive: true);
  } catch (_) {
    return const EmbeddedImageOutcome.failed(
      EngineOutcome.failure(EngineError.writeFailed),
    );
  }

  final List<String> written = <String>[];
  int unsupported = 0;
  int trivial = 0;
  final int total = streams.length;

  for (int i = 0; i < total; i++) {
    final PdfImageStream stream = streams[i];

    job.report(
      JobProgress(
        fraction: 0.15 + (i / total) * 0.8,
        label: 'Saving image ${i + 1} of $total',
        step: i + 1,
        total: total,
      ),
    );

    if (!stream.isWorthExtracting) {
      trivial++;
      continue;
    }

    final String? path = _writeOne(stream, directory, request.stem, i + 1);
    if (path == null) {
      unsupported++;
    } else {
      written.add(path);
    }
  }

  if (written.isEmpty) {
    // Every image was found and none could be written. `corruptDocument` would
    // be a lie — the document is fine, its images are in encodings this cannot
    // read — so the distinct code lets the repository say which it was.
    return EmbeddedImageOutcome(
      engine: const EngineOutcome.failure(
        EngineError.emptyResult,
        detail: 'images found but none extractable',
      ),
      unsupported: unsupported,
      trivial: trivial,
    );
  }

  return EmbeddedImageOutcome(
    engine: EngineOutcome.success(outputPaths: written),
    extracted: written.length,
    unsupported: unsupported,
    trivial: trivial,
  );
}

/// Writes one image, returning its path or null when it cannot be decoded.
String? _writeOne(
  PdfImageStream stream,
  Directory directory,
  String stem,
  int ordinal,
) {
  try {
    final _Decoded? decoded = switch (stream.codec) {
      // Byte-for-byte. A JPEG inside a PDF is a whole JPEG file, so this is both
      // the fastest path and the only one that cannot alter a pixel.
      ImageStreamCodec.jpeg => _Decoded('jpg', stream.data),
      ImageStreamCodec.flate || ImageStreamCodec.raw => _samplesToPng(stream),
      ImageStreamCodec.unsupported => null,
    };

    if (decoded == null || decoded.bytes.isEmpty) return null;

    final File target = File(
      p.join(
        directory.path,
        '${ordinal.toString().padLeft(3, '0')}_$stem.${decoded.extension}',
      ),
    )..writeAsBytesSync(decoded.bytes, flush: true);
    return target.path;
  } catch (_) {
    // One unreadable image must not cost the others. The caller counts it.
    return null;
  }
}

@immutable
class _Decoded {
  const _Decoded(this.extension, this.bytes);

  final String extension;
  final Uint8List bytes;
}

/// Turns stored samples into a PNG.
///
/// Returns null for any shape not fully understood, which is the whole design:
/// an indexed palette, a 12-bit sample, an unrecognised predictor. Each of those
/// could be turned into *an* image, and it would be the wrong one.
_Decoded? _samplesToPng(PdfImageStream stream) {
  if (stream.colourSpace == ImageColourSpace.unsupported) return null;
  if (stream.data.isEmpty) return null;

  final Uint8List? inflated = stream.codec.isDeflated
      ? inflateStream(stream.data)
      : stream.data;
  if (inflated == null || inflated.isEmpty) return null;

  final int channels = stream.colourSpace.channels;
  final int bits = stream.bitsPerComponent;

  Uint8List samples = inflated;

  // Prediction is applied to the *encoded* sample stream, so it has to come off
  // before the bytes mean anything. Values 10–15 are PNG's per-row filters;
  // 2 is TIFF's horizontal differencing, which is not implemented and so is
  // refused rather than approximated.
  if (stream.predictor >= 10) {
    final int columns = stream.predictorColumns > 0
        ? stream.predictorColumns
        : stream.width;
    final int bytesPerRow = (columns * channels * bits + 7) ~/ 8;
    final int bytesPerPixel = (channels * bits + 7) ~/ 8;

    final Uint8List? unpredicted = undoPngPrediction(
      samples,
      bytesPerRow: bytesPerRow,
      bytesPerPixel: bytesPerPixel,
    );
    if (unpredicted == null) return null;
    samples = unpredicted;
  } else if (stream.predictor == 2) {
    return null;
  }

  // Sub-byte depths are greyscale in practice — a bitonal scan. Anything else at
  // those depths would be indexed, which is already refused above.
  if (bits != 8) {
    if (stream.colourSpace != ImageColourSpace.gray) return null;
    final Uint8List? expanded = expandSubByteGrey(
      samples,
      width: stream.width,
      height: stream.height,
      bitsPerComponent: bits,
    );
    if (expanded == null) return null;
    samples = expanded;
  }

  int outChannels = channels;
  if (stream.colourSpace == ImageColourSpace.cmyk) {
    samples = cmykToRgb(samples);
    outChannels = 3;
  }

  final int expected = stream.width * stream.height * outChannels;
  if (samples.length < expected) return null;

  // A stream may carry padding past the last row; the extra bytes are not pixels
  // and `Image.fromBytes` would read them as the start of another one.
  final Uint8List exact = samples.length == expected
      ? samples
      : Uint8List.sublistView(samples, 0, expected);

  final img.Image image = img.Image.fromBytes(
    width: stream.width,
    height: stream.height,
    bytes: exact.buffer,
    bytesOffset: exact.offsetInBytes,
    numChannels: outChannels,
  );

  return _Decoded('png', img.encodePng(image));
}

/// True when the document's trailer declares an `/Encrypt` dictionary.
///
/// A cheap, deliberately conservative check on the raw bytes. A false positive
/// costs a refusal on a document that would have worked; a false negative costs
/// a folder of files full of noise. The asymmetry decides which way to lean.
///
/// Public for testing.
bool looksEncrypted(Uint8List bytes) {
  // The trailer is at the end. Scanning the last 4 KB catches it in a
  // conventional file and in one with a cross-reference stream, without paying
  // to walk a 200 MB document.
  const int window = 4096;
  final int from = bytes.length > window ? bytes.length - window : 0;
  final String tail = String.fromCharCodes(Uint8List.sublistView(bytes, from));
  if (tail.contains('/Encrypt')) return true;

  // A linearised document repeats its trailer at the front.
  final int headLimit = bytes.length < window ? bytes.length : window;
  final String head = String.fromCharCodes(
    Uint8List.sublistView(bytes, 0, headLimit),
  );
  return head.contains('/Encrypt');
}
