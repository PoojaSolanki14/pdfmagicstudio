/// Finding and decoding the image XObjects inside a PDF's raw bytes.
///
/// **Why this file exists at all.** Syncfusion's Flutter PDF library has no
/// image-export API — the .NET `PdfPage.ExtractImages` has no counterpart here,
/// and `PdfBitmap`/`PdfImage` only go the other way. The compression tool already
/// documents the consequence: embedded images cannot be re-encoded individually,
/// which is why shrinking a scan means rebuilding whole pages. Extracting them is
/// the same missing capability seen from the other side, so the only honest
/// options are to do the parsing here or not to ship the tool.
///
/// **What is deliberately narrow about it.** This is not a PDF parser. It reads
/// image streams and nothing else, and it is built so that every case it does not
/// fully understand is *skipped and counted* rather than guessed at:
///
///  * `DCTDecode` streams are handed out byte-for-byte. A JPEG inside a PDF is a
///    complete JPEG file, so this path cannot corrupt anything and cannot lose a
///    generation of quality to a re-encode.
///  * `FlateDecode` streams are inflated, un-predicted, and re-encoded as PNG —
///    but only for the colour spaces and bit depths handled below.
///  * Everything else — JPEG 2000, CCITT fax, JBIG2, LZW, indexed palettes,
///    unusual bit depths, unknown predictors — is reported as unsupported. A
///    plausible-looking image built from misread samples would be worse than an
///    honest count of what could not be read.
///
/// The functions here are pure over bytes so they can be tested directly, which
/// matters more than usual: this is offset arithmetic over a binary format, and
/// exercising it only through a PDF writer would prove almost nothing.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// How an image stream is encoded, as far as this file is concerned.
enum ImageStreamCodec {
  /// A complete JPEG. Written out unchanged.
  jpeg,

  /// Deflate-compressed samples. Inflated, un-predicted and re-encoded.
  flate,

  /// Samples stored with no filter at all. Re-encoded without inflating.
  ///
  /// Kept distinct from [flate] rather than folded into it: trying to inflate
  /// bytes that were never deflated fails, and inferring which case it is from
  /// the data length is the kind of guess this file exists to avoid.
  raw,

  /// Understood well enough to identify, not well enough to decode.
  unsupported;

  /// True when the samples need inflating before they mean anything.
  bool get isDeflated => this == ImageStreamCodec.flate;

  /// True when the samples become pixels by the same re-encode path.
  bool get isSamples =>
      this == ImageStreamCodec.flate || this == ImageStreamCodec.raw;
}

/// The colour interpretations this file can turn into pixels.
enum ImageColourSpace {
  gray,
  rgb,
  cmyk,

  /// Indexed palettes, separation inks, ICC-based spaces and anything else. The
  /// samples cannot be read without resolving another object, which is past what
  /// this deliberately shallow reader does.
  unsupported;

  int get channels => switch (this) {
    ImageColourSpace.gray => 1,
    ImageColourSpace.rgb => 3,
    ImageColourSpace.cmyk => 4,
    ImageColourSpace.unsupported => 0,
  };
}

/// One image XObject located in the file.
@immutable
class PdfImageStream {
  const PdfImageStream({
    required this.objectNumber,
    required this.codec,
    required this.data,
    required this.width,
    required this.height,
    required this.colourSpace,
    required this.bitsPerComponent,
    required this.predictor,
    required this.predictorColumns,
  });

  /// The PDF object number, used to name the output file. Stable within a
  /// document and meaningless outside it, which is exactly right for a name that
  /// only has to distinguish one image from another.
  final int objectNumber;

  final ImageStreamCodec codec;

  /// The stream bytes exactly as they appear in the file — still compressed.
  final Uint8List data;

  final int width;
  final int height;
  final ImageColourSpace colourSpace;
  final int bitsPerComponent;

  /// `/DecodeParms /Predictor`. 1 or absent means no prediction.
  final int predictor;

  /// `/DecodeParms /Columns`, which defaults to 1 in the spec but to [width] in
  /// every real file that sets a predictor at all.
  final int predictorColumns;

  /// Images below this on either edge are rules, spacers and gradient strips
  /// rather than pictures. Handing a user four hundred 1×3 slivers alongside the
  /// two photographs they wanted makes the result useless.
  static const int minimumEdge = 8;

  bool get isWorthExtracting => width >= minimumEdge && height >= minimumEdge;
}

