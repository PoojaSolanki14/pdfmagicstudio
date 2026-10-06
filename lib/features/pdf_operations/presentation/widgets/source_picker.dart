import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../files/domain/library_file.dart';
import '../../../files/domain/library_repository.dart';
import '../../../files/presentation/widgets/file_thumbnail.dart';
import '../../../files/providers/library_providers.dart';
import '../../domain/pdf_operation.dart';
import '../../domain/pdf_operations_repository.dart';
import '../../providers/pdf_operations_providers.dart';
import 'password_prompt.dart';

/// Chooses the document(s) a tool will work on.
///
/// The library is offered first and the device picker second, which is the
/// opposite of most PDF apps and is the point: a user who has already imported
/// a document should not have to go back out to the system file browser to find
/// it again. The device picker is one tap away for everything else.
///
/// Multi-select preserves *tap order*, not list order. Merging is the tool that
/// needs this and it is the whole reason the sheet returns a list rather than a
/// set — the order the user tapped is the order they want the pages in.
class SourcePickerSheet extends ConsumerStatefulWidget {
  const SourcePickerSheet({
    required this.allowMultiple,
    super.key,
    this.excludePaths = const <String>{},
    this.minimumSelection = 2,
  });

  final bool allowMultiple;

  /// Documents already chosen, greyed out so the user cannot pick a duplicate
  /// by accident. Merging the same file twice is legal but almost never meant.
  final Set<String> excludePaths;

  /// How few documents the sheet will accept when [allowMultiple] is set.
  ///
  /// Two by default, because a merge of one is not a merge. Batch passes one:
  /// adding a single document to a queue that already has six is an ordinary
  /// thing to want, and a picker that refuses it is a dead end.
  final int minimumSelection;

  /// Presents the sheet and resolves the picked documents into operation
  /// inputs, reading page counts for anything the library has not inspected.
  ///
  /// Returns an empty list when the user backs out.
  static Future<List<SourceDocument>> pick(
    BuildContext context,
    WidgetRef ref, {
    bool allowMultiple = false,
    Set<String> excludePaths = const <String>{},
    int minimumSelection = 2,
  }) async {
    final _PickerOutcome? outcome = await AppFeedback.sheet<_PickerOutcome>(
      context,
      title: allowMultiple ? 'Choose documents' : 'Choose a document',
      child: SourcePickerSheet(
        allowMultiple: allowMultiple,
        excludePaths: excludePaths,
        minimumSelection: minimumSelection,
      ),
    );

    if (outcome == null) return const <SourceDocument>[];

    final PdfOperationsRepository repository = ref.read(
      pdfOperationsRepositoryProvider,
    );
    final List<SourceDocument> sources = <SourceDocument>[];
    final List<String> unreadable = <String>[];

    for (final LibraryFile file in outcome.libraryFiles) {
      SourceDocument? source = await sourceFromLibraryFile(repository, file);

      // A document that will not open is usually encrypted rather than broken,
      // and the user very often knows the password. Asking is a better answer
      // than "that file could not be read", and doing it here means every tool
      // gets it rather than only the ones that thought about encryption.
      if (source == null && context.mounted) {
        source = await _unlock(context, repository, file);
      }

      if (source != null) {
        sources.add(source);
      } else {
        unreadable.add(file.displayName);
      }
    }

    if (unreadable.isNotEmpty && context.mounted) {
      AppFeedback.warning(
        context,
        unreadable.length == 1
            ? '${unreadable.first} could not be read. It may be locked or '
                  'damaged.'
            : '${unreadable.length} documents could not be read.',
      );
    }

    return sources;
  }

  /// Prompts for a password and retries, up to [_passwordAttempts] times.
  ///
  /// Three attempts rather than unlimited: past three the user is guessing, and
  /// a dialog that will not go away is worse than one that lets them come back.
  static Future<SourceDocument?> _unlock(
    BuildContext context,
    PdfOperationsRepository repository,
    LibraryFile file,
  ) async {
    for (int attempt = 0; attempt < _passwordAttempts; attempt++) {
      if (!context.mounted) return null;

      final String? password = await PasswordPrompt.ask(
        context,
        documentName: file.displayName,
        wasWrong: attempt > 0,
      );
      if (password == null) return null;

      final SourceDocument? source = await sourceFromLibraryFile(
        repository,
        file,
        password: password,
      );
      if (source != null) return source;
    }
    return null;
  }

  static const int _passwordAttempts = 3;

  @override
  ConsumerState<SourcePickerSheet> createState() => _SourcePickerSheetState();
}

/// What the sheet hands back before page counts have been resolved.
///
/// Only library records: a document picked from the device is imported first,
/// so it arrives here as a record like any other. That is what keeps a tool's
/// input and the Files tab from disagreeing about what the user just chose.
class _PickerOutcome {
  const _PickerOutcome({required this.libraryFiles});

  final List<LibraryFile> libraryFiles;
}

