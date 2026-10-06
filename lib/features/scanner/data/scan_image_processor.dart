import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../domain/scan_session.dart';

/// One page to render, and what to do to it.
@immutable
class EnhanceRequest {
  const EnhanceRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.filter,
    required this.quarterTurns,
  });

  final String sourcePath;
  final String outputPath;
  final ScanFilter filter;

  /// Clockwise quarter turns to bake in.
  final int quarterTurns;
}

/// Applies a scan filter to a captured page.
///
/// A top-level function so it can run under `compute`. Every filter renders
/// from the original capture, never from a previous render, so switching
/// between filters is non-destructive.
///
/// Returns the written path, or null when the image could not be decoded — a
/// page that will not process should fall back to its original rather than
/// break the session.
String? runEnhanceJob(EnhanceRequest request) {
  final File source = File(request.sourcePath);
  if (!source.existsSync()) return null;

  try {
    final img.Image? decoded = img.decodeImage(source.readAsBytesSync());
    if (decoded == null) return null;

    // Cap the working resolution first, so every step below is bounded.
    // 2500px on the long edge is ~300dpi for A4, which is the point past which
    // a document scan stops gaining legibility and starts costing megabytes.
    img.Image working = _capResolution(decoded, 2500);

    if (request.quarterTurns % 4 != 0) {
      working = img.copyRotate(working, angle: (request.quarterTurns % 4) * 90);
    }

    final img.Image filtered = switch (request.filter) {
      ScanFilter.original => working,
      ScanFilter.greyscale => img.grayscale(working),
      ScanFilter.document => _enhanceDocument(working),
      ScanFilter.mono => _adaptiveThreshold(working),
    };

    // JPEG for photographic filters; the mono filter's output is two-tone and
    // JPEG's ringing around sharp edges is exactly what it is worst at, so
    // that one goes out as PNG despite the name of the folder it lands in.
    final Uint8List encoded = request.filter == ScanFilter.mono
        ? img.encodePng(filtered)
        : img.encodeJpg(filtered, quality: 88);

    final File target = File(request.outputPath);
    target.parent.createSync(recursive: true);
    target.writeAsBytesSync(encoded, flush: true);
    return target.path;
  } catch (_) {
    return null;
  }
}

/// Downscales so the long edge is at most [maxEdge], leaving smaller images
/// untouched. Upscaling a capture would invent detail and cost bytes.
img.Image _capResolution(img.Image source, int maxEdge) {
  final int longest = source.width > source.height
      ? source.width
      : source.height;
  if (longest <= maxEdge) return source;

  final double scale = maxEdge / longest;
  return img.copyResize(
    source,
    width: (source.width * scale).round(),
    height: (source.height * scale).round(),
    interpolation: img.Interpolation.average,
  );
}

/// Greyscale with the page whitened and the ink deepened.
///
/// Histogram normalisation alone leaves paper grey whenever the capture has a
/// dark border, because the border owns the black end of the range. Normalising
/// and *then* lifting the highlights is what makes paper read as paper.
img.Image _enhanceDocument(img.Image source) {
  final img.Image grey = img.grayscale(source);
  final img.Image spread = img.normalize(grey, min: 0, max: 255);
  return img.adjustColor(spread, contrast: 1.25, brightness: 1.08);
}

/// Two-tone output using a local mean threshold.
///
/// A single global threshold is what most apps ship and it fails on the most
/// common scan there is: a page photographed under a room light, one half a
/// stop brighter than the other. Everything past the fold comes out solid
/// black. Comparing each pixel against the mean of the region *around* it
/// costs one extra pass and removes the failure entirely.
///
/// The region means come from a summed-area table, so the cost is O(pixels)
/// regardless of window size rather than O(pixels × window²).
img.Image _adaptiveThreshold(img.Image source) {
  final img.Image grey = img.grayscale(source);
  final int width = grey.width;
  final int height = grey.height;
  if (width == 0 || height == 0) return grey;

  // One luminance byte per pixel, read in a single strided pass rather than
  // via getPixel() — which would be millions of object allocations.
  final Uint8List rgb = grey.getBytes(order: img.ChannelOrder.rgb);
  final Uint8List luminance = Uint8List(width * height);
  for (int i = 0; i < luminance.length; i++) {
    luminance[i] = rgb[i * 3];
  }

  // Summed-area table, one row and column larger so the window lookup needs no
  // bounds branch. Uint32 holds 8.2M pixels × 255 with room to spare.
  final int strideS = width + 1;
  final Uint32List sums = Uint32List(strideS * (height + 1));
  for (int y = 0; y < height; y++) {
    int rowTotal = 0;
    final int rowIn = y * width;
    final int rowOut = (y + 1) * strideS;
    final int rowPrev = y * strideS;
    for (int x = 0; x < width; x++) {
      rowTotal += luminance[rowIn + x];
      sums[rowOut + x + 1] = sums[rowPrev + x + 1] + rowTotal;
    }
  }

  // A window around an eighth of the page catches uneven lighting while
  // staying far wider than a glyph — too small and the inside of a bold letter
  // becomes its own "background" and the stroke hollows out.
  final int radius = (width > height ? width : height) ~/ 16;
  final int window = radius < 8 ? 8 : radius;

  // 15% below the local mean. Lower and paper texture speckles through; higher
  // and thin strokes disappear.
  const double bias = 0.85;

  final Uint8List output = Uint8List(width * height);
  for (int y = 0; y < height; y++) {
    final int top = y - window < 0 ? 0 : y - window;
    final int bottom = y + window >= height ? height - 1 : y + window;

    for (int x = 0; x < width; x++) {
      final int left = x - window < 0 ? 0 : x - window;
      final int right = x + window >= width ? width - 1 : x + window;

      final int area = (right - left + 1) * (bottom - top + 1);
      final int total =
          sums[(bottom + 1) * strideS + right + 1] -
          sums[top * strideS + right + 1] -
          sums[(bottom + 1) * strideS + left] +
          sums[top * strideS + left];

      final double mean = total / area;
      output[y * width + x] = luminance[y * width + x] < mean * bias ? 0 : 255;
    }
  }

  return img.Image.fromBytes(
    width: width,
    height: height,
    bytes: output.buffer,
    numChannels: 1,
  );
}
