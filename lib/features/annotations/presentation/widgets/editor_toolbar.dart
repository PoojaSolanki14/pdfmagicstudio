import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/placed_element.dart';
import '../page_editor_screen.dart';

/// What a tap or drag on the canvas does.
enum EditorTool {
  pen('Pen', Icons.edit_rounded),
  shape('Shape', Icons.category_rounded),
  text('Text', Icons.title_rounded),
  signature('Signature', Icons.draw_rounded);

  const EditorTool(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// The editor's controls: tool, colour, stroke weight, and whatever the
/// current selection can do.
///
/// Contextual rather than exhaustive. A stroke-width slider means nothing when
/// a signature is selected, and a "delete" button means nothing when nothing
/// is. Showing every control always would fill a phone's bottom third with
/// things that do not apply.
class EditorToolbar extends StatelessWidget {
  const EditorToolbar({
    required this.mode,
    required this.tool,
    required this.colour,
    required this.strokeWidth,
    required this.shapeKind,
    required this.selected,
    required this.onToolChanged,
    required this.onColourChanged,
    required this.onStrokeChanged,
    required this.onShapeChanged,
    required this.onDeleteSelected,
    required this.onEditText,
    required this.onPickSignature,
    super.key,
  });

  final EditorMode mode;
  final EditorTool tool;
  final int colour;
  final double strokeWidth;
  final ShapeKind shapeKind;
  final PlacedElement? selected;

  final ValueChanged<EditorTool> onToolChanged;
  final ValueChanged<int> onColourChanged;
  final ValueChanged<double> onStrokeChanged;
  final ValueChanged<ShapeKind> onShapeChanged;
  final VoidCallback onDeleteSelected;
  final VoidCallback onEditText;
  final VoidCallback onPickSignature;

  /// A marker set: strong, distinguishable, and legible on white paper. The
  /// yellow is semi-transparent because that is what a highlighter is.
  static const List<int> _palette = <int>[
    0xFFD32F2F,
    0xFF1976D2,
    0xFF388E3C,
    0xFF000000,
    0x99FFEB3B,
  ];

  /// Which tools this mode offers. Sign shows the pen too, because initialling
  /// a form beside a signature is the same task.
  List<EditorTool> get _tools => switch (mode) {
    EditorMode.draw => const <EditorTool>[EditorTool.pen, EditorTool.shape],
    EditorMode.text => const <EditorTool>[EditorTool.text, EditorTool.pen],
    EditorMode.sign => const <EditorTool>[
      EditorTool.signature,
      EditorTool.text,
      EditorTool.pen,
    ],
  };

  bool get _showsStroke => tool == EditorTool.pen || tool == EditorTool.shape;

  bool get _showsColour => selected is! StampElement;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (selected != null)
              _SelectionBar(
                selected: selected!,
                onDelete: onDeleteSelected,
                onEditText: onEditText,
              ),
            Row(
              children: <Widget>[
                for (final EditorTool value in _tools)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: _ToolButton(
                      tool: value,
                      isActive: value == tool,
                      onTap: () => value == EditorTool.signature
                          ? onPickSignature()
                          : onToolChanged(value),
                    ),
                  ),
                const Spacer(),
                if (_showsColour)
                  for (final int swatch in _palette)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.xs),
                      child: _Swatch(
                        argb: swatch,
                        isSelected: swatch == colour,
                        onTap: () => onColourChanged(swatch),
                      ),
                    ),
              ],
            ),
            if (tool == EditorTool.shape) ...<Widget>[
              AppSpacing.vSm,
              _ShapePicker(kind: shapeKind, onChanged: onShapeChanged),
            ],
            if (_showsStroke)
              _StrokeSlider(
                width: strokeWidth,
                colour: colour,
                onChanged: onStrokeChanged,
              ),
          ],
        ),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.selected,
    required this.onDelete,
    required this.onEditText,
  });

  final PlacedElement selected;
  final VoidCallback onDelete;
  final VoidCallback onEditText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: context.colors.primary,
          ),
          AppSpacing.hSm,
          Expanded(
            child: Text(
              selected.describe,
              style: context.texts.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (selected is TextBoxElement)
            TextButton.icon(
              onPressed: onEditText,
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: const Text('Edit'),
            ),
          IconButton(
            tooltip: 'Delete',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.delete_outline_rounded,
              color: context.colors.error,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.tool,
    required this.isActive,
    required this.onTap,
  });

  final EditorTool tool;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tool.label,
      child: IconButton.filledTonal(
        onPressed: onTap,
        isSelected: isActive,
        icon: Icon(tool.icon, size: 20),
        style: IconButton.styleFrom(
          backgroundColor: isActive
              ? context.colors.primary.withValues(alpha: 0.18)
              : Colors.transparent,
          foregroundColor: isActive
              ? context.colors.primary
              : context.colors.onSurfaceVariant,
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.argb,
    required this.isSelected,
    required this.onTap,
  });

  final int argb;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Colour',
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color(argb),
            border: Border.all(
              color: isSelected
                  ? context.colors.primary
                  : context.colors.outlineVariant,
              width: isSelected ? 3 : 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _ShapePicker extends StatelessWidget {
  const _ShapePicker({required this.kind, required this.onChanged});

  final ShapeKind kind;
  final ValueChanged<ShapeKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<ShapeKind>(
      segments: const <ButtonSegment<ShapeKind>>[
        ButtonSegment<ShapeKind>(
          value: ShapeKind.line,
          icon: Icon(Icons.horizontal_rule_rounded),
        ),
        ButtonSegment<ShapeKind>(
          value: ShapeKind.arrow,
          icon: Icon(Icons.arrow_forward_rounded),
        ),
        ButtonSegment<ShapeKind>(
          value: ShapeKind.rectangle,
          icon: Icon(Icons.crop_square_rounded),
        ),
        ButtonSegment<ShapeKind>(
          value: ShapeKind.ellipse,
          icon: Icon(Icons.circle_outlined),
        ),
      ],
      selected: <ShapeKind>{kind},
      showSelectedIcon: false,
      onSelectionChanged: (Set<ShapeKind> picked) => onChanged(picked.first),
    );
  }
}

/// Stroke weight, previewed as a dot of the actual colour.
///
/// The numbers are fractions of the page width, which mean nothing to anyone;
/// the dot is the readable version of the same value.
class _StrokeSlider extends StatelessWidget {
  const _StrokeSlider({
    required this.width,
    required this.colour,
    required this.onChanged,
  });

  final double width;
  final int colour;
  final ValueChanged<double> onChanged;

  static const double _min = 0.001;
  static const double _max = 0.02;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 30,
          child: Center(
            child: Container(
              width: 4 + (width / _max) * 18,
              height: 4 + (width / _max) * 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(colour),
              ),
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: width.clamp(_min, _max),
            min: _min,
            max: _max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
