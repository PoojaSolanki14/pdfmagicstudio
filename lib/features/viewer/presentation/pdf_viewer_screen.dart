import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../core/error/failure.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../files/domain/library_file.dart';
import '../../files/providers/library_providers.dart';
import '../../settings/providers/app_settings_controller.dart';

/// Full-screen PDF reader.
///
/// Three behaviours here are worth knowing about:
///
///  * **Reading position is restored and saved.** The page is written back to
///    Isar on a throttle, not on every scroll event, because a fast flick
///    through a 400-page document would otherwise issue hundreds of writes.
///  * **Chrome auto-hides.** Tapping toggles it, so the page is not permanently
///    framed by a toolbar on a small screen.
///  * **Encrypted documents are handled inline.** Syncfusion raises a password
///    callback rather than failing, so the prompt is part of this screen.
class PdfViewerScreen extends ConsumerStatefulWidget {
  const PdfViewerScreen({required this.fileId, super.key, this.initialPage});

  final int fileId;

  /// 0-indexed page to open on, overriding the remembered position.
  ///
  /// Added in Phase 10 so an AI citation is a destination rather than a
  /// footnote: the answer says "p. 12" and the tap lands on page 12. It beats
  /// the reading position deliberately — someone who followed a citation asked
  /// for that page, not for wherever they left off.
  final int? initialPage;

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  final PdfViewerController _controller = PdfViewerController();
  final GlobalKey<SfPdfViewerState> _viewerKey = GlobalKey<SfPdfViewerState>();
  final TextEditingController _searchController = TextEditingController();

  /// Writes at most once a second, and always writes the final value — a
  /// dropped last write would lose exactly the position the user cared about.
  final Throttler _positionWriter = Throttler(
    duration: const Duration(seconds: 1),
  );

  PdfTextSearchResult? _searchResult;
  bool _isChromeVisible = true;
  bool _isSearching = false;
  bool _hasRestoredPosition = false;
  int _currentPage = 1;
  int _pageCount = 0;

