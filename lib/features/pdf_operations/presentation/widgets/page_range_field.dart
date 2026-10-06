import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/page_selection.dart';

/// Text entry for a page expression, validated as the user types.
///
/// The validation is live and non-blocking: the field shows what it understood
/// ("6 pages · 1–3, 8–10") or why it did not, and reports the selection upward
/// only when it parses. A user typing `1-` mid-expression sees a hint, not a
/// red error — the error appears when the fragment is finished and still wrong.
class PageRangeField extends StatefulWidget {
  const PageRangeField({
    required this.pageCount,
    required this.onChanged,
    super.key,
    this.initialExpression = '',
    this.label = 'Pages',
    this.autofocus = false,
  });

  final int pageCount;

  /// Fires with the parsed selection, or null while the text does not parse.
  final ValueChanged<PageSelection?> onChanged;

  final String initialExpression;
  final String label;
  final bool autofocus;

  @override
  State<PageRangeField> createState() => _PageRangeFieldState();
}

class _PageRangeFieldState extends State<PageRangeField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialExpression,
  );

  PageSelection? _selection;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialExpression.isNotEmpty) {
      _evaluate(widget.initialExpression);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _evaluate(String text) {
    if (text.trim().isEmpty) {
      setState(() {
        _selection = null;
        _error = null;
      });
      widget.onChanged(null);
      return;
    }

    // A trailing separator or dash means the user is still typing. Reporting
    // "that is not a page range" at that moment is technically true and
    // practically hostile.
    final bool midEntry = RegExp(r'[-–—,;]\s*$').hasMatch(text);

    final PageExpressionResult result = PageExpression.parse(
      text,
      pageCount: widget.pageCount,
    );

    setState(() {
      switch (result) {
        case PageExpressionParsed(:final PageSelection selection):
          _selection = selection;
          _error = null;
        case PageExpressionInvalid(:final String message):
          _selection = null;
          _error = midEntry ? null : message;
      }
    });

    widget.onChanged(_selection);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: _controller,
          autofocus: widget.autofocus,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          inputFormatters: <TextInputFormatter>[
            // Digits, separators and the keywords the parser understands.
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,;\-–—\s a-zA-Z*]')),
            LengthLimitingTextInputFormatter(120),
          ],
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'e.g. 1-3, 5, 8-${widget.pageCount}',
            errorText: _error,
            prefixIcon: const Icon(Icons.filter_list_rounded),
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      _evaluate('');
                    },
                  ),
          ),
          onChanged: _evaluate,
        ),
        AppSpacing.vSm,
        _Summary(selection: _selection, hasError: _error != null),
        AppSpacing.vMd,
        _Shortcuts(
          pageCount: widget.pageCount,
          onPick: (String expression) {
            _controller.text = expression;
            _evaluate(expression);
          },
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.selection, required this.hasError});

  final PageSelection? selection;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    if (hasError) return const SizedBox(height: 18);

    final String text = selection == null
        ? 'Type page numbers, or use a shortcut below'
        : selection!.describe();

    return SizedBox(
      height: 18,
      child: Text(
        text,
        style: context.texts.bodySmall?.copyWith(
          color: selection == null
              ? context.colors.onSurfaceVariant
              : context.colors.primary,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// The four selections people actually want, one tap each.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.pageCount, required this.onPick});

  final int pageCount;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        _Chip(label: 'All pages', onTap: () => onPick('1-$pageCount')),
        _Chip(label: 'Odd', onTap: () => onPick('odd')),
        _Chip(label: 'Even', onTap: () => onPick('even')),
        if (pageCount > 2)
          _Chip(
            label: 'First half',
            onTap: () => onPick('1-${(pageCount / 2).ceil()}'),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      ActionChip(label: Text(label), onPressed: onTap);
}
