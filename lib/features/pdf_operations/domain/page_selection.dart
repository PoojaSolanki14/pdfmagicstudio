import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// A contiguous run of pages, inclusive at both ends, in **one-based** numbering.
///
/// One-based because every number in this type is a number the user typed or
/// will read. The conversion to zero-based indices happens once, at
/// [PageSelection.toIndices], rather than being re-derived at each call site —
/// which is where off-by-one bugs in page tooling actually come from.
@immutable
class PageSpan extends Equatable implements Comparable<PageSpan> {
  const PageSpan(this.start, this.end)
    : assert(start >= 1, 'Pages are numbered from 1'),
      assert(end >= start, 'A span cannot end before it starts');

  const PageSpan.single(int page) : start = page, end = page;

  final int start;
  final int end;

  int get length => end - start + 1;

  bool get isSingle => start == end;

  bool contains(int page) => page >= start && page <= end;

  /// True when the two spans touch or overlap and can therefore be merged.
  bool isAdjacentTo(PageSpan other) =>
      start <= other.end + 1 && other.start <= end + 1;

  PageSpan mergedWith(PageSpan other) => PageSpan(
    start < other.start ? start : other.start,
    end > other.end ? end : other.end,
  );

  Iterable<int> get pages sync* {
    for (int page = start; page <= end; page++) {
      yield page;
    }
  }

  @override
  int compareTo(PageSpan other) => start != other.start
      ? start.compareTo(other.start)
      : end.compareTo(other.end);

  /// `"4"` for a single page, `"4–9"` for a run. Uses an en dash because this
  /// is display text; [PageSelection.toExpression] emits the ASCII form that
  /// round-trips through the parser.
  @override
  String toString() => isSingle ? '$start' : '$start–$end';

  @override
  List<Object?> get props => <Object?>[start, end];
}

/// Why a page expression could not be understood.
enum PageExpressionError {
  empty('Enter the pages you want, for example 1-3, 5.'),
  malformed('That is not a page range. Try something like 1-3, 5, 8-12.'),
  zeroPage('Pages are numbered from 1.'),
  reversed('A range must go forwards, so 3-8 rather than 8-3.'),
  outOfBounds('That goes past the last page.');

  const PageExpressionError(this.message);

  final String message;
}

/// The outcome of parsing a page expression: either a selection or a reason.
///
/// A sealed result rather than a nullable return, because the text field needs
/// to show *why* the input was rejected while the user is still typing.
@immutable
sealed class PageExpressionResult {
  const PageExpressionResult();
}

final class PageExpressionParsed extends PageExpressionResult {
  const PageExpressionParsed(this.selection);

  final PageSelection selection;
}

final class PageExpressionInvalid extends PageExpressionResult {
  const PageExpressionInvalid(this.error, {this.detail});

  final PageExpressionError error;

  /// The offending fragment, when one can be isolated.
  final String? detail;

  String get message => error.message;
}

/// An ordered, normalised set of pages.
///
/// Invariants, established by the constructor and relied on everywhere else:
/// spans are sorted, non-overlapping and non-adjacent. So `1-3, 2-5, 6` always
/// becomes `1-6`, and two selections that mean the same thing compare equal.
@immutable
class PageSelection extends Equatable {
  /// Normalises [spans] — sorts, merges overlaps and coalesces neighbours.
  factory PageSelection(Iterable<PageSpan> spans) {
    final List<PageSpan> sorted = spans.toList()..sort();
    if (sorted.isEmpty) return const PageSelection._(<PageSpan>[]);

    final List<PageSpan> merged = <PageSpan>[sorted.first];
    for (final PageSpan span in sorted.skip(1)) {
      final PageSpan last = merged.last;
      if (last.isAdjacentTo(span)) {
        merged[merged.length - 1] = last.mergedWith(span);
      } else {
        merged.add(span);
      }
    }
    return PageSelection._(List<PageSpan>.unmodifiable(merged));
  }

  const PageSelection._(this.spans);

  /// Builds a selection from loose page numbers, in any order, with duplicates.
  factory PageSelection.ofPages(Iterable<int> pages) =>
      PageSelection(pages.where((int p) => p >= 1).map(PageSpan.single));

