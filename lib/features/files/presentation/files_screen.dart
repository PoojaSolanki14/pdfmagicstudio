import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/failure.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../data/file_import_service.dart';
import '../domain/library_file.dart';
import '../domain/library_repository.dart';
import '../providers/library_providers.dart';
import 'widgets/file_actions_sheet.dart';
import 'widgets/file_tile.dart';

/// The document library.
class FilesScreen extends ConsumerStatefulWidget {
  const FilesScreen({super.key});

  @override
  ConsumerState<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends ConsumerState<FilesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _searchDebouncer = Debouncer(
    duration: const Duration(milliseconds: 250),
  );

  bool _isSearching = false;

  /// Ids rather than objects: the list re-emits on every library change, and a
  /// selection held as objects would silently drop items whose row was updated.
  final Set<int> _selected = <int>{};

  bool get _isSelectionMode => _selected.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebouncer.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) => _searchDebouncer(() {
    if (mounted) ref.read(libraryQueryProvider.notifier).setSearchTerm(value);
  });

  void _toggleSelection(LibraryFile file) => setState(() {
    if (!_selected.remove(file.id)) _selected.add(file.id);
  });

  void _clearSelection() => setState(_selected.clear);

  Future<void> _open(LibraryFile file) async {
    if (file.isMissing) {
      unawaited(_showMissing(file));
      return;
    }
    await ref.read(hapticServiceProvider).selection();
    if (!mounted) return;
    await context.pushNamed(
      AppRoutes.viewerName,
      pathParameters: <String, String>{'fileId': '${file.id}'},
    );
  }

  /// A record whose file has vanished. Offer the only useful action: drop it.
  Future<void> _showMissing(LibraryFile file) async {
    final bool remove = await AppFeedback.confirm(
      context,
      title: 'File not found',
      message:
          '"${file.title}" is no longer on this device. It may have been '
          'moved or deleted outside the app.',
      confirmLabel: 'Remove from library',
      cancelLabel: 'Keep',
      isDestructive: true,
      icon: Icons.error_outline_rounded,
    );
    if (!remove || !mounted) return;
    await ref.read(libraryActionsProvider.notifier).delete(file);
  }

  Future<void> _import() async {
    await ref.read(hapticServiceProvider).impact();
    final ImportOutcome outcome = await ref
        .read(libraryActionsProvider.notifier)
        .importFromPicker(scope: PickerScope.pdf);

    if (!mounted || outcome.isCancelled) return;

    final Failure? failure = outcome.failure;
    if (failure != null) {
      AppFeedback.failure(context, failure);
      return;
    }

    // Partial success is reported as a warning, not a success: telling someone
    // "added 9 documents" when they picked 10 hides the one that failed.
    if (outcome.hasPartialFailure) {
      AppFeedback.warning(context, outcome.summary);
    } else if (outcome.imported.isEmpty) {
      AppFeedback.error(context, outcome.summary);
    } else {
      AppFeedback.success(context, outcome.summary);
    }
  }

  Future<void> _deleteSelected(List<LibraryFile> visible) async {
    final List<LibraryFile> targets = visible
        .where((LibraryFile f) => _selected.contains(f.id))
        .toList();
    if (targets.isEmpty) return;

    final bool confirmed = await AppFeedback.confirm(
      context,
      title: targets.length == 1
          ? 'Remove this document?'
          : 'Remove ${targets.length} documents?',
      message:
          'They are removed from your library. The files themselves stay '
          'where they are on your device.',
      confirmLabel: 'Remove',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;

    await ref.read(libraryActionsProvider.notifier).deleteAll(targets);
    _clearSelection();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<LibraryFile>> files = ref.watch(libraryFilesProvider);
    final LibraryQuery query = ref.watch(libraryQueryProvider);
    final LibraryViewMode viewMode = ref.watch(libraryViewModeProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _Header(
              isSearching: _isSearching,
              controller: _searchController,
              selectedCount: _selected.length,
              viewMode: viewMode,
              onSearchChanged: _onSearchChanged,
              onToggleSearch: () {
                setState(() => _isSearching = !_isSearching);
                if (!_isSearching) {
                  _searchController.clear();
                  ref.read(libraryQueryProvider.notifier).setSearchTerm(null);
                }
              },
              onToggleView: () =>
                  ref.read(libraryViewModeProvider.notifier).toggle(),
              onSort: () => _SortSheet.show(context, ref),
              onCancelSelection: _clearSelection,
              onDeleteSelection: () =>
                  _deleteSelected(files.value ?? const <LibraryFile>[]),
            ),

            _FilterChips(
              active: query.filter,
              onChanged: (LibraryFilter filter) {
                _clearSelection();
                ref.read(libraryQueryProvider.notifier).setFilter(filter);
              },
            ),

            Expanded(
              child: files.when(
                loading: () => const _LoadingList(),
                error: (Object error, StackTrace stack) => ErrorStateView(
                  failure: error is Failure ? error : const UnknownFailure(),
                  onRetry: () => ref.invalidate(libraryFilesProvider),
                ),
                data: (List<LibraryFile> items) => items.isEmpty
                    ? _EmptyLibrary(
                        query: query,
                        onImport: _import,
                        onClearFilters: () {
                          _searchController.clear();
                          setState(() => _isSearching = false);
                          ref
                              .read(libraryQueryProvider.notifier)
                              .clearFilters();
                        },
                      )
                    : _FileList(
                        files: items,
                        viewMode: viewMode,
                        selected: _selected,
                        isSelectionMode: _isSelectionMode,
                        onTap: (LibraryFile f) =>
                            _isSelectionMode ? _toggleSelection(f) : _open(f),
                        onLongPress: _toggleSelection,
                        onMore: (LibraryFile f) =>
                            FileActionsSheet.show(context, f),
                      ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton.extended(
              onPressed: _import,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Import'),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.isSearching,
    required this.controller,
    required this.selectedCount,
    required this.viewMode,
    required this.onSearchChanged,
    required this.onToggleSearch,
    required this.onToggleView,
    required this.onSort,
    required this.onCancelSelection,
    required this.onDeleteSelection,
  });

  final bool isSearching;
  final TextEditingController controller;
  final int selectedCount;
  final LibraryViewMode viewMode;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onToggleSearch;
  final VoidCallback onToggleView;
  final VoidCallback onSort;
  final VoidCallback onCancelSelection;
  final VoidCallback onDeleteSelection;

  @override
  Widget build(BuildContext context) {
    if (selectedCount > 0) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          context.pageGutter.right,
          AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            IconButton(
              onPressed: onCancelSelection,
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Cancel selection',
            ),
            Expanded(
              child: Text(
                '$selectedCount selected',
                style: context.texts.titleMedium,
              ),
            ),
            IconButton(
              onPressed: onDeleteSelection,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: context.colors.error,
              ),
              tooltip: 'Remove selected',
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.pageGutter.left,
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: isSearching
          ? Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onSearchChanged,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'Search your documents',
                      prefixIcon: Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onToggleSearch,
                  child: const Text('Done'),
                ),
              ],
            )
          : Row(
              children: <Widget>[
                Expanded(
                  child: Text('Files', style: context.texts.headlineMedium),
                ),
                IconButton(
                  onPressed: onToggleSearch,
                  icon: const Icon(Icons.search_rounded),
                  tooltip: 'Search',
                ),
                IconButton(
                  onPressed: onToggleView,
                  icon: Icon(
                    viewMode == LibraryViewMode.list
                        ? Icons.grid_view_rounded
                        : Icons.view_list_rounded,
                  ),
                  tooltip: viewMode == LibraryViewMode.list
                      ? 'Grid view'
                      : 'List view',
                ),
                IconButton(
                  onPressed: onSort,
                  icon: const Icon(Icons.sort_rounded),
                  tooltip: 'Sort',
                ),
              ],
            ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.active, required this.onChanged});

  final LibraryFilter active;
  final ValueChanged<LibraryFilter> onChanged;

  static const Map<LibraryFilter, String> _labels = <LibraryFilter, String>{
    LibraryFilter.all: 'All',
    LibraryFilter.recent: 'Recent',
    LibraryFilter.favourites: 'Favourites',
    LibraryFilter.scanned: 'Scans',
    LibraryFilter.created: 'Created',
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: context.pageGutter,
        children: _labels.entries
            .map(
              (MapEntry<LibraryFilter, String> entry) => Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: FilterChip(
                  label: Text(entry.value),
                  selected: active == entry.key,
                  onSelected: (_) => onChanged(entry.key),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _FileList extends StatelessWidget {
  const _FileList({
    required this.files,
    required this.viewMode,
    required this.selected,
    required this.isSelectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onMore,
  });

  final List<LibraryFile> files;
  final LibraryViewMode viewMode;
  final Set<int> selected;
  final bool isSelectionMode;
  final ValueChanged<LibraryFile> onTap;
  final ValueChanged<LibraryFile> onLongPress;
  final ValueChanged<LibraryFile> onMore;

  @override
  Widget build(BuildContext context) {
    if (viewMode == LibraryViewMode.grid) {
      return GridView.builder(
        padding: EdgeInsets.fromLTRB(
          context.pageGutter.left,
          AppSpacing.sm,
          context.pageGutter.right,
          // Clears the extended FAB.
          AppSpacing.giant + AppSpacing.xxl,
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: context.responsive<int>(
            compact: 2,
            medium: 3,
            expanded: 4,
          ),
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 0.72,
        ),
        itemCount: files.length,
        itemBuilder: (BuildContext context, int index) {
          final LibraryFile file = files[index];
          return FileGridCard(
            file: file,
            isSelected: selected.contains(file.id),
            isSelectionMode: isSelectionMode,
            onTap: () => onTap(file),
            onLongPress: () => onLongPress(file),
          );
        },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: AppSpacing.giant + AppSpacing.xxl,
      ),
      itemCount: files.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 80),
      itemBuilder: (BuildContext context, int index) {
        final LibraryFile file = files[index];
        return FileListTile(
          file: file,
          isSelected: selected.contains(file.id),
          isSelectionMode: isSelectionMode,
          onTap: () => onTap(file),
          onLongPress: () => onLongPress(file),
          onMore: () => onMore(file),
        );
      },
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) => ListView.builder(
    itemCount: 8,
    itemBuilder: (_, _) => const FileTileSkeleton(),
  );
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({
    required this.query,
    required this.onImport,
    required this.onClearFilters,
  });

  final LibraryQuery query;
  final VoidCallback onImport;
  final VoidCallback onClearFilters;

  bool get _isFiltered =>
      query.filter != LibraryFilter.all ||
      (query.searchTerm ?? '').isNotEmpty ||
      query.tag != null;

  @override
  Widget build(BuildContext context) {
    if (_isFiltered) {
      final String? term = query.searchTerm;
      return EmptyStateView(
        icon: Icons.search_off_rounded,
        title: term == null ? 'Nothing here' : 'No matches for "$term"',
        message: 'Try a different search, or clear the filters.',
        actionLabel: 'Clear filters',
        onAction: onClearFilters,
      );
    }

    return EmptyStateView(
      icon: Icons.folder_open_rounded,
      title: 'Your library is empty',
      message:
          'Import a PDF to get started. Documents you create with the tools '
          'land here automatically.',
      actionLabel: 'Import a PDF',
      onAction: onImport,
    );
  }
}

class _SortSheet extends ConsumerWidget {
  const _SortSheet();

  static Future<void> show(BuildContext context, WidgetRef ref) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        builder: (BuildContext context) => const _SortSheet(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LibrarySort active = ref.watch(
      libraryQueryProvider.select((LibraryQuery q) => q.sort),
    );

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xxl,
              AppSpacing.sm,
              AppSpacing.xxl,
              AppSpacing.md,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Sort by', style: context.texts.titleLarge),
            ),
          ),
          // RadioGroup owns the selection for its subtree; the per-tile
          // `groupValue`/`onChanged` pair was deprecated after Flutter 3.32.
          RadioGroup<LibrarySort>(
            groupValue: active,
            onChanged: (LibrarySort? value) {
              if (value == null) return;
              ref.read(libraryQueryProvider.notifier).setSort(value);
              Navigator.of(context).pop();
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: LibrarySort.values
                  .map(
                    (LibrarySort sort) => RadioListTile<LibrarySort>(
                      value: sort,
                      title: Text(sort.label),
                    ),
                  )
                  .toList(),
            ),
          ),
          AppSpacing.vLg,
        ],
      ),
    );
  }
}
