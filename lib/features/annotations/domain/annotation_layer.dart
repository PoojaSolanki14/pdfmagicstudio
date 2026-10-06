import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import 'placed_element.dart';

/// Everything the user has placed on a document, across every page.
///
/// A flat list rather than a map of page → elements. Elements already know
/// their page, a flat list keeps z-order unambiguous across the whole document,
/// and every operation the editor performs — add, move, delete, undo — is a
/// list operation. Grouping by page is a *query*, not the storage.
@immutable
class AnnotationLayer extends Equatable {
  const AnnotationLayer({this.elements = const <PlacedElement>[]});

  static const AnnotationLayer empty = AnnotationLayer();

  /// In paint order: later elements sit on top of earlier ones.
  final List<PlacedElement> elements;

  int get length => elements.length;

  bool get isEmpty => elements.isEmpty;

  bool get isNotEmpty => elements.isNotEmpty;

  List<PlacedElement> onPage(int pageIndex) => elements
      .where((PlacedElement e) => e.pageIndex == pageIndex)
      .toList(growable: false);

  /// Pages that carry at least one element, ascending. Drives the "3 pages
  /// annotated" summary and lets the engine skip untouched pages.
  List<int> get touchedPages =>
      elements.map((PlacedElement e) => e.pageIndex).toSet().toList()..sort();

  PlacedElement? byId(String id) {
    for (final PlacedElement element in elements) {
      if (element.id == id) return element;
    }
    return null;
  }

  AnnotationLayer adding(PlacedElement element) => AnnotationLayer(
    elements: List<PlacedElement>.unmodifiable(<PlacedElement>[
      ...elements,
      element,
    ]),
  );

  AnnotationLayer removing(String id) => AnnotationLayer(
    elements: List<PlacedElement>.unmodifiable(
      elements.where((PlacedElement e) => e.id != id).toList(),
    ),
  );

  /// Replaces the element with the same id, keeping its position in the stack.
  ///
  /// Position matters: an element that jumped to the front every time it was
  /// nudged would reorder itself over its neighbours as the user adjusted it.
  AnnotationLayer replacing(PlacedElement element) => AnnotationLayer(
    elements: List<PlacedElement>.unmodifiable(
      elements
          .map((PlacedElement e) => e.id == element.id ? element : e)
          .toList(),
    ),
  );

  AnnotationLayer clearingPage(int pageIndex) => AnnotationLayer(
    elements: List<PlacedElement>.unmodifiable(
      elements.where((PlacedElement e) => e.pageIndex != pageIndex).toList(),
    ),
  );

  /// The topmost element whose bounds contain [point] on [pageIndex].
  ///
  /// Searched back to front so the element drawn last — the one visually on
  /// top — is the one selected, which is what a tap means on a stack.
  PlacedElement? hitTest(int pageIndex, Offset point) {
    for (int i = elements.length - 1; i >= 0; i--) {
      final PlacedElement element = elements[i];
      if (element.pageIndex != pageIndex) continue;
      // Inflated so a hairline stroke is still tappable with a thumb.
      if (element.bounds.inflate(0.01).contains(point)) return element;
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[elements];
}

/// An annotation layer plus the history to undo it.
///
/// History lives beside the layer rather than inside it so that a snapshot of
/// the document's state stays a plain value — the engine and the tests never
/// have to reason about an undo stack they do not use.
@immutable
class AnnotationSession extends Equatable {
  const AnnotationSession({
    this.layer = AnnotationLayer.empty,
    this.selectedId,
    this.history = const <AnnotationLayer>[],
  });

  static const AnnotationSession empty = AnnotationSession();

  /// Deep history is cheap here — a layer is a list of immutable values that
  /// share structure — but not free, and nobody undoes fifty drawing strokes.
  static const int _maxHistory = 40;

  final AnnotationLayer layer;

  /// The element the editor is showing handles for, if any.
  final String? selectedId;

  /// Previous layers, oldest first.
  final List<AnnotationLayer> history;

  bool get canUndo => history.isNotEmpty;

  bool get hasChanges => layer.isNotEmpty || history.isNotEmpty;

  PlacedElement? get selected =>
      selectedId == null ? null : layer.byId(selectedId!);

  /// Applies [next] and pushes the current layer onto the history.
  AnnotationSession commit(AnnotationLayer next, {String? select}) =>
      AnnotationSession(
        layer: next,
        selectedId: select,
        history: List<AnnotationLayer>.unmodifiable(<AnnotationLayer>[
          ...history.length >= _maxHistory ? history.skip(1) : history,
          layer,
        ]),
      );

  /// Changes the layer *without* recording history.
  ///
  /// Used for the continuous part of a gesture: a drag emits a change per
  /// frame, and recording each one would make undo useless — a single drag
  /// would take sixty taps to reverse. The gesture's start is committed; its
  /// updates are not.
  AnnotationSession amend(AnnotationLayer next) =>
      AnnotationSession(layer: next, selectedId: selectedId, history: history);

  AnnotationSession select(String? id) =>
      AnnotationSession(layer: layer, selectedId: id, history: history);

  AnnotationSession undo() {
    if (history.isEmpty) return this;
    final List<AnnotationLayer> next = <AnnotationLayer>[...history];
    final AnnotationLayer restored = next.removeLast();
    return AnnotationSession(
      layer: restored,
      history: List<AnnotationLayer>.unmodifiable(next),
    );
  }

  /// Drops everything, including the history.
  AnnotationSession clear() => AnnotationSession.empty;

  @override
  List<Object?> get props => <Object?>[layer, selectedId, history];
}