/// Locates every image XObject in [bytes].
///
/// Walks `N G obj … endobj` blocks and keeps the ones whose dictionary says
/// `/Subtype /Image`. Objects inside an object stream (`/Type /ObjStm`, which is
/// how a compressed cross-reference file stores small dictionaries) are not
/// found — but an image stream can never live in one, because object streams
/// cannot contain stream objects. So this misses nothing it could reach.
///
/// Never throws: a malformed region is skipped, because the point of the tool is
/// to get what is there out of a file that may well be imperfect.
List<PdfImageStream> findImageStreams(Uint8List bytes) {
  final List<PdfImageStream> found = <PdfImageStream>[];
  final List<int> seenObjects = <int>[];

  int cursor = 0;
  while (cursor < bytes.length) {
    final int objAt = _indexOf(bytes, _objKeyword, cursor);
    if (objAt < 0) break;

    final _ObjectHeader? header = _readObjectHeader(bytes, objAt);
    if (header == null) {
      cursor = objAt + _objKeyword.length;
      continue;
    }

    final int bodyStart = objAt + _objKeyword.length;
    final int endObj = _indexOf(bytes, _endObjKeyword, bodyStart);
    final int bodyEnd = endObj < 0 ? bytes.length : endObj;

    // Bounded by this object's own extent. Unbounded, an object with no stream
    // would scan forward into the next one — turning the whole walk quadratic on
    // a document made mostly of small dictionaries.
    final int streamAt = _indexOf(
      bytes,
      _streamKeyword,
      bodyStart,
      to: bodyEnd,
    );

    // Only a stream object can be an image, and the `stream` keyword must belong
    // to *this* object rather than a later one.
    if (streamAt >= 0) {
      // Decoded on its own because a dictionary is a few hundred bytes while the
      // stream after it can be tens of megabytes.
      final String dictionary = latin1.decode(
        Uint8List.sublistView(bytes, bodyStart, streamAt),
        allowInvalid: true,
      );

      if (_isImageDictionary(dictionary)) {
        final PdfImageStream? image = _readImage(
          bytes: bytes,
          dictionary: dictionary,
          objectNumber: header.number,
          streamKeywordAt: streamAt,
          bodyEnd: bodyEnd,
        );
        // A document with incremental updates carries several revisions of the
        // same object number; the first one found is the one the trailer's
        // cross-reference chain would resolve to last, so later duplicates are
        // dropped rather than exported twice.
        if (image != null && !seenObjects.contains(image.objectNumber)) {
          seenObjects.add(image.objectNumber);
          found.add(image);
        }
      }
    }

    cursor = endObj < 0 ? bodyEnd : endObj + _endObjKeyword.length;
  }

  return found;
}

/// True when [dictionary] describes an image XObject.
///
/// `/Subtype` and `/Image` are checked separately rather than as one string
/// because a writer may put any amount of whitespace or a comment between them,
/// and `/Subtype/Image` with no space is just as legal as `/Subtype /Image`.
bool _isImageDictionary(String dictionary) =>
    dictionary.contains('/Subtype') &&
    RegExp(r'/Subtype\s*/Image\b').hasMatch(dictionary);

/// Reads one image object, or null when its dictionary does not describe
/// something extractable.
PdfImageStream? _readImage({
  required Uint8List bytes,
  required String dictionary,
  required int objectNumber,
  required int streamKeywordAt,
  required int bodyEnd,
}) {
  final int width = _intEntry(dictionary, 'Width') ?? 0;
  final int height = _intEntry(dictionary, 'Height') ?? 0;
  if (width <= 0 || height <= 0) return null;

  // A soft mask or stencil is transparency data rather than a picture. Handing
  // one to the user as an image produces a black rectangle they did not ask for.
  if (RegExp(r'/ImageMask\s+true\b').hasMatch(dictionary)) return null;

  final int? dataStart = _streamDataStart(bytes, streamKeywordAt);
  if (dataStart == null) return null;

  final int declaredLength = _intEntry(dictionary, 'Length') ?? -1;
  final int dataEnd = _streamDataEnd(
    bytes: bytes,
    dataStart: dataStart,
    declaredLength: declaredLength,
    bodyEnd: bodyEnd,
  );
  if (dataEnd <= dataStart) return null;

  return PdfImageStream(
    objectNumber: objectNumber,
    codec: codecOf(dictionary),
    data: Uint8List.sublistView(bytes, dataStart, dataEnd),
    width: width,
    height: height,
    colourSpace: colourSpaceOf(dictionary),
    bitsPerComponent: _intEntry(dictionary, 'BitsPerComponent') ?? 8,
    predictor: _intEntry(dictionary, 'Predictor') ?? 1,
    predictorColumns: _intEntry(dictionary, 'Columns') ?? width,
  );
}

