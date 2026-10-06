import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tool_card.dart';

/// The full tool catalogue, grouped by category and searchable.
///
/// Search runs against the catalog's synonym index rather than labels alone, so
/// typing "docx" finds "PDF to Word" — the term users actually have in mind is
/// usually the file format, not the feature name.
class ToolsScreen extends ConsumerStatefulWidget {
  const ToolsScreen({super.key});

  @override
  ConsumerState<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends ConsumerState<ToolsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer = Debouncer(
    duration: const Duration(milliseconds: 180),
  );

  String _query = '';
  ToolCategory? _categoryFilter;

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debouncer(() {
      if (mounted) setState(() => _query = value);
    });
  }

  void _openTool(PdfTool tool) {
    ref.read(hapticServiceProvider).selection();
    ref.read(analyticsServiceProvider).logToolOpened(tool.id);
    context.pushNamed(
      AppRoutes.toolName,
      pathParameters: <String, String>{'toolId': tool.id},
    );
  }

  List<PdfTool> get _results {
    final List<PdfTool> base = _query.isBlank
        ? PdfToolCatalog.all
        : PdfToolCatalog.search(_query);
    if (_categoryFilter == null) return base;
    return base
        .where((PdfTool t) => t.category == _categoryFilter)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final List<PdfTool> results = _results;
    final bool isFiltered = !_query.isBlank || _categoryFilter != null;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.pageGutter.left,
                AppSpacing.lg,
                context.pageGutter.right,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Tools', style: context.texts.headlineMedium),
                  AppSpacing.vLg,
                  TextField(
                    controller: _searchController,
                    onChanged: _onQueryChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search tools, formats or actions',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isBlank
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: context.pageGutter,
                itemCount: ToolCategory.values.length + 1,
                separatorBuilder: (_, _) => AppSpacing.hSm,
                itemBuilder: (BuildContext context, int index) {
                  if (index == 0) {
                    return FilterChip(
                      label: const Text('All'),
                      selected: _categoryFilter == null,
                      onSelected: (_) => setState(() => _categoryFilter = null),
                    );
                  }
                  final ToolCategory category = ToolCategory.values[index - 1];
                  final bool selected = _categoryFilter == category;
                  return FilterChip(
                    label: Text(category.label),
                    avatar: Icon(
                      category.icon,
                      size: 16,
                      color: selected
                          ? category.accent
                          : context.colors.onSurfaceVariant,
                    ),
                    selected: selected,
                    onSelected: (bool value) => setState(
                      () => _categoryFilter = value ? category : null,
                    ),
                  );
                },
              ),
            ),

            Expanded(
              child: results.isEmpty
                  ? EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No tools match "$_query"',
                      message:
                          'Try a format like "docx", or browse a category '
                          'instead.',
                      actionLabel: 'Clear filters',
                      onAction: () {
                        _searchController.clear();
                        setState(() {
                          _query = '';
                          _categoryFilter = null;
                        });
                      },
                    )
                  : isFiltered
                  ? _FlatToolList(tools: results, onTap: _openTool)
                  : _GroupedToolList(onTap: _openTool),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlatToolList extends StatelessWidget {
  const _FlatToolList({required this.tools, required this.onTap});

  final List<PdfTool> tools;
  final void Function(PdfTool tool) onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: AppSpacing.xxxl,
      ),
      itemCount: tools.length,
      itemBuilder: (BuildContext context, int index) =>
          ToolListTile(tool: tools[index], onTap: () => onTap(tools[index])),
    );
  }
}

class _GroupedToolList extends StatelessWidget {
  const _GroupedToolList({required this.onTap});

  final void Function(PdfTool tool) onTap;

  @override
  Widget build(BuildContext context) {
    final Map<ToolCategory, List<PdfTool>> grouped = PdfToolCatalog.grouped();
    final List<ToolCategory> categories = grouped.keys
        .where((ToolCategory c) => grouped[c]!.isNotEmpty)
        .toList(growable: false);

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
      itemCount: categories.length,
      itemBuilder: (BuildContext context, int index) {
        final ToolCategory category = categories[index];
        final List<PdfTool> tools = grouped[category]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.pageGutter.left,
                AppSpacing.xxl,
                context.pageGutter.right,
                AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  Icon(category.icon, size: 18, color: category.accent),
                  AppSpacing.hSm,
                  Text(category.label, style: context.texts.titleMedium),
                  AppSpacing.hSm,
                  Text(
                    '${tools.length}',
                    style: context.texts.labelSmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            ...tools.map(
              (PdfTool tool) =>
                  ToolListTile(tool: tool, onTap: () => onTap(tool)),
            ),
          ],
        );
      },
    );
  }
}
