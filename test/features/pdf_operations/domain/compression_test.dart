import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/compression.dart';

void main() {
  group('CompressionLevel', () {
    test('exactly one level leaves the pages alone', () {
      // The lossless/lossy split is what the whole screen is built around: the
      // picker separates the two groups and the warning notice keys off it. A
      // second lossless level, or a lossy one that forgot its dpi, would put a
      // card on the wrong side of that line.
      final Iterable<CompressionLevel> lossless = CompressionLevel.values.where(
        (CompressionLevel l) => !l.isLossy,
      );
      expect(lossless, <CompressionLevel>[CompressionLevel.lossless]);
    });

    test('every rebuilding level carries a resolution and a quality', () {
      for (final CompressionLevel level in CompressionLevel.values) {
        if (!level.isLossy) continue;
        expect(level.dpi, greaterThan(0), reason: level.name);
        expect(level.jpegQuality, inInclusiveRange(1, 100), reason: level.name);
      }
    });

    test('the levels get progressively smaller, in both dimensions', () {
      // Their order in the enum is the order they appear on screen, so a level
      // that is coarser in dpi but higher in quality than the one above it
      // would present the user with a list that does not monotonically trade
      // size for fidelity.
      final List<CompressionLevel> lossy = CompressionLevel.values
          .where((CompressionLevel l) => l.isLossy)
          .toList();

      for (int i = 1; i < lossy.length; i++) {
        expect(lossy[i].dpi, lessThan(lossy[i - 1].dpi));
        expect(lossy[i].jpegQuality, lessThan(lossy[i - 1].jpegQuality));
      }
    });
  });

  group('CompressionSettings', () {
    test('greyscale is not applied on the lossless path', () {
      // Nothing is re-encoded there, so a colour setting would be a control
      // that visibly does nothing. The engine and the summary both read
      // isGreyscaleApplied so they cannot disagree about that.
      const CompressionSettings settings = CompressionSettings(
        level: CompressionLevel.lossless,
        greyscale: true,
      );
      expect(settings.greyscale, isTrue);
      expect(settings.isGreyscaleApplied, isFalse);
    });

    test('greyscale is applied on a rebuilding level', () {
      const CompressionSettings settings = CompressionSettings(
        level: CompressionLevel.strong,
        greyscale: true,
      );
      expect(settings.isGreyscaleApplied, isTrue);
    });

    test('describe names the mechanism, not only the strength', () {
      const CompressionSettings settings = CompressionSettings(
        level: CompressionLevel.balanced,
        greyscale: true,
        stripMetadata: true,
      );
      final String described = settings.describe();

      expect(described, contains('Balanced'));
      expect(described, contains('150 dpi'));
      expect(described, contains('greyscale'));
      expect(described, contains('metadata'));
    });

    test('describe omits the dpi of a level that renders nothing', () {
      expect(CompressionSettings.lossless.describe(), isNot(contains('dpi')));
    });

    test('copyWith leaves the fields it was not given', () {
      const CompressionSettings original = CompressionSettings(
        level: CompressionLevel.smallest,
        greyscale: true,
        stripMetadata: true,
      );
      final CompressionSettings changed = original.copyWith(
        level: CompressionLevel.lossless,
      );

      expect(changed.level, CompressionLevel.lossless);
      expect(changed.greyscale, isTrue);
      expect(changed.stripMetadata, isTrue);
    });
  });

  group('CompressionResult', () {
    test('reports what was saved', () {
      const CompressionResult result = CompressionResult(
        beforeBytes: 1000,
        afterBytes: 250,
      );
      expect(result.savedBytes, 750);
      expect(result.savedFraction, closeTo(0.75, 0.0001));
      expect(result.isWorthKeeping, isTrue);
    });

    test('a result that grew is negative rather than zero', () {
      // The case the engine exists to catch. Clamping it to zero here would
      // make "no change" and "twice the size" look the same to every caller.
      const CompressionResult result = CompressionResult(
        beforeBytes: 1000,
        afterBytes: 1400,
      );
      expect(result.savedBytes, -400);
      expect(result.savedFraction, lessThan(0));
      expect(result.isWorthKeeping, isFalse);
    });

    test('a saving under one percent is not worth the rebuild', () {
      const CompressionResult result = CompressionResult(
        beforeBytes: 1000,
        afterBytes: 995,
      );
      expect(result.isWorthKeeping, isFalse);
    });

    test('an unknown source size does not divide by zero', () {
      const CompressionResult result = CompressionResult(
        beforeBytes: 0,
        afterBytes: 500,
      );
      expect(result.savedFraction, 0);
      expect(result.isWorthKeeping, isFalse);
    });
  });
}