/// Classifies a dictionary's `/Filter`.
///
/// The filter may be a name or an array of them applied in order, so the *last*
/// one is what the bytes currently are. A `[/FlateDecode /DCTDecode]` stream has
/// been deflated around a JPEG, which this treats as unsupported rather than
/// pretending: unwrapping it correctly means running the chain, and a chain of
/// two is rare enough not to be worth the code that would get it subtly wrong.
///
/// Public for testing — the array form is exactly the case a hand-written check
/// gets backwards.
ImageStreamCodec codecOf(String dictionary) {
  final RegExpMatch? match = RegExp(
    r'/Filter\s*(\[[^\]]*\]|/[A-Za-z0-9]+)',
  ).firstMatch(dictionary);

  if (match == null) return ImageStreamCodec.raw;

  final String raw = match.group(1)!;
  final List<String> filters = RegExp(
    r'/([A-Za-z0-9]+)',
  ).allMatches(raw).map((RegExpMatch m) => m.group(1)!).toList(growable: false);

  // `/Filter []` is the spec's way of saying "no filter".
  if (filters.isEmpty) return ImageStreamCodec.raw;
  if (filters.length > 1) return ImageStreamCodec.unsupported;

  return switch (filters.single) {
    'DCTDecode' => ImageStreamCodec.jpeg,
    'FlateDecode' || 'Fl' => ImageStreamCodec.flate,
    _ => ImageStreamCodec.unsupported,
  };
}

/// Classifies a dictionary's `/ColorSpace`.
///
/// Only the three device spaces are recognised. An indexed palette, an ICC
/// profile or a separation ink all need another object resolved to read the
/// samples, and this reader deliberately does not follow references.
///
/// Public for testing.
ImageColourSpace colourSpaceOf(String dictionary) {
  final RegExpMatch? match = RegExp(
    r'/(?:ColorSpace|CS)\s*(\[[^\]]*\]|/[A-Za-z0-9]+)',
  ).firstMatch(dictionary);
  if (match == null) return ImageColourSpace.unsupported;

  final String raw = match.group(1)!;
  if (raw.startsWith('[')) return ImageColourSpace.unsupported;

  return switch (raw.substring(1)) {
    'DeviceGray' || 'G' || 'CalGray' => ImageColourSpace.gray,
    'DeviceRGB' || 'RGB' || 'CalRGB' => ImageColourSpace.rgb,
    'DeviceCMYK' || 'CMYK' => ImageColourSpace.cmyk,
    _ => ImageColourSpace.unsupported,
  };
}

/// Where stream data begins after the `stream` keyword.
///
/// The spec requires CRLF or a bare LF and forbids a bare CR. Real files supply
/// all three, so all three are accepted — refusing a document over its line
/// ending would be pedantry at the user's expense.
int? _streamDataStart(Uint8List bytes, int streamKeywordAt) {
  int at = streamKeywordAt + _streamKeyword.length;
  if (at >= bytes.length) return null;

  if (bytes[at] == 0x0D) {
    at++;
    if (at < bytes.length && bytes[at] == 0x0A) at++;
  } else if (bytes[at] == 0x0A) {
    at++;
  }
  return at > bytes.length ? null : at;
}

/// Where stream data ends.
///
/// `/Length` is trusted when it is a direct integer *and* the bytes it points at
/// are followed by `endstream` — that check is what catches the two common lies:
/// a `/Length 12 0 R` indirect reference this reader cannot resolve, and a length
/// left stale by an editor that rewrote the stream. When it does not hold, the
/// terminator is searched for instead.
int _streamDataEnd({
  required Uint8List bytes,
  required int dataStart,
  required int declaredLength,
  required int bodyEnd,
}) {
  if (declaredLength > 0 && dataStart + declaredLength <= bytes.length) {
    final int candidate = dataStart + declaredLength;
    // Within a few bytes: only the end-of-line between data and keyword may sit
    // between them, so the search window is that small rather than the file.
    final int terminator = _indexOf(
      bytes,
      _endStreamKeyword,
      candidate,
      to: candidate + _endStreamKeyword.length + 4,
    );
    if (terminator >= 0) return candidate;
  }

  final int found = _indexOf(bytes, _endStreamKeyword, dataStart, to: bodyEnd);
  if (found < 0) return bodyEnd;

  // Trim the end-of-line that belongs to the keyword rather than the data.
  int end = found;
  if (end > dataStart && bytes[end - 1] == 0x0A) end--;
  if (end > dataStart && bytes[end - 1] == 0x0D) end--;
  return end;
}

