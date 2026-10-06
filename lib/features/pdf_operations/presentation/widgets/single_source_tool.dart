import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pdf_operation.dart';
import 'source_picker.dart';

/// The document-choosing half of every single-source tool.
///
/// Six of the seven tools in this phase open on "choose a PDF", swap it through
/// the same sheet, and must throw away whatever the user had selected when the
/// document changes — a page range typed against a 40-page report means
/// something quite different against a 3-page receipt. Written once here rather
/// than six times, subtly differently.
///
/// A tool mixes this in and implements [onSourceChanged] to clear its own
/// state. It stays in charge of its layout, its action and its summary.
mixin SingleSourceToolState<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  SourceDocument? _source;

  /// The chosen document, or null before one has been picked.
  SourceDocument? get source => _source;

  bool get hasSource => _source != null;

  /// Page count of the chosen document, or zero when there is none. Saves
  /// every call site a null check it would only ever answer one way.
  int get pageCount => _source?.pageCount ?? 0;

  /// Called after the document changes, including the first time one is
  /// chosen. Implementations reset any selection derived from the old document.
  void onSourceChanged(SourceDocument? source);

  /// Opens the picker and adopts whatever comes back.
  Future<void> chooseSource() async {
    final List<SourceDocument> picked = await SourcePickerSheet.pick(
      context,
      ref,
    );
    if (picked.isEmpty || !mounted) return;
    setState(() => _source = picked.first);
    onSourceChanged(_source);
  }

  /// Adopts a document the tool obtained some other way — a deep link, or a
  /// hand-off from the viewer's overflow menu.
  void adoptSource(SourceDocument source) {
    setState(() => _source = source);
    onSourceChanged(source);
  }
}
