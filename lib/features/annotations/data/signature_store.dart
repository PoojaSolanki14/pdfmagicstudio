import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';

/// A signature the user has saved for reuse.
@immutable
class SavedSignature {
  const SavedSignature({
    required this.path,
    required this.savedAt,
    required this.aspectRatio,
  });

  final String path;
  final DateTime savedAt;

  /// Width ÷ height. Kept so a stamp can be placed at the right shape before
  /// the image has been decoded.
  final double aspectRatio;

  File get file => File(path);

  String get id => p.basenameWithoutExtension(path);
}

/// Captures, trims and stores signatures.
///
/// Signatures live in the app's `Signatures` directory, deliberately outside
/// the document library: they are not documents, they should not appear in the
/// Files tab, and they should not be swept with the temp files that a scan
/// leaves behind.
class SignatureStore {
  SignatureStore(this._fileSystem);

  final FileSystemService _fileSystem;

  /// Signatures are drawn on a large canvas and used small. 3× the on-screen
  /// pad keeps the stroke smooth when it is stamped at page resolution without
  /// storing a needlessly large PNG.
  static const double _capturePixelRatio = 3;

  /// Saves a signature drawn on the pad.
  ///
  /// The pad hands back its whole canvas, most of which is empty. Trimming to
  /// the ink is what lets the stamp be positioned by its visible extent rather
  /// than by a mostly-transparent rectangle — without it, a signature dragged
  /// to the signature line on a form sits visibly high and left.
  Future<Result<SavedSignature>> save(ui.Image drawn) =>
      guardAsync<SavedSignature>(() async {
        final ByteData? encoded = await drawn.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (encoded == null) {
          throw const StorageFailure(
            message: 'That signature could not be saved.',
          );
        }

        final Uint8List bytes = encoded.buffer.asUint8List();
        final Uint8List trimmed = await compute(
          _trimTransparentEdges,
          bytes,
          debugLabel: 'signature-trim',
        );

        final img.Image? decoded = img.decodePng(trimmed);
        final double ratio = decoded == null || decoded.height == 0
            ? 2.5
            : decoded.width / decoded.height;

        final Directory dir = _fileSystem.signaturesDir;
        if (!dir.existsSync()) await dir.create(recursive: true);

        final File target = File(
          p.join(
            dir.path,
            'signature_${DateTime.now().millisecondsSinceEpoch}.png',
          ),
        );
        await target.writeAsBytes(trimmed, flush: true);

        return SavedSignature(
          path: target.path,
          savedAt: DateTime.now(),
          aspectRatio: ratio,
        );
      });

  /// Every saved signature, newest first.
  Future<Result<List<SavedSignature>>> list() =>
      guardAsync<List<SavedSignature>>(() async {
        final Directory dir = _fileSystem.signaturesDir;
        if (!dir.existsSync()) return const <SavedSignature>[];

        final List<SavedSignature> signatures = <SavedSignature>[];
        await for (final FileSystemEntity entity in dir.list(
          followLinks: false,
        )) {
          if (entity is! File || p.extension(entity.path) != '.png') continue;
          try {
            final FileStat stat = entity.statSync();
            signatures.add(
              SavedSignature(
                path: entity.path,
                savedAt: stat.modified,
                aspectRatio: await _ratioOf(entity),
              ),
            );
          } on FileSystemException {
            // Raced with a delete.
          }
        }

        signatures.sort(
          (SavedSignature a, SavedSignature b) =>
              b.savedAt.compareTo(a.savedAt),
        );
        return List<SavedSignature>.unmodifiable(signatures);
      });

  Future<Result<void>> delete(SavedSignature signature) =>
      guardAsync<void>(() => _fileSystem.deleteQuietly(signature.file));

  /// Reads a PNG's dimensions to derive its aspect ratio.
  ///
  /// Falls back to a typical signature shape rather than throwing: a stamp
  /// placed at slightly the wrong proportion and then resized is a smaller
  /// problem than a signature list that will not load.
  Future<double> _ratioOf(File file) async {
    try {
      final img.Image? decoded = img.decodePng(await file.readAsBytes());
      if (decoded == null || decoded.height == 0) return 2.5;
      return decoded.width / decoded.height;
    } catch (error) {
      AppLogger.debug('Could not measure ${file.path}', data: error);
      return 2.5;
    }
  }
}

/// Crops fully transparent rows and columns from the edges of a PNG.
///
/// A top-level function so it can run under `compute` — the pad's canvas at 3×
/// is a few megapixels, and scanning it for the ink bounds on the platform
/// thread is a visible stutter right after the user lifts their finger.
Uint8List _trimTransparentEdges(Uint8List png) {
  final img.Image? source = img.decodePng(png);
  if (source == null) return png;

  final int width = source.width;
  final int height = source.height;

  // Anything below this is anti-aliasing fringe rather than ink; including it
  // would leave a halo of near-empty pixels around the crop.
  const int alphaFloor = 8;

  int left = width;
  int right = -1;
  int top = height;
  int bottom = -1;

  final Uint8List rgba = source.getBytes(order: img.ChannelOrder.rgba);
  for (int y = 0; y < height; y++) {
    final int row = y * width * 4;
    for (int x = 0; x < width; x++) {
      if (rgba[row + x * 4 + 3] < alphaFloor) continue;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
    }
  }

  // Nothing was drawn; hand back what we were given rather than an empty crop.
  if (right < 0 || bottom < 0) return png;

  // A few pixels of breathing room, so the strokes are not clipped flush.
  const int padding = 6;
  final int x0 = (left - padding).clamp(0, width - 1);
  final int y0 = (top - padding).clamp(0, height - 1);
  final int x1 = (right + padding).clamp(0, width - 1);
  final int y1 = (bottom + padding).clamp(0, height - 1);

  return img.encodePng(
    img.copyCrop(source, x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1),
  );
}

/// The pixel ratio the pad should render at, exposed so the capture widget and
/// the store cannot disagree about it.
double get signatureCapturePixelRatio => SignatureStore._capturePixelRatio;