/// Reads `/Name 123` as an integer, ignoring indirect references.
///
/// `/Length 12 0 R` matches the number `12`, which would be a bug — so the
/// pattern requires the number *not* to be followed by another number and an `R`.
int? _intEntry(String dictionary, String name) {
  final RegExpMatch? match = RegExp(
    '/$name'
    r'\s+(\d+)(?!\s+\d+\s*R)',
  ).firstMatch(dictionary);
  return match == null ? null : int.tryParse(match.group(1)!);
}

/// Inflates [data], or returns null when it will not inflate.
///
/// `dart:io`'s zlib is the platform's own, which is both faster than a Dart
/// implementation and already available in the isolate this runs in. Some writers
/// emit a raw deflate stream with no zlib header, so that is tried as well before
/// giving up.
Uint8List? inflateStream(Uint8List data) {
  if (data.isEmpty) return null;
  try {
    return Uint8List.fromList(zlib.decode(data));
  } catch (_) {
    // Raw deflate, no zlib wrapper — some writers emit it.
    try {
      return Uint8List.fromList(ZLibCodec(raw: true).decode(data));
    } catch (_) {
      return null;
    }
  }
}

/// Reverses PNG per-row prediction, which `/Predictor` values 10–15 select.
///
/// PDF borrows PNG's filters wholesale: each row is prefixed with a filter-type
/// byte and its samples are stored as deltas against the row above, the pixel to
/// the left, or an average of the two. Skipping this step does not fail — it
/// produces a smeared, diagonally-streaked image, which is precisely the sort of
/// plausible-looking wrong output this file exists to avoid.
///
/// [bytesPerPixel] is the delta distance in bytes, rounded up and never below 1,
/// which is what the PNG specification calls `bpp`.
///
/// Returns null when the data does not divide into whole rows — a sign the stream
/// is not what the dictionary claimed.
///
/// Public for testing: the Paeth predictor in particular is easy to get wrong and
/// impossible to eyeball in a rendered image.
Uint8List? undoPngPrediction(
  Uint8List data, {
  required int bytesPerRow,
  required int bytesPerPixel,
}) {
  if (bytesPerRow <= 0) return null;

  final int stride = bytesPerRow + 1;
  if (data.length < stride) return null;

  final int rows = data.length ~/ stride;
  if (rows == 0) return null;

  final int bpp = bytesPerPixel < 1 ? 1 : bytesPerPixel;
  final Uint8List out = Uint8List(rows * bytesPerRow);

  Uint8List previous = Uint8List(bytesPerRow);

  for (int row = 0; row < rows; row++) {
    final int inAt = row * stride;
    final int filter = data[inAt];
    final int outAt = row * bytesPerRow;

    for (int i = 0; i < bytesPerRow; i++) {
      final int raw = data[inAt + 1 + i];
      final int left = i >= bpp ? out[outAt + i - bpp] : 0;
      final int up = previous[i];
      final int upLeft = i >= bpp ? previous[i - bpp] : 0;

      final int value = switch (filter) {
        0 => raw,
        1 => raw + left,
        2 => raw + up,
        3 => raw + ((left + up) >> 1),
        4 => raw + _paeth(left, up, upLeft),
        // An unknown filter byte means the row is not PNG-predicted at all;
        // passing it through is the only non-destructive choice.
        _ => raw,
      };

      out[outAt + i] = value & 0xFF;
    }

    previous = Uint8List.sublistView(out, outAt, outAt + bytesPerRow);
  }

  return out;
}

/// PNG's Paeth predictor: whichever neighbour the gradient is closest to.
int _paeth(int a, int b, int c) {
  final int p = a + b - c;
  final int pa = (p - a).abs();
  final int pb = (p - b).abs();
  final int pc = (p - c).abs();
  if (pa <= pb && pa <= pc) return a;
  return pb <= pc ? b : c;
}

/// Expands sub-byte greyscale samples to one byte each.
///
/// One bit per component is how a bitonal scan is stored, and it is common enough
/// that refusing it would exclude a whole category of document. 2 and 4 bits
/// occur in older files. Each value is scaled to the full range so a 1-bit image
/// comes out black and white rather than black and almost-black.
///
/// Rows are byte-aligned in PDF, so each row's partial final byte is padding and
/// must be stepped over rather than read as samples.
///
/// Public for testing.
Uint8List? expandSubByteGrey(
  Uint8List packed, {
  required int width,
  required int height,
  required int bitsPerComponent,
}) {
  if (width <= 0 || height <= 0) return null;
  if (bitsPerComponent != 1 && bitsPerComponent != 2 && bitsPerComponent != 4) {
    return null;
  }

  final int perByte = 8 ~/ bitsPerComponent;
  final int rowBytes = (width + perByte - 1) ~/ perByte;
  if (packed.length < rowBytes * height) return null;

  final int maxValue = (1 << bitsPerComponent) - 1;
  final Uint8List out = Uint8List(width * height);

  for (int y = 0; y < height; y++) {
    final int rowAt = y * rowBytes;
    for (int x = 0; x < width; x++) {
      final int byte = packed[rowAt + (x ~/ perByte)];
      final int shift = 8 - bitsPerComponent * (x % perByte + 1);
      final int value = (byte >> shift) & maxValue;
      out[y * width + x] = (value * 255 / maxValue).round();
    }
  }

  return out;
}

