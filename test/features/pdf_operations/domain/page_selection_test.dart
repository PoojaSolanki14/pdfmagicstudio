import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_selection.dart';

/// Convenience: parse or fail the test loudly, since most cases here are about
/// what a *successful* parse produces.
PageSelection parsed(String input, {int pageCount = 20}) {
  final PageExpressionResult result = PageExpression.parse(
    input,
    pageCount: pageCount,
  );
  expect(
    result,
    isA<PageExpressionParsed>(),
    reason: '"$input" should have parsed',
  );
  return (result as PageExpressionParsed).selection;
}

PageExpressionError errorFor(String input, {int pageCount = 20}) {
  final PageExpressionResult result = PageExpression.parse(
    input,
    pageCount: pageCount,
  );
  expect(
    result,
    isA<PageExpressionInvalid>(),
    reason: '"$input" should have been rejected',
  );
  return (result as PageExpressionInvalid).error;
}

void main() {
  group('PageSpan', () {
    test('knows its length and membership', () {
      const PageSpan span = PageSpan(4, 9);
      expect(span.length, 6);
      expect(span.isSingle, isFalse);
      expect(span.contains(4), isTrue);
      expect(span.contains(9), isTrue);
      expect(span.contains(10), isFalse);
    });

    test('treats touching spans as adjacent so they can be coalesced', () {
      expect(const PageSpan(1, 3).isAdjacentTo(const PageSpan(4, 6)), isTrue);
      expect(const PageSpan(1, 3).isAdjacentTo(const PageSpan(5, 6)), isFalse);
      expect(const PageSpan(1, 5).isAdjacentTo(const PageSpan(3, 8)), isTrue);
    });
  });

  group('PageSelection normalisation', () {
    test('sorts, merges overlaps and coalesces neighbours', () {
      final PageSelection selection = PageSelection(const <PageSpan>[
        PageSpan(4, 6),
        PageSpan(1, 3),
        PageSpan(5, 8),
      ]);
      expect(selection.toExpression(), '1-8');
    });

    test('two selections meaning the same thing compare equal', () {
      expect(
        PageSelection.ofPages(const <int>[1, 2, 3]),
        PageSelection(const <PageSpan>[PageSpan(1, 3)]),
      );
    });

    test('builds from unordered pages with duplicates', () {
      final PageSelection selection = PageSelection.ofPages(const <int>[
        5,
        1,
        2,
        5,
        1,
      ]);
      expect(selection.toExpression(), '1-2, 5');
      expect(selection.length, 3);
    });

    test('ofIndices shifts zero-based grid state into page numbers', () {
      expect(
        PageSelection.ofIndices(const <int>[0, 1, 4]).toExpression(),
        '1-2, 5',
      );
    });
  });

  group('PageSelection operations', () {
    test('complementWithin returns the gaps', () {
      final PageSelection selection = parsed('2-3, 7');
      expect(selection.complementWithin(10).toExpression(), '1, 4-6, 8-10');
    });

    test('complement of everything is empty, and vice versa', () {
      expect(PageSelection.everyPageOf(5).complementWithin(5).isEmpty, isTrue);
      expect(PageSelection.empty.complementWithin(5).toExpression(), '1-5');
    });

    test('clampTo drops and truncates past the last page', () {
      final PageSelection selection = PageSelection(const <PageSpan>[
        PageSpan(1, 3),
        PageSpan(8, 12),
      ]);
      expect(selection.clampTo(9).toExpression(), '1-3, 8-9');
      expect(selection.clampTo(3).toExpression(), '1-3');
      expect(selection.clampTo(0).isEmpty, isTrue);
    });

    test('togglePage adds and removes, re-normalising each time', () {
      PageSelection selection = parsed('1-3');
      selection = selection.togglePage(2);
      expect(selection.toExpression(), '1, 3');
      selection = selection.togglePage(2);
      expect(selection.toExpression(), '1-3');
    });

    test('toIndices is zero-based and ascending', () {
      expect(parsed('3, 1').toIndices(), <int>[0, 2]);
    });

    test('describe reads as a sentence a button can carry', () {
      expect(parsed('1-3').describe(), '3 pages · 1–3');
      expect(parsed('4').describe(), '1 page · 4');
      expect(PageSelection.empty.describe(), 'No pages selected');
    });
  });

  group('PageExpression parsing', () {
    test('accepts single pages, ranges and lists', () {
      expect(parsed('1').toExpression(), '1');
      expect(parsed('1-5').toExpression(), '1-5');
      expect(parsed('1-3, 7, 12-20').toExpression(), '1-3, 7, 12-20');
    });

    test('is forgiving about whitespace and separators', () {
      expect(parsed('  1-3 ;  7 , 12-20  ').toExpression(), '1-3, 7, 12-20');
    });

    test('accepts en and em dashes, which phone keyboards insert', () {
      expect(parsed('1–3').toExpression(), '1-3');
      expect(parsed('1—3').toExpression(), '1-3');
    });

    test('an open start means "from page one"', () {
      expect(parsed('-4').toExpression(), '1-4');
    });

    test('an open end means "to the last page"', () {
      expect(parsed('17-', pageCount: 20).toExpression(), '17-20');
    });

    test('clamps an overshooting end rather than rejecting it', () {
      // "5-999" on a 20-page document unambiguously means "5 to the end";
      // making the user count would be pedantry.
      expect(parsed('5-999', pageCount: 20).toExpression(), '5-20');
    });

    test('understands the keywords', () {
      expect(parsed('all', pageCount: 4).toExpression(), '1-4');
      expect(parsed('odd', pageCount: 6).toExpression(), '1, 3, 5');
      expect(parsed('even', pageCount: 6).toExpression(), '2, 4, 6');
      expect(parsed('first', pageCount: 6).toExpression(), '1');
      expect(parsed('last', pageCount: 6).toExpression(), '6');
      expect(parsed('ODD', pageCount: 4).toExpression(), '1, 3');
    });

    test('mixes keywords with explicit ranges', () {
      expect(parsed('first, 4-5', pageCount: 10).toExpression(), '1, 4-5');
    });

    test('de-duplicates overlapping input', () {
      expect(parsed('1-3, 2-4').toExpression(), '1-4');
    });
  });

  group('PageExpression rejection', () {
    test('names the specific problem rather than failing generically', () {
      expect(errorFor('0-3'), PageExpressionError.zeroPage);
      expect(errorFor('9-4'), PageExpressionError.reversed);
      expect(errorFor('abc'), PageExpressionError.malformed);
      expect(errorFor('1-2-3'), PageExpressionError.malformed);
      expect(errorFor(''), PageExpressionError.empty);
      expect(errorFor('   '), PageExpressionError.empty);
    });

    test('a start past the last page is out of bounds', () {
      expect(errorFor('99', pageCount: 20), PageExpressionError.outOfBounds);
      expect(errorFor('40-50', pageCount: 20), PageExpressionError.outOfBounds);
    });

    test('a backwards range is rejected, never silently reversed', () {
      // Someone who typed 9-4 wants to know, not to get pages 4 to 9.
      expect(errorFor('9-4'), PageExpressionError.reversed);
    });

    test('nothing parses against a document with no pages', () {
      expect(errorFor('1', pageCount: 0), PageExpressionError.outOfBounds);
    });

    test('tryParse collapses a rejection to null', () {
      expect(PageExpression.tryParse('9-4', pageCount: 20), isNull);
      expect(PageExpression.tryParse('1-4', pageCount: 20), isNotNull);
    });
  });

  group('round-tripping', () {
    test('toExpression output parses back to the same selection', () {
      for (final String input in <String>[
        '1',
        '1-5',
        '1-3, 7, 12-20',
        'odd',
        '2-2, 4-6, 19',
      ]) {
        final PageSelection first = parsed(input);
        expect(
          parsed(first.toExpression()),
          first,
          reason: '"$input" did not survive a round trip',
        );
      }
    });
  });
}
