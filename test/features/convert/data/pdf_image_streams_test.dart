import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/convert/data/embedded_image_engine.dart';
import 'package:pdf_magic_studio/features/convert/data/pdf_image_streams.dart';

/// Builds a byte buffer from ASCII plus optional raw stream bytes.
///
/// Tests here work on real bytes rather than strings because that is what the
/// parser works on, and the bugs worth catching — an off-by-one at a stream
/// boundary, a keyword found inside binary data — only exist at the byte level.
Uint8List bytesOf(List<Object> parts) {
  final List<int> out = <int>[];
  for (final Object part in parts) {
    if (part is String) {
      out.addAll(latin1.encode(part));
    } else if (part is List<int>) {
      out.addAll(part);
    }
  }
  return Uint8List.fromList(out);
}

/// One image object, assembled the way a PDF writer would.
String imageObject({
  int number = 1,
  String extra = '',
  int width = 2,
  int height = 2,
  String filter = '/DCTDecode',
  String colourSpace = '/DeviceGray',
  int bits = 8,
  String length = '4',
}) =>
    '$number 0 obj\n'
    '<< /Type /XObject /Subtype /Image /Width $width /Height $height '
    '/ColorSpace $colourSpace /BitsPerComponent $bits /Filter $filter '
    '/Length $length $extra>>\n';

