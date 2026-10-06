import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// How a captured page is processed before it becomes a PDF page.
///
/// The names are what a user would call them, not what the filter does. Someone
/// scanning a receipt wants "Black & white" because that is what a photocopier
/// calls it; they do not want "adaptive threshold".
enum ScanFilter {
  /// The capture as the scanner returned it — already perspective-corrected
  /// and, on Android's full mode, shadow-removed.
  original('Original', 'Keep the photo as captured'),

  /// Neutral grey, which removes the paper's colour cast without touching
  /// contrast. The safest choice for a page with photographs on it.
  greyscale('Greyscale', 'Remove colour, keep detail'),

  /// Whitens the paper and darkens the ink. What most people mean by "scan".
  document('Document', 'Crisp text on white paper'),

  /// One bit per pixel in effect: the smallest file, and unreadable on
  /// anything with shading. Right for printed text, wrong for photos.
  mono('Black & white', 'Smallest file, text only');

  const ScanFilter(this.label, this.description);

  final String label;
  final String description;

  /// True when the filter has to rewrite pixels. `original` does not, which is
  /// why it is instant and lossless.
  bool get transformsPixels => this != original;
}

/// One captured page and everything the user has since done to it.
///
/// [originalPath] is never overwritten. Every filter renders from it afresh,
/// so switching Document → Greyscale → Document does not stack contrast
/// adjustments and slowly destroy the page — which is what happens when a
/// pipeline edits in place.
@immutable
class ScannedPage extends Equatable {
  const ScannedPage({
    required this.id,
    required this.originalPath,
    this.filter = ScanFilter.original,
    this.processedPath,
    this.quarterTurns = 0,
  });

  /// Stable within a session, so a reorder does not confuse two pages that
  /// happen to look alike.
  final String id;

  /// The untouched capture. The source of truth for every re-render.
  final String originalPath;

  final ScanFilter filter;

  /// Where the filtered image was written, when one has been applied.
  final String? processedPath;

  /// Clockwise quarter turns the user has applied on top of the capture.
  final int quarterTurns;

  /// The image that should be displayed and written into the PDF.
  String get displayPath => processedPath ?? originalPath;

  File get file => File(displayPath);

  /// True when the page needs a render pass before it can be written.
  ///
  /// Rotation counts: it is baked into the rendered image rather than carried
  /// as PDF page metadata, so that the thumbnail the user approved and the page
  /// that lands in the file are the same pixels.
  bool get needsRender => filter.transformsPixels || quarterTurns % 4 != 0;

  bool get isRendered => !needsRender || processedPath != null;

  ScannedPage copyWith({
    ScanFilter? filter,
    String? processedPath,
    bool clearProcessed = false,
    int? quarterTurns,
  }) => ScannedPage(
    id: id,
    originalPath: originalPath,
    filter: filter ?? this.filter,
    processedPath: clearProcessed
        ? null
        : (processedPath ?? this.processedPath),
    quarterTurns: quarterTurns ?? this.quarterTurns,
  );

  // Rotating invalidates the render, because the rotation is in the pixels.
  ScannedPage rotatedClockwise() =>
      copyWith(quarterTurns: (quarterTurns + 1) % 4, clearProcessed: true);

  ScannedPage rotatedAnticlockwise() =>
      copyWith(quarterTurns: (quarterTurns + 3) % 4, clearProcessed: true);

  @override
  List<Object?> get props => <Object?>[
    id,
    originalPath,
    filter,
    processedPath,
    quarterTurns,
  ];
}

/// The pages captured so far, in the order they will be saved.
///
/// Immutable, so the controller replaces it wholesale and the review screen can
/// diff two versions cheaply. Every mutator returns a new session.
@immutable
class ScanSession extends Equatable {
  const ScanSession({this.pages = const <ScannedPage>[], this.documentName});

  static const ScanSession empty = ScanSession();

  final List<ScannedPage> pages;

  /// What the finished PDF will be called. Null until the user names it, at
  /// which point the default stops being used.
  final String? documentName;

  int get length => pages.length;

  bool get isEmpty => pages.isEmpty;

  bool get isNotEmpty => pages.isNotEmpty;

  /// True when every page has finished rendering its filter, which is when the
  /// session can safely be written to a PDF.
  bool get isReady =>
      pages.isNotEmpty && pages.every((ScannedPage p) => p.isRendered);

  /// Paths to write, in page order.
  List<String> get outputPaths =>
      pages.map((ScannedPage p) => p.displayPath).toList(growable: false);

  ScanSession copyWith({List<ScannedPage>? pages, String? documentName}) =>
      ScanSession(
        pages: pages ?? this.pages,
        documentName: documentName ?? this.documentName,
      );

  ScanSession adding(Iterable<ScannedPage> captured) => copyWith(
    pages: List<ScannedPage>.unmodifiable(<ScannedPage>[...pages, ...captured]),
  );

  ScanSession removingAt(int index) => copyWith(
    pages: List<ScannedPage>.unmodifiable(
      <ScannedPage>[...pages]..removeAt(index),
    ),
  );

  ScanSession replacingAt(int index, ScannedPage page) => copyWith(
    pages: List<ScannedPage>.unmodifiable(
      <ScannedPage>[...pages]..[index] = page,
    ),
  );

  /// Moves the page at [from] so that it occupies index [to] — the same plain
  /// semantics as `PagePlan.moving`, so the two reorderable grids in the app
  /// behave identically.
  ScanSession moving(int from, int to) {
    if (from == to) return this;
    final List<ScannedPage> next = <ScannedPage>[...pages];
    final ScannedPage moved = next.removeAt(from);
    next.insert(to.clamp(0, next.length), moved);
    return copyWith(pages: List<ScannedPage>.unmodifiable(next));
  }

  /// Applies [filter] to every page, for the "apply to all" affordance that
  /// stops a twenty-page scan being twenty taps.
  ScanSession withFilterEverywhere(ScanFilter filter) => copyWith(
    pages: List<ScannedPage>.unmodifiable(
      pages
          .map(
            (ScannedPage p) => p.copyWith(filter: filter, clearProcessed: true),
          )
          .toList(),
    ),
  );

  /// The name to save under, falling back to a dated default.
  ///
  /// [now] is injected rather than read from the clock so the name is testable
  /// and so two pages of the same session cannot straddle midnight.
  String resolvedName(DateTime now) {
    final String? chosen = documentName?.trim();
    if (chosen != null && chosen.isNotEmpty) return chosen;
    final String stamp =
        '${now.year}-${_two(now.month)}-${_two(now.day)} '
        '${_two(now.hour)}.${_two(now.minute)}';
    return 'Scan $stamp';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  @override
  List<Object?> get props => <Object?>[pages, documentName];
}
