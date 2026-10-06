import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers/core_providers.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../data/signature_store.dart';
import '../domain/annotation_layer.dart';
import '../domain/placed_element.dart';

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final Provider<SignatureStore> signatureStoreProvider =
    Provider<SignatureStore>(
      (Ref ref) => SignatureStore(ref.watch(fileSystemServiceProvider)),
      name: 'signatureStore',
    );

final FutureProvider<List<SavedSignature>> savedSignaturesProvider =
    FutureProvider<List<SavedSignature>>(
      (Ref ref) async => (await ref.watch(signatureStoreProvider).list())
          .getOrElse(const <SavedSignature>[]),
      name: 'savedSignatures',
    );

// ---------------------------------------------------------------------------
// Editing
// ---------------------------------------------------------------------------

/// Holds the marks the user is placing, and their undo history.
///
/// A `Notifier` over an immutable [AnnotationSession] rather than a mutable
/// list: every gesture produces a new value, which is what makes undo a matter
/// of keeping the previous one rather than of reversing an operation.
class AnnotationController extends Notifier<AnnotationSession> {
  @override
  AnnotationSession build() => AnnotationSession.empty;

  static const Uuid _uuid = Uuid();

  void reset() => state = AnnotationSession.empty;

  void select(String? id) => state = state.select(id);

  void undo() => state = state.undo();

  /// Adds [element] and selects it, so the handles appear where the user just
  /// drew rather than requiring a second tap.
  void add(PlacedElement element) =>
      state = state.commit(state.layer.adding(element), select: element.id);

  void remove(String id) => state = state.commit(state.layer.removing(id));

  void clearPage(int pageIndex) =>
      state = state.commit(state.layer.clearingPage(pageIndex));

  /// Replaces an element *and* records history — for a discrete change such as
  /// editing a text box's contents.
  void update(PlacedElement element) => state = state.commit(
    state.layer.replacing(element),
    select: state.selectedId,
  );

  /// Replaces an element without recording history — for the continuous part
  /// of a drag, where sixty frames must undo as one action.
  void amend(PlacedElement element) =>
      state = state.amend(state.layer.replacing(element));

  /// Records the pre-gesture state so the whole gesture undoes at once.
  void beginGesture() =>
      state = state.commit(state.layer, select: state.selectedId);

  // -------------------------------------------------------------------------
  // Element construction
  // -------------------------------------------------------------------------
  //
  // Ids are minted here rather than by callers, so no screen can accidentally
  // reuse one and have two elements shadow each other in the layer.

  InkElement newInk({
    required int pageIndex,
    required Offset start,
    required int colour,
    required double strokeWidth,
  }) => InkElement(
    id: _uuid.v4(),
    pageIndex: pageIndex,
    colour: colour,
    strokeWidth: strokeWidth,
    points: <Offset>[PlacedElement.clampPoint(start)],
  );

  ShapeElement newShape({
    required int pageIndex,
    required ShapeKind kind,
    required Offset start,
    required int colour,
    required double strokeWidth,
    int? fillColour,
  }) => ShapeElement(
    id: _uuid.v4(),
    pageIndex: pageIndex,
    colour: colour,
    kind: kind,
    start: PlacedElement.clampPoint(start),
    end: PlacedElement.clampPoint(start),
    strokeWidth: strokeWidth,
    fillColour: kind.isClosed ? fillColour : null,
  );

  TextBoxElement newTextBox({
    required int pageIndex,
    required Offset at,
    required int colour,
    double fontSize = 0.02,
  }) {
    // A default box wide enough for a few words, placed so the tap point is
    // its top-left rather than its centre — which is where people expect text
    // to start from.
    const double width = 0.4;
    final double left = at.dx.clamp(0.0, 1.0 - width);
    return TextBoxElement(
      id: _uuid.v4(),
      pageIndex: pageIndex,
      colour: colour,
      text: '',
      fontSize: fontSize,
      rect: Rect.fromLTWH(left, at.dy.clamp(0.0, 0.95), width, fontSize * 1.6),
    );
  }

  StampElement newStamp({
    required int pageIndex,
    required Offset at,
    required String imagePath,
    required double aspectRatio,
    double width = 0.3,
  }) {
    final double safeRatio = aspectRatio <= 0 ? 2.5 : aspectRatio;
    final double height = width / safeRatio;
    return StampElement(
      id: _uuid.v4(),
      pageIndex: pageIndex,
      imagePath: imagePath,
      // Centred on the tap: a signature is placed *at* a point on a line, not
      // started from one.
      rect: Rect.fromLTWH(
        (at.dx - width / 2).clamp(0.0, 1.0 - width),
        (at.dy - height / 2).clamp(0.0, 1.0 - height),
        width,
        height,
      ),
    );
  }

  /// Converts the layer into what the operations repository writes.
  ///
  /// Text boxes with nothing typed in them are dropped: an empty box is a
  /// placeholder the user abandoned, not a mark they meant to make.
  List<StampMark> toMarks() => state.layer.elements
      .map(_toMark)
      .where((StampMark m) => m.isUsable)
      .toList(growable: false);

  static StampMark _toMark(PlacedElement element) => switch (element) {
    InkElement() => StampMark(
      kind: StampMarkKind.ink,
      pageIndex: element.pageIndex,
      colour: element.colour,
      points: element.points,
      strokeWidth: element.strokeWidth,
    ),
    ShapeElement() => StampMark(
      kind: switch (element.kind) {
        ShapeKind.line => StampMarkKind.line,
        ShapeKind.arrow => StampMarkKind.arrow,
        ShapeKind.rectangle => StampMarkKind.rectangle,
        ShapeKind.ellipse => StampMarkKind.ellipse,
      },
      pageIndex: element.pageIndex,
      colour: element.colour,
      points: <Offset>[element.start, element.end],
      strokeWidth: element.strokeWidth,
      fillColour: element.fillColour,
    ),
    TextBoxElement() => StampMark(
      kind: StampMarkKind.text,
      pageIndex: element.pageIndex,
      colour: element.colour,
      rect: element.rect,
      text: element.text,
      fontSize: element.fontSize,
      isBold: element.isBold,
      isItalic: element.isItalic,
    ),
    StampElement() => StampMark(
      kind: StampMarkKind.image,
      pageIndex: element.pageIndex,
      colour: element.colour,
      rect: element.rect,
      imagePath: element.imagePath,
    ),
  };
}

final NotifierProvider<AnnotationController, AnnotationSession>
annotationControllerProvider =
    NotifierProvider<AnnotationController, AnnotationSession>(
      AnnotationController.new,
      name: 'annotationController',
    );