  @override
  void dispose() {
    _positionWriter.dispose();
    _searchController.dispose();
    _searchResult?.removeListener(_onSearchChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  void _toggleChrome() => setState(() => _isChromeVisible = !_isChromeVisible);

  void _onPageChanged(PdfPageChangedDetails details, LibraryFile file) {
    _currentPage = details.newPageNumber;
    _positionWriter(() {
      ref
          .read(libraryActionsProvider.notifier)
          .saveReadPosition(file.id, _currentPage - 1);
    });
    if (mounted) setState(() {});
  }

  void _onDocumentLoaded(PdfDocumentLoadedDetails details, LibraryFile file) {
    _pageCount = details.document.pages.count;

    // Restore once. Re-running on a rebuild would fight the user's scrolling.
    //
    // An explicit target wins over the remembered position: someone who
    // followed a citation asked for that page, not for wherever they left off.
    final int? requested = widget.initialPage;
    if (!_hasRestoredPosition && (requested != null || file.lastReadPage > 0)) {
      _hasRestoredPosition = true;
      final int target = ((requested ?? file.lastReadPage) + 1).clamp(
        1,
        _pageCount,
      );
      _controller.jumpToPage(target);
    }

    unawaited(ref.read(libraryActionsProvider.notifier).markOpened(file));
    if (mounted) setState(() {});
  }

  void _onDocumentLoadFailed(PdfDocumentLoadFailedDetails details) {
    if (!mounted) return;
    AppFeedback.error(context, details.description);
  }

  Future<void> _search(String term) async {
    if (term.trim().isEmpty) return;

    _searchResult?.removeListener(_onSearchChanged);
    final PdfTextSearchResult result = _controller.searchText(term)
      ..addListener(_onSearchChanged);
    setState(() => _searchResult = result);
  }

  void _clearSearch() {
    _searchResult
      ?..removeListener(_onSearchChanged)
      ..clear();
    _searchController.clear();
    setState(() {
      _searchResult = null;
      _isSearching = false;
    });
  }

  Future<void> _jumpToPage() async {
    final int? page = await showDialog<int>(
      context: context,
      builder: (BuildContext context) =>
          _JumpToPageDialog(pageCount: _pageCount, current: _currentPage),
    );
    if (page != null) _controller.jumpToPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<LibraryFile?> file = ref.watch(
      libraryFileProvider(widget.fileId),
    );
    final bool nightMode = ref.watch(
      appSettingsProvider.select((AppSettings s) => s.readerNightMode),
    );

    return file.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (Object error, StackTrace stack) => Scaffold(
        appBar: AppBar(),
        body: ErrorStateView(
          failure: error is Failure ? error : const UnknownFailure(),
        ),
      ),
      data: (LibraryFile? document) {
        if (document == null) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyStateView(
              icon: Icons.help_outline_rounded,
              title: 'Document not found',
              message: 'It may have been removed from your library.',
              actionLabel: 'Go back',
              onAction: () => context.pop(),
            ),
          );
        }
        if (document.isMissing || !document.file.existsSync()) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'File not found',
              message:
                  '"${document.title}" is no longer on this device. It may '
                  'have been moved or deleted outside the app.',
              actionLabel: 'Go back',
              onAction: () => context.pop(),
            ),
          );
        }
        return _buildViewer(document, nightMode: nightMode);
      },
    );
  }

  Widget _buildViewer(LibraryFile file, {required bool nightMode}) {
    return Scaffold(
      backgroundColor: nightMode ? Colors.black : null,
      appBar: _isChromeVisible
          ? _buildAppBar(file, nightMode: nightMode)
          : null,
      body: Stack(
        children: <Widget>[
          GestureDetector(
            onTap: _toggleChrome,
            behavior: HitTestBehavior.translucent,
            child: ColorFiltered(
              // Inverting the rendered page is a genuine reading aid on OLED at
              // night. It is applied at the widget layer rather than to the
              // document, so nothing about the file changes.
              colorFilter: nightMode
                  ? const ColorFilter.matrix(<double>[
                      -1, 0, 0, 0, 255, //
                      0, -1, 0, 0, 255, //
                      0, 0, -1, 0, 255, //
                      0, 0, 0, 1, 0, //
                    ])
                  : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
              child: SfPdfViewer.file(
                file.file,
                key: _viewerKey,
                controller: _controller,
                canShowScrollHead: false,
                canShowScrollStatus: false,
                canShowPaginationDialog: false,
                enableDoubleTapZooming: true,
                enableTextSelection: true,
                onDocumentLoaded: (PdfDocumentLoadedDetails details) =>
                    _onDocumentLoaded(details, file),
                onDocumentLoadFailed: _onDocumentLoadFailed,
                onPageChanged: (PdfPageChangedDetails details) =>
                    _onPageChanged(details, file),
              ),
            ),
          ),

          if (_isChromeVisible)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _BottomBar(
                currentPage: _currentPage,
                pageCount: _pageCount,
                searchResult: _searchResult,
                onPrevious: _controller.previousPage,
                onNext: _controller.nextPage,
                onJump: _jumpToPage,
                onPreviousMatch: () => _searchResult?.previousInstance(),
                onNextMatch: () => _searchResult?.nextInstance(),
                onClearSearch: _clearSearch,
              ),
            ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    LibraryFile file, {
    required bool nightMode,
  }) {
    if (_isSearching) {
      return AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _clearSearch,
          tooltip: 'Close search',
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: _search,
          decoration: const InputDecoration(
            hintText: 'Search in document',
            border: InputBorder.none,
            filled: false,
          ),
        ),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () => _search(_searchController.text),
            tooltip: 'Find',
          ),
        ],
      );
    }

    return AppBar(
      title: Text(file.title, overflow: TextOverflow.ellipsis),
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: () => setState(() => _isSearching = true),
          tooltip: 'Search',
        ),
        IconButton(
          icon: Icon(
            file.isFavourite ? Icons.star_rounded : Icons.star_outline_rounded,
          ),
          onPressed: () =>
              ref.read(libraryActionsProvider.notifier).toggleFavourite(file),
          tooltip: file.isFavourite ? 'Unfavourite' : 'Favourite',
        ),
        PopupMenuButton<_ViewerAction>(
          onSelected: (_ViewerAction action) => _handleAction(action, file),
          itemBuilder: (BuildContext context) =>
              <PopupMenuEntry<_ViewerAction>>[
                PopupMenuItem<_ViewerAction>(
                  value: _ViewerAction.nightMode,
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      nightMode
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                    ),
                    title: Text(nightMode ? 'Day mode' : 'Night mode'),
                  ),
                ),
                const PopupMenuItem<_ViewerAction>(
                  value: _ViewerAction.share,
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.share_rounded),
                    title: Text('Share'),
                  ),
                ),
                const PopupMenuItem<_ViewerAction>(
                  value: _ViewerAction.details,
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('Details'),
                  ),
                ),
              ],
        ),
      ],
    );
  }

  Future<void> _handleAction(_ViewerAction action, LibraryFile file) async {
    switch (action) {
      case _ViewerAction.nightMode:
        final AppSettingsController settings = ref.read(
          appSettingsProvider.notifier,
        );
        final bool next = !ref.read(appSettingsProvider).readerNightMode;
        await settings.setReaderNightMode(enabled: next);

      case _ViewerAction.share:
        await ref.read(shareServiceProvider).shareFiles(<File>[
          file.file,
        ], subject: file.title);

      case _ViewerAction.details:
        if (!mounted) return;
        await AppFeedback.sheet<void>(
          context,
          title: 'Details',
          child: _DetailsSheet(file: file, pageCount: _pageCount),
        );
    }
  }
}

