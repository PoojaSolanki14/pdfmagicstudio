import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_selection.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/pdf_operation.dart';

/// Renders resolved parts as expressions, which is what the split preview and
/// the output file names are built from.
List<String> partsOf(SplitMode mode, int pageCount) =>
    mode.resolve(pageCount).map((PageSelection s) => s.toExpression()).toList();

void main() {
  group('SplitEveryNPages', () {
    test('divides into equal chunks with a short last part', () {
      expect(partsOf(const SplitEveryNPages(3), 10), <String>[
        '1-3',
        '4-6',
        '7-9',
        '10',
      ]);
    });

    test('divides evenly when the size is a factor', () {
      expect(partsOf(const SplitEveryNPages(5), 10), <String>['1-5', '6-10']);
    });

    test('a size of one gives every page its own file', () {
      expect(partsOf(const SplitEveryNPages(1), 3), <String>['1', '2', '3']);
    });

    test('a size larger than the document yields one whole part', () {
      // The caller rejects this as "not a split"; the mode still resolves it
      // honestly rather than inventing empty files.
      expect(partsOf(const SplitEveryNPages(50), 10), <String>['1-10']);
    });

    test('an unusable size resolves to nothing rather than throwing', () {
      expect(const SplitEveryNPages(0).resolve(10), isEmpty);
      expect(const SplitEveryNPages(3).resolve(0), isEmpty);
    });

    test('every page lands in exactly one part', () {
      final List<PageSelection> parts = const SplitEveryNPages(4).resolve(11);
      final List<int> all = parts
          .expand((PageSelection s) => s.toPages())
          .toList();
      expect(all.length, 11);
      expect(all.toSet().length, 11);
    });
  });

  group('SplitBeforePages', () {
    test('cuts before each named page', () {
      expect(
        partsOf(SplitBeforePages(PageSelection.ofPages(const <int>[4, 8])), 10),
        <String>['1-3', '4-7', '8-10'],
      );
    });

    test('a cut at page one is ignored — the document starts there', () {
      expect(
        partsOf(SplitBeforePages(PageSelection.ofPages(const <int>[1, 5])), 8),
        <String>['1-4', '5-8'],
      );
    });

    test('no cuts leaves the document whole', () {
      expect(partsOf(const SplitBeforePages(PageSelection.empty), 6), <String>[
        '1-6',
      ]);
    });

    test('a cut past the last page is dropped', () {
      expect(
        partsOf(SplitBeforePages(PageSelection.ofPages(const <int>[3, 99])), 5),
        <String>['1-2', '3-5'],
      );
    });

    test('a cut on the last page leaves a single-page tail', () {
      expect(
        partsOf(SplitBeforePages(PageSelection.ofPages(const <int>[5])), 5),
        <String>['1-4', '5'],
      );
    });
  });

  group('SplitByRanges', () {
    test('produces one part per range, gaps and all', () {
      expect(
        partsOf(
          SplitByRanges(<PageSelection>[
            PageSelection.ofPages(const <int>[1, 2, 3]),
            PageSelection.ofPages(const <int>[7, 8]),
          ]),
          10,
        ),
        <String>['1-3', '7-8'],
      );
    });

    test('is the only mode where parts may overlap', () {
      expect(
        partsOf(
          SplitByRanges(<PageSelection>[
            PageSelection.ofPages(const <int>[1, 2, 3]),
            PageSelection.ofPages(const <int>[2, 3, 4]),
          ]),
          10,
        ),
        <String>['1-3', '2-4'],
      );
    });

    test('drops ranges that fall entirely outside the document', () {
      expect(
        partsOf(
          SplitByRanges(<PageSelection>[
            PageSelection.ofPages(const <int>[1]),
            PageSelection.ofPages(const <int>[80, 90]),
          ]),
          5,
        ),
        <String>['1'],
      );
    });
  });

  group('SplitIntoSinglePages', () {
    test('gives every page its own file', () {
      expect(partsOf(const SplitIntoSinglePages(), 4), <String>[
        '1',
        '2',
        '3',
        '4',
      ]);
    });

    test('an empty document produces nothing', () {
      expect(const SplitIntoSinglePages().resolve(0), isEmpty);
    });
  });

  group('CropInsets', () {
    test('an untouched crop is empty', () {
      expect(CropInsets.none.isEmpty, isTrue);
      expect(const CropInsets(left: 0.1).isEmpty, isFalse);
    });

    test('reports the fraction of the page that survives', () {
      const CropInsets insets = CropInsets(
        left: 0.1,
        right: 0.1,
        top: 0.2,
        bottom: 0.05,
      );
      expect(insets.widthFraction, closeTo(0.8, 1e-9));
      expect(insets.heightFraction, closeTo(0.75, 1e-9));
    });

    test('rejects a crop that would leave almost nothing', () {
      expect(const CropInsets(left: 0.5, right: 0.5).isValid, isFalse);
      expect(const CropInsets(left: 0.48, right: 0.48).isValid, isFalse);
      expect(const CropInsets(top: 0.9, bottom: 0.2).isValid, isFalse);
    });

    test('rejects negative insets, which would grow the page', () {
      expect(const CropInsets(left: -0.1).isValid, isFalse);
    });

    test('accepts an ordinary margin trim', () {
      expect(
        const CropInsets(
          left: 0.05,
          top: 0.05,
          right: 0.05,
          bottom: 0.05,
        ).isValid,
        isTrue,
      );
    });

    test('describes itself in whole percentages', () {
      expect(
        const CropInsets(left: 0.05, top: 0.1).describe(),
        'L 5% · T 10% · R 0% · B 0%',
      );
    });
  });
}