class _SourcePickerSheetState extends ConsumerState<SourcePickerSheet> {
  /// Tap order, which is the order a merge will use.
  final List<LibraryFile> _selected = <LibraryFile>[];
  bool _isImporting = false;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<LibraryFile>> files = ref.watch(
      libraryListingProvider(const LibraryQuery(sort: LibrarySort.recent)),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xxl,
            0,
            AppSpacing.xxl,
            AppSpacing.md,
          ),
          child: SecondaryButton(
            label: 'Browse this device',
            icon: Icons.folder_open_rounded,
            isLoading: _isImporting,
            onPressed: _importFromDevice,
          ),
        ),
        Flexible(
          child: files.when(
            loading: () => const _PickerSkeleton(),
            error: (Object error, StackTrace _) => ErrorStateView(
              failure: error is Failure ? error : const UnknownFailure(),
              compact: true,
            ),
            data: _buildList,
          ),
        ),
        if (widget.allowMultiple)
          _MultiSelectBar(
            count: _selected.length,
            minimum: widget.minimumSelection,
            onConfirm: _selected.length < widget.minimumSelection
                ? null
                : () => Navigator.of(context).pop(
                    _PickerOutcome(
                      libraryFiles: List<LibraryFile>.of(_selected),
                    ),
                  ),
          ),
      ],
    );
  }

  Widget _buildList(List<LibraryFile> all) {
    final List<LibraryFile> pdfs = all
        .where((LibraryFile f) => f.isPdf && !f.isMissing)
        .toList(growable: false);

    if (pdfs.isEmpty) {
      return const EmptyStateView(
        icon: Icons.folder_off_rounded,
        title: 'No documents yet',
        message: 'Import a PDF and it will appear here.',
        compact: true,
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      itemCount: pdfs.length,
      itemBuilder: (BuildContext context, int index) {
        final LibraryFile file = pdfs[index];
        final bool excluded = widget.excludePaths.contains(file.path);
        final int order = _selected.indexWhere(
          (LibraryFile f) => f.id == file.id,
        );

        return _SourceTile(
          file: file,
          isExcluded: excluded,
          selectionOrder: order < 0 ? null : order + 1,
          showSelection: widget.allowMultiple,
          onTap: excluded ? null : () => _onTap(file),
        );
      },
    );
  }

  void _onTap(LibraryFile file) {
    if (!widget.allowMultiple) {
      Navigator.of(
        context,
      ).pop(_PickerOutcome(libraryFiles: <LibraryFile>[file]));
      return;
    }

    setState(() {
      final int at = _selected.indexWhere((LibraryFile f) => f.id == file.id);
      if (at >= 0) {
        _selected.removeAt(at);
      } else {
        _selected.add(file);
      }
    });
  }

  Future<void> _importFromDevice() async {
    setState(() => _isImporting = true);

    final ImportOutcome outcome = await ref
        .read(libraryActionsProvider.notifier)
        .importFromPicker(allowMultiple: widget.allowMultiple);

    if (!mounted) return;
    setState(() => _isImporting = false);

    if (outcome.isCancelled) return;
    if (outcome.imported.isEmpty) {
      AppFeedback.error(context, outcome.summary);
      return;
    }

    // Imported files are library records now, so they travel the same path as
    // anything picked from the list above.
    Navigator.of(context).pop(_PickerOutcome(libraryFiles: outcome.imported));
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.file,
    required this.isExcluded,
    required this.selectionOrder,
    required this.showSelection,
    required this.onTap,
  });

  final LibraryFile file;
  final bool isExcluded;

  /// One-based position in the selection, or null when unselected.
  final int? selectionOrder;

  final bool showSelection;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool selected = selectionOrder != null;

    return Opacity(
      opacity: isExcluded ? 0.4 : 1,
      child: ListTile(
        onTap: onTap,
        leading: FileThumbnail(file: file, width: 36, height: 44),
        title: Text(
          file.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.bodyLarge,
        ),
        subtitle: Text(
          <String>[
            if (file.pageCount != null)
              '${file.pageCount} ${file.pageCount == 1 ? 'page' : 'pages'}',
            file.sizeBytes.asFileSize,
            if (isExcluded) 'already chosen',
          ].join(' · '),
          style: context.texts.bodySmall,
        ),
        trailing: !showSelection
            ? const Icon(Icons.chevron_right_rounded)
            // The number, not a tick: in a merge the order is the information.
            : selected
            ? CircleAvatar(
                radius: 13,
                backgroundColor: context.colors.primary,
                child: Text(
                  '$selectionOrder',
                  style: context.texts.labelMedium?.copyWith(
                    color: context.colors.onPrimary,
                  ),
                ),
              )
            : Icon(
                Icons.radio_button_unchecked_rounded,
                color: context.colors.outline,
              ),
      ),
    );
  }
}

class _MultiSelectBar extends StatelessWidget {
  const _MultiSelectBar({
    required this.count,
    required this.minimum,
    required this.onConfirm,
  });

  final int count;
  final int minimum;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: PrimaryButton(
          label: count < minimum
              ? (minimum == 1
                    ? 'Choose a document'
                    : 'Choose at least $minimum')
              : 'Use $count ${count == 1 ? 'document' : 'documents'}',
          onPressed: onConfirm,
          isEnabled: onConfirm != null,
        ),
      ),
    );
  }
}

class _PickerSkeleton extends StatelessWidget {
  const _PickerSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      FileTileSkeleton(),
      FileTileSkeleton(),
      FileTileSkeleton(),
    ],
  );
}