enum _ViewerAction { nightMode, share, details }

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.currentPage,
    required this.pageCount,
    required this.searchResult,
    required this.onPrevious,
    required this.onNext,
    required this.onJump,
    required this.onPreviousMatch,
    required this.onNextMatch,
    required this.onClearSearch,
  });

  final int currentPage;
  final int pageCount;
  final PdfTextSearchResult? searchResult;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onJump;
  final VoidCallback onPreviousMatch;
  final VoidCallback onNextMatch;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final PdfTextSearchResult? result = searchResult;
    final bool hasMatches = result != null && result.totalInstanceCount > 0;

    return Material(
      elevation: 8,
      color: context.colors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: hasMatches
              ? Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: onPreviousMatch,
                      icon: const Icon(Icons.keyboard_arrow_up_rounded),
                      tooltip: 'Previous match',
                    ),
                    IconButton(
                      onPressed: onNextMatch,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      tooltip: 'Next match',
                    ),
                    Expanded(
                      child: Text(
                        '${result.currentInstanceIndex} of '
                        '${result.totalInstanceCount} matches',
                        style: context.texts.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    TextButton(
                      onPressed: onClearSearch,
                      child: const Text('Done'),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    IconButton(
                      onPressed: currentPage > 1 ? onPrevious : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      tooltip: 'Previous page',
                    ),
                    TextButton(
                      onPressed: pageCount > 1 ? onJump : null,
                      child: Text(
                        pageCount == 0
                            ? '—'
                            : 'Page $currentPage of $pageCount',
                      ),
                    ),
                    IconButton(
                      onPressed: currentPage < pageCount ? onNext : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      tooltip: 'Next page',
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _JumpToPageDialog extends StatefulWidget {
  const _JumpToPageDialog({required this.pageCount, required this.current});

  final int pageCount;
  final int current;

  @override
  State<_JumpToPageDialog> createState() => _JumpToPageDialogState();
}

class _JumpToPageDialogState extends State<_JumpToPageDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.current}',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final int? page = int.tryParse(_controller.text.trim());
    if (page == null || page < 1 || page > widget.pageCount) {
      setState(() => _error = 'Enter a page between 1 and ${widget.pageCount}');
      return;
    }
    Navigator.of(context).pop(page);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Go to page'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
        ],
        textInputAction: TextInputAction.go,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Page number',
          helperText: '1 – ${widget.pageCount}',
          errorText: _error,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          child: const Text('Go'),
        ),
      ],
    );
  }
}

class _DetailsSheet extends StatelessWidget {
  const _DetailsSheet({required this.file, required this.pageCount});

  final LibraryFile file;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    final PdfMetadata? metadata = file.metadata;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        0,
        AppSpacing.xxl,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Row(label: 'File name', value: file.fileName),
          if (metadata?.title != null)
            _Row(label: 'Title', value: metadata!.title!),
          if (metadata?.author != null)
            _Row(label: 'Author', value: metadata!.author!),
          if (metadata?.subject != null)
            _Row(label: 'Subject', value: metadata!.subject!),
          _Row(
            label: 'Pages',
            value: '${pageCount > 0 ? pageCount : file.pageCount ?? 0}',
          ),
          _Row(label: 'Size', value: file.sizeBytes.asFileSize),
          _Row(label: 'Added', value: file.addedAt.asFullLabel),
          if (metadata?.producer != null)
            _Row(label: 'Producer', value: metadata!.producer!),
          if (file.tags.isNotEmpty)
            _Row(label: 'Tags', value: file.tags.join(', ')),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: context.texts.bodyMedium)),
        ],
      ),
    );
  }
}