/// Converts CMYK samples to RGB.
///
/// The naive conversion, and named as such: a colour-managed one needs the
/// output profile, which a phone does not have and a PDF rarely carries. For an
/// image being pulled out of a document to look at, this is right to within a
/// shade; for print work it is not, and nothing on a phone would be.
///
/// Public for testing.
Uint8List cmykToRgb(Uint8List cmyk) {
  final int pixels = cmyk.length ~/ 4;
  final Uint8List rgb = Uint8List(pixels * 3);

  for (int i = 0; i < pixels; i++) {
    final int c = cmyk[i * 4];
    final int m = cmyk[i * 4 + 1];
    final int y = cmyk[i * 4 + 2];
    final int k = cmyk[i * 4 + 3];

    // Samples are ink coverage: 0 is no ink. Subtractive, hence the inversions.
    rgb[i * 3] = ((255 - c) * (255 - k)) ~/ 255;
    rgb[i * 3 + 1] = ((255 - m) * (255 - k)) ~/ 255;
    rgb[i * 3 + 2] = ((255 - y) * (255 - k)) ~/ 255;
  }

  return rgb;
}

// ---------------------------------------------------------------------------
// Byte scanning
// ---------------------------------------------------------------------------

@immutable
class _ObjectHeader {
  const _ObjectHeader(this.number);

  final int number;
}

/// Reads the `N G` before an `obj` keyword.
///
/// Returns null when what precedes it is not an object header — the letters
/// `obj` occur inside stream data constantly, and every one of those would
/// otherwise be treated as the start of an object.
_ObjectHeader? _readObjectHeader(Uint8List bytes, int objAt) {
  int at = objAt - 1;

  int skipSpace() {
    int count = 0;
    while (at >= 0 && _isWhitespaceByte(bytes[at])) {
      at--;
      count++;
    }
    return count;
  }

  int readDigitsBackwards() {
    final int end = at;
    while (at >= 0 && bytes[at] >= 0x30 && bytes[at] <= 0x39) {
      at--;
    }
    if (at == end) return -1;
    return int.tryParse(
          latin1.decode(Uint8List.sublistView(bytes, at + 1, end + 1)),
        ) ??
        -1;
  }

  if (skipSpace() == 0) return null;
  if (readDigitsBackwards() < 0) return null;
  if (skipSpace() == 0) return null;

  final int number = readDigitsBackwards();
  if (number < 0) return null;

  return _ObjectHeader(number);
}

bool _isWhitespaceByte(int byte) =>
    byte == 0x20 ||
    byte == 0x0A ||
    byte == 0x0D ||
    byte == 0x09 ||
    byte == 0x0C ||
    byte == 0x00;

const List<int> _objKeyword = <int>[0x6F, 0x62, 0x6A]; // obj
const List<int> _endObjKeyword = <int>[
  0x65, 0x6E, 0x64, 0x6F, 0x62, 0x6A, // endobj
];
const List<int> _streamKeyword = <int>[
  0x73, 0x74, 0x72, 0x65, 0x61, 0x6D, // stream
];
const List<int> _endStreamKeyword = <int>[
  0x65, 0x6E, 0x64, 0x73, 0x74, 0x72, 0x65, 0x61, 0x6D, // endstream
];

/// First occurrence of [needle] at or after [from] and ending at or before [to].
///
/// [to] is exclusive of the byte after the match, so a bound equal to a region's
/// end will not report a match that straddles it.
int _indexOf(Uint8List haystack, List<int> needle, int from, {int? to}) {
  final int ceiling = to == null || to > haystack.length ? haystack.length : to;
  final int limit = ceiling - needle.length;
  for (int i = from < 0 ? 0 : from; i <= limit; i++) {
    bool matched = true;
    for (int j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        matched = false;
        break;
      }
    }
    if (matched) return i;
  }
  return -1;
}