void main() {
  group('findImageStreams', () {
    test('finds a JPEG image object and hands back its bytes untouched', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(),
        'stream\n',
        'ABCD',
        '\nendstream\nendobj\n',
        '%%EOF\n',
      ]);

      final List<PdfImageStream> found = findImageStreams(pdf);

      expect(found, hasLength(1));
      expect(found.single.objectNumber, 1);
      expect(found.single.codec, ImageStreamCodec.jpeg);
      expect(found.single.width, 2);
      expect(found.single.height, 2);
      expect(latin1.decode(found.single.data), 'ABCD');
    });

    test('ignores an object that is not an image', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        '1 0 obj\n<< /Type /XObject /Subtype /Form /Length 4 >>\n',
        'stream\nABCD\nendstream\nendobj\n',
      ]);

      expect(findImageStreams(pdf), isEmpty);
    });

    test('ignores a stencil mask, which is transparency and not a picture', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(extra: '/ImageMask true '),
        'stream\nABCD\nendstream\nendobj\n',
      ]);

      expect(findImageStreams(pdf), isEmpty);
    });

    // The letters `obj` occur constantly inside compressed stream data. Treating
    // one as an object header would desynchronise the whole walk.
    test('the word obj inside stream data does not start an object', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(length: '13'),
        'stream\n',
        'xx 9 0 obj xx',
        '\nendstream\nendobj\n',
      ]);

      final List<PdfImageStream> found = findImageStreams(pdf);
      expect(found, hasLength(1));
      expect(latin1.decode(found.single.data), 'xx 9 0 obj xx');
    });

    test('a keyword-like sequence needs digits in front to be a header', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        // No object number: this is not an object header.
        'obj\n<< /Subtype /Image /Width 2 /Height 2 /Length 4 >>\n',
        'stream\nABCD\nendstream\n',
      ]);

      expect(findImageStreams(pdf), isEmpty);
    });

    // `/Length 8 0 R` is an indirect reference this reader cannot resolve. Reading
    // the `8` as a length would truncate the data to one byte.
    test('an indirect /Length falls back to searching for endstream', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(length: '8 0 R'),
        'stream\n',
        'ABCDEFGHIJ',
        '\nendstream\nendobj\n',
      ]);

      final List<PdfImageStream> found = findImageStreams(pdf);
      expect(found, hasLength(1));
      expect(latin1.decode(found.single.data), 'ABCDEFGHIJ');
    });

    test('a stale /Length is not trusted over the real terminator', () {
      // Declares 2 bytes but holds 10. Trusting it blindly would put the
      // terminator search in the wrong place and yield a corrupt image.
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(length: '2'),
        'stream\n',
        'ABCDEFGHIJ',
        '\nendstream\nendobj\n',
      ]);

      final List<PdfImageStream> found = findImageStreams(pdf);
      expect(found, hasLength(1));
      expect(latin1.decode(found.single.data), 'ABCDEFGHIJ');
    });

    test('CRLF after the stream keyword is not part of the data', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(),
        'stream\r\n',
        'ABCD',
        '\r\nendstream\nendobj\n',
      ]);

      expect(latin1.decode(findImageStreams(pdf).single.data), 'ABCD');
    });

    test('/Subtype/Image with no space is recognised', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        // One dictionary, wrapped for the page width — not two list elements.
        // ignore: no_adjacent_strings_in_list
        '1 0 obj\n<</Type/XObject/Subtype/Image/Width 2/Height 2'
            '/ColorSpace/DeviceGray/BitsPerComponent 8/Filter/DCTDecode'
            '/Length 4>>\n',
        'stream\nABCD\nendstream\nendobj\n',
      ]);

      expect(findImageStreams(pdf), hasLength(1));
    });

    // A document with incremental updates carries several revisions of one
    // object number. Exporting each would hand the user the same picture twice.
    test('a repeated object number is only reported once', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(),
        'stream\nABCD\nendstream\nendobj\n',
        imageObject(),
        'stream\nWXYZ\nendstream\nendobj\n',
      ]);

      final List<PdfImageStream> found = findImageStreams(pdf);
      expect(found, hasLength(1));
      expect(latin1.decode(found.single.data), 'ABCD');
    });

    test('finds several distinct images', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(),
        'stream\nABCD\nendstream\nendobj\n',
        imageObject(number: 2),
        'stream\nWXYZ\nendstream\nendobj\n',
      ]);

      expect(findImageStreams(pdf), hasLength(2));
    });

    test('a zero dimension is rejected rather than producing a null image', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(width: 0),
        'stream\nABCD\nendstream\nendobj\n',
      ]);

      expect(findImageStreams(pdf), isEmpty);
    });

    test('empty and garbage input do not throw', () {
      expect(findImageStreams(Uint8List(0)), isEmpty);
      expect(
        findImageStreams(Uint8List.fromList(<int>[0, 1, 2, 255, 254])),
        isEmpty,
      );
    });
  });

  group('isWorthExtracting', () {
    test('rules and spacers below the minimum edge are excluded', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n',
        imageObject(width: 1, height: 3),
        'stream\nABCD\nendstream\nendobj\n',
      ]);

      // Found, so it can be counted and reported — but not worth writing out.
      final List<PdfImageStream> found = findImageStreams(pdf);
      expect(found, hasLength(1));
      expect(found.single.isWorthExtracting, isFalse);
    });
  });

  group('codecOf', () {
    test('recognises the two codecs that can be decoded', () {
      expect(codecOf('/Filter /DCTDecode'), ImageStreamCodec.jpeg);
      expect(codecOf('/Filter /FlateDecode'), ImageStreamCodec.flate);
    });

    test('no filter means raw samples, not deflated ones', () {
      // Folding this into `flate` would make the engine try to inflate bytes that
      // were never deflated.
      expect(codecOf('/Width 2 /Height 2'), ImageStreamCodec.raw);
      expect(codecOf('/Filter []'), ImageStreamCodec.raw);
    });

    test('names the encodings it cannot decode as unsupported', () {
      expect(codecOf('/Filter /JPXDecode'), ImageStreamCodec.unsupported);
      expect(codecOf('/Filter /CCITTFaxDecode'), ImageStreamCodec.unsupported);
      expect(codecOf('/Filter /JBIG2Decode'), ImageStreamCodec.unsupported);
      expect(codecOf('/Filter /LZWDecode'), ImageStreamCodec.unsupported);
    });

    // A filter *chain* is the case a hand-written check gets backwards.
    test('a chain of filters is unsupported rather than guessed at', () {
      expect(
        codecOf('/Filter [/FlateDecode /DCTDecode]'),
        ImageStreamCodec.unsupported,
      );
    });

    test('a single-element array is the same as a bare name', () {
      expect(codecOf('/Filter [/DCTDecode]'), ImageStreamCodec.jpeg);
    });
  });

  group('colourSpaceOf', () {
    test('recognises the three device spaces and their abbreviations', () {
      expect(colourSpaceOf('/ColorSpace /DeviceGray'), ImageColourSpace.gray);
      expect(colourSpaceOf('/ColorSpace /DeviceRGB'), ImageColourSpace.rgb);
      expect(colourSpaceOf('/ColorSpace /DeviceCMYK'), ImageColourSpace.cmyk);
      expect(colourSpaceOf('/CS /RGB'), ImageColourSpace.rgb);
    });

    test('channel counts match the spaces', () {
      expect(ImageColourSpace.gray.channels, 1);
      expect(ImageColourSpace.rgb.channels, 3);
      expect(ImageColourSpace.cmyk.channels, 4);
    });

    // An indexed palette needs another object resolved. Reading its samples as
    // grey would produce a plausible, wrong image.
    test('an indexed or ICC space is unsupported', () {
      expect(
        colourSpaceOf('/ColorSpace [/Indexed /DeviceRGB 255 5 0 R]'),
        ImageColourSpace.unsupported,
      );
      expect(
        colourSpaceOf('/ColorSpace /Separation'),
        ImageColourSpace.unsupported,
      );
      expect(colourSpaceOf('/Width 2'), ImageColourSpace.unsupported);
    });
  });

  group('undoPngPrediction', () {
    test('filter 0 passes bytes through unchanged', () {
      final Uint8List out = undoPngPrediction(
        Uint8List.fromList(<int>[0, 10, 20, 30]),
        bytesPerRow: 3,
        bytesPerPixel: 1,
      )!;
      expect(out, <int>[10, 20, 30]);
    });

    test('filter 1 adds the byte to its left', () {
      // Sub: 10, 10+5, 15+5
      final Uint8List out = undoPngPrediction(
        Uint8List.fromList(<int>[1, 10, 5, 5]),
        bytesPerRow: 3,
        bytesPerPixel: 1,
      )!;
      expect(out, <int>[10, 15, 20]);
    });

    test('filter 2 adds the byte above', () {
      final Uint8List out = undoPngPrediction(
        Uint8List.fromList(<int>[
          0, 10, 20, 30, // row 0, None
          2, 1, 1, 1, //    row 1, Up
        ]),
        bytesPerRow: 3,
        bytesPerPixel: 1,
      )!;
      expect(out, <int>[10, 20, 30, 11, 21, 31]);
    });

    test('filter 3 adds the average of left and above, rounded down', () {
      final Uint8List out = undoPngPrediction(
        Uint8List.fromList(<int>[
          0, 10, 20, 30, // row 0
          3, 0, 0, 0, //    row 1, Average
        ]),
        bytesPerRow: 3,
        bytesPerPixel: 1,
      )!;
      // left=0,up=10 -> 5; left=5,up=20 -> 12; left=12,up=30 -> 21
      expect(out.sublist(3), <int>[5, 12, 21]);
    });

    test('filter 4 applies the Paeth predictor', () {
      final Uint8List out = undoPngPrediction(
        Uint8List.fromList(<int>[
          0, 10, 20, 30, // row 0
          4, 0, 0, 0, //    row 1, Paeth
        ]),
        bytesPerRow: 3,
        bytesPerPixel: 1,
      )!;
      // i=0: a=0 b=10 c=0 -> p=10, pa=10 pb=0 pc=10 -> b=10
      // i=1: a=10 b=20 c=10 -> p=20, pa=10 pb=0 pc=10 -> b=20
      // i=2: a=20 b=30 c=20 -> p=30, pa=10 pb=0 pc=10 -> b=30
      expect(out.sublist(3), <int>[10, 20, 30]);
    });

    test('values wrap at a byte, as the specification requires', () {
      final Uint8List out = undoPngPrediction(
        Uint8List.fromList(<int>[1, 200, 100]),
        bytesPerRow: 2,
        bytesPerPixel: 1,
      )!;
      // 200 + 100 = 300, which is 44 in a byte.
      expect(out, <int>[200, 44]);
    });

    test('bytesPerPixel sets the delta distance for multi-channel data', () {
      // RGB: each byte predicts from the same channel three bytes back.
      final Uint8List out = undoPngPrediction(
        Uint8List.fromList(<int>[1, 10, 20, 30, 1, 2, 3]),
        bytesPerRow: 6,
        bytesPerPixel: 3,
      )!;
      expect(out, <int>[10, 20, 30, 11, 22, 33]);
    });

    test('data that does not divide into whole rows is refused', () {
      expect(
        undoPngPrediction(
          Uint8List.fromList(<int>[0, 1]),
          bytesPerRow: 5,
          bytesPerPixel: 1,
        ),
        isNull,
      );
      expect(
        undoPngPrediction(
          Uint8List.fromList(<int>[0, 1, 2]),
          bytesPerRow: 0,
          bytesPerPixel: 1,
        ),
        isNull,
      );
    });
  });

  group('expandSubByteGrey', () {
    test('one bit per pixel becomes full black and white', () {
      // 0b10100000 — first two pixels of a 4-wide row are on, off, on, off.
      final Uint8List out = expandSubByteGrey(
        Uint8List.fromList(<int>[0xA0]),
        width: 4,
        height: 1,
        bitsPerComponent: 1,
      )!;
      expect(out, <int>[255, 0, 255, 0]);
    });

    test('four bits per pixel scales to the full range', () {
      // 0x0F then 0x80: 0, 15, 8, 0
      final Uint8List out = expandSubByteGrey(
        Uint8List.fromList(<int>[0x0F, 0x80]),
        width: 4,
        height: 1,
        bitsPerComponent: 4,
      )!;
      expect(out, <int>[0, 255, 136, 0]);
    });

    // Rows are byte-aligned in PDF, so a 4-wide 1-bit image uses one byte per
    // row and the last four bits are padding. Reading them as samples would
    // shear the image progressively.
    test('row padding is stepped over rather than read as pixels', () {
      final Uint8List out = expandSubByteGrey(
        Uint8List.fromList(<int>[0xF0, 0x00]),
        width: 4,
        height: 2,
        bitsPerComponent: 1,
      )!;
      expect(out, <int>[255, 255, 255, 255, 0, 0, 0, 0]);
    });

    test('eight bits and other depths are refused', () {
      expect(
        expandSubByteGrey(
          Uint8List.fromList(<int>[1, 2]),
          width: 2,
          height: 1,
          bitsPerComponent: 8,
        ),
        isNull,
      );
      expect(
        expandSubByteGrey(
          Uint8List.fromList(<int>[1, 2]),
          width: 2,
          height: 1,
          bitsPerComponent: 16,
        ),
        isNull,
      );
    });

    test('data shorter than the declared size is refused', () {
      expect(
        expandSubByteGrey(
          Uint8List.fromList(<int>[0xFF]),
          width: 8,
          height: 4,
          bitsPerComponent: 1,
        ),
        isNull,
      );
    });
  });

  group('cmykToRgb', () {
    test('no ink is white and full black ink is black', () {
      expect(cmykToRgb(Uint8List.fromList(<int>[0, 0, 0, 0])), <int>[
        255,
        255,
        255,
      ]);
      expect(cmykToRgb(Uint8List.fromList(<int>[0, 0, 0, 255])), <int>[
        0,
        0,
        0,
      ]);
    });

    test('full cyan removes red', () {
      expect(cmykToRgb(Uint8List.fromList(<int>[255, 0, 0, 0])), <int>[
        0,
        255,
        255,
      ]);
    });

    test('output is three bytes per four input bytes', () {
      final Uint8List rgb = cmykToRgb(Uint8List(12));
      expect(rgb, hasLength(9));
    });
  });

  group('inflateStream', () {
    test('round-trips zlib-compressed bytes', () {
      final List<int> original = List<int>.generate(500, (int i) => i % 251);
      final Uint8List compressed = Uint8List.fromList(zlib.encode(original));

      expect(inflateStream(compressed), original);
    });

    test('handles a raw deflate stream with no zlib header', () {
      final List<int> original = List<int>.generate(300, (int i) => i % 97);
      final Uint8List raw = Uint8List.fromList(
        ZLibCodec(raw: true).encode(original),
      );

      expect(inflateStream(raw), original);
    });

    test('returns null rather than throwing on data that is not deflated', () {
      expect(inflateStream(Uint8List.fromList(<int>[1, 2, 3, 4, 5])), isNull);
      expect(inflateStream(Uint8List(0)), isNull);
    });
  });

  group('looksEncrypted', () {
    // The asymmetry matters: a false positive costs a refusal, a false negative
    // costs a folder of files full of noise. So this leans towards refusing.
    test('detects /Encrypt in the trailer', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n1 0 obj\n<< >>\nendobj\n',
        'trailer\n<< /Size 2 /Root 1 0 R /Encrypt 3 0 R >>\n%%EOF\n',
      ]);
      expect(looksEncrypted(pdf), isTrue);
    });

    test('detects /Encrypt repeated at the front of a linearised file', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n<< /Linearized 1 /Encrypt 3 0 R >>\n',
        // Padding so the trailer check window does not also see it.
        List<int>.filled(9000, 0x20),
        'trailer\n<< /Size 2 >>\n%%EOF\n',
      ]);
      expect(looksEncrypted(pdf), isTrue);
    });

    test('an ordinary document is not flagged', () {
      final Uint8List pdf = bytesOf(<Object>[
        '%PDF-1.7\n1 0 obj\n<< >>\nendobj\n',
        'trailer\n<< /Size 2 /Root 1 0 R >>\n%%EOF\n',
      ]);
      expect(looksEncrypted(pdf), isFalse);
    });

    test('does not throw on a file shorter than the scan window', () {
      expect(
        looksEncrypted(Uint8List.fromList(latin1.encode('%PDF'))),
        isFalse,
      );
      expect(looksEncrypted(Uint8List(0)), isFalse);
    });
  });
}