  /// Builds a selection from zero-based indices, which is what a grid's
  /// selection state naturally holds.
  factory PageSelection.ofIndices(Iterable<int> indices) =>
      PageSelection.ofPages(indices.map((int i) => i + 1));

  factory PageSelection.everyPageOf(int pageCount) => pageCount <= 0
      ? empty
      : PageSelection(<PageSpan>[PageSpan(1, pageCount)]);

  static const PageSelection empty = PageSelection._(<PageSpan>[]);

  final List<PageSpan> spans;

  bool get isEmpty => spans.isEmpty;

  bool get isNotEmpty => spans.isNotEmpty;

  /// Total number of pages selected.
  int get length =>
      spans.fold(0, (int sum, PageSpan span) => sum + span.length);

  int? get firstPage => spans.isEmpty ? null : spans.first.start;

  int? get lastPage => spans.isEmpty ? null : spans.last.end;

  bool contains(int page) => spans.any((PageSpan s) => s.contains(page));

  bool containsIndex(int index) => contains(index + 1);

  /// Ascending one-based page numbers.
  List<int> toPages() =>
      spans.expand((PageSpan s) => s.pages).toList(growable: false);

  /// Ascending zero-based indices, which is what the PDF engine wants.
  List<int> toIndices() =>
      toPages().map((int p) => p - 1).toList(growable: false);

  /// Everything in `1..pageCount` that this selection does not cover.
  PageSelection complementWithin(int pageCount) {
    if (pageCount <= 0) return empty;
    final List<PageSpan> gaps = <PageSpan>[];
    int cursor = 1;
    for (final PageSpan span in spans) {
      if (span.start > cursor) gaps.add(PageSpan(cursor, span.start - 1));
      cursor = span.end + 1;
      if (cursor > pageCount) break;
    }
    if (cursor <= pageCount) gaps.add(PageSpan(cursor, pageCount));
    return PageSelection(gaps);
  }

  /// Drops anything beyond [pageCount]. Used when a selection outlives the
  /// document it was made against — a saved preset, or a re-picked file.
  PageSelection clampTo(int pageCount) {
    if (pageCount <= 0) return empty;
    return PageSelection(
      spans
          .where((PageSpan s) => s.start <= pageCount)
          .map(
            (PageSpan s) =>
                PageSpan(s.start, s.end > pageCount ? pageCount : s.end),
          ),
    );
  }

  PageSelection union(PageSelection other) =>
      PageSelection(<PageSpan>[...spans, ...other.spans]);

  PageSelection togglePage(int page) => contains(page)
      ? PageSelection.ofPages(toPages().where((int p) => p != page))
      : PageSelection(<PageSpan>[...spans, PageSpan.single(page)]);

  /// The ASCII form that [PageExpression.parse] round-trips: `1-3, 5, 8-12`.
  String toExpression() => spans
      .map((PageSpan s) => s.isSingle ? '${s.start}' : '${s.start}-${s.end}')
      .join(', ');

  /// Human-readable summary for a button or a subtitle.
  String describe({String noun = 'page'}) {
    if (isEmpty) return 'No $noun${noun.endsWith('s') ? '' : 's'} selected';
    final int count = length;
    return '$count $noun${count == 1 ? '' : 's'} · ${spans.join(', ')}';
  }

  @override
  String toString() => spans.join(', ');

  @override
  List<Object?> get props => <Object?>[spans];
}

/// Parses and formats the page expressions users type.
///
/// The grammar is the one every PDF tool and print dialog has taught people to
/// expect, so it is deliberately forgiving: whitespace anywhere, `,` or `;` as
/// separators, `-` or the en/em dash as the range operator, an open start
/// (`-4`) or open end (`8-`), and the words `all`, `odd`, `even`, `first` and
/// `last`. What it will not do is guess at genuinely ambiguous input — `8-3`
/// is rejected rather than silently reversed, because a user who typed it
/// backwards wants to know.
abstract final class PageExpression {
  static final RegExp _separator = RegExp(r'[,;]+');
  static final RegExp _dash = RegExp(r'[-–—]');
  static final RegExp _digits = RegExp(r'^\d+$');

  /// Parses [input] against a document of [pageCount] pages.
  ///
  /// [pageCount] is required: a range is only meaningful relative to a
  /// document, and `8-` cannot be resolved without it.
  static PageExpressionResult parse(String input, {required int pageCount}) {
    final String text = input.trim().toLowerCase();
    if (text.isEmpty) {
      return const PageExpressionInvalid(PageExpressionError.empty);
    }
    if (pageCount <= 0) {
      return const PageExpressionInvalid(PageExpressionError.outOfBounds);
    }

    final List<PageSpan> spans = <PageSpan>[];

    for (final String rawPart in text.split(_separator)) {
      final String part = rawPart.trim();
      if (part.isEmpty) continue;

      final PageSelection? keyword = _keyword(part, pageCount);
      if (keyword != null) {
        spans.addAll(keyword.spans);
        continue;
      }

      final PageExpressionResult? failure = _addSpan(part, pageCount, spans);
      if (failure != null) return failure;
    }

    if (spans.isEmpty) {
      return const PageExpressionInvalid(PageExpressionError.empty);
    }
    return PageExpressionParsed(PageSelection(spans));
  }

  /// Parses, returning null instead of a reason. For callers that only need the
  /// happy path, such as restoring a persisted preset.
  static PageSelection? tryParse(String input, {required int pageCount}) =>
      switch (parse(input, pageCount: pageCount)) {
        PageExpressionParsed(:final PageSelection selection) => selection,
        PageExpressionInvalid() => null,
      };

  /// Appends the span described by [part], or returns why it could not be.
  static PageExpressionResult? _addSpan(
    String part,
    int pageCount,
    List<PageSpan> into,
  ) {
    if (_digits.hasMatch(part)) {
      final int page = int.parse(part);
      if (page == 0) {
        return const PageExpressionInvalid(PageExpressionError.zeroPage);
      }
      if (page > pageCount) {
        return PageExpressionInvalid(
          PageExpressionError.outOfBounds,
          detail: part,
        );
      }
      into.add(PageSpan.single(page));
      return null;
    }

    final List<String> bounds = part.split(_dash);
    if (bounds.length != 2) {
      return PageExpressionInvalid(PageExpressionError.malformed, detail: part);
    }

    final String rawStart = bounds[0].trim();
    final String rawEnd = bounds[1].trim();

    // An open bound means "from the beginning" or "to the end".
    final int start = rawStart.isEmpty ? 1 : (int.tryParse(rawStart) ?? -1);
    final int end = rawEnd.isEmpty ? pageCount : (int.tryParse(rawEnd) ?? -1);

    if (start < 0 || end < 0) {
      return PageExpressionInvalid(PageExpressionError.malformed, detail: part);
    }
    if (start == 0 || end == 0) {
      return const PageExpressionInvalid(PageExpressionError.zeroPage);
    }
    if (end < start) {
      return PageExpressionInvalid(PageExpressionError.reversed, detail: part);
    }
    if (start > pageCount) {
      return PageExpressionInvalid(
        PageExpressionError.outOfBounds,
        detail: part,
      );
    }

    // A range whose end overshoots is clamped rather than rejected: "5-999" on
    // a 20-page document unambiguously means "5 to the end", and refusing it
    // would only make the user count.
    into.add(PageSpan(start, end > pageCount ? pageCount : end));
    return null;
  }

  static PageSelection? _keyword(String part, int pageCount) => switch (part) {
    'all' || '*' => PageSelection.everyPageOf(pageCount),
    'odd' => PageSelection.ofPages(
      Iterable<int>.generate(pageCount, (int i) => i + 1).where(_isOdd),
    ),
    'even' => PageSelection.ofPages(
      Iterable<int>.generate(pageCount, (int i) => i + 1).where(_isEven),
    ),
    'first' => PageSelection.ofPages(const <int>[1]),
    'last' => PageSelection.ofPages(<int>[pageCount]),
    _ => null,
  };

  static bool _isOdd(int page) => page.isOdd;

  static bool _isEven(int page) => page.isEven;
}
