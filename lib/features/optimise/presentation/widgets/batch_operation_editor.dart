import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../pdf_operations/domain/compression.dart';
import '../../../pdf_operations/domain/document_settings.dart';
import '../../../pdf_operations/domain/page_overlay.dart';
import '../../../pdf_operations/domain/page_plan.dart';
import '../../../security/presentation/widgets/password_field.dart';
import '../../domain/batch_operation.dart';
import 'compression_level_picker.dart';

/// Picks the operation a batch will run, and configures it.
///
/// One settings panel per operation, switched by the chips at the top. The
/// panels are deliberately smaller than the single-document tools they mirror:
/// a setting only belongs here if it means the same thing for every document in
/// the queue, and the ones that do not — a page range, a crop, a signature's
/// position — are why those tools take one document at a time.
class BatchOperationEditor extends StatefulWidget {
  const BatchOperationEditor({
    required this.operation,
    required this.onChanged,
    super.key,
    this.isEnabled = true,
  });

  final BatchOperation operation;
  final ValueChanged<BatchOperation> onChanged;

  /// False while a run is in progress — changing the operation under a queue
  /// that is halfway through it would make the output list a lie.
  final bool isEnabled;

  @override
  State<BatchOperationEditor> createState() => _BatchOperationEditorState();
}

class _BatchOperationEditorState extends State<BatchOperationEditor> {
  final TextEditingController _watermarkText = TextEditingController(
    text: 'DRAFT',
  );
  final TextEditingController _openPassword = TextEditingController();
  final TextEditingController _ownerPassword = TextEditingController();

  @override
  void dispose() {
    _watermarkText.dispose();
    _openPassword.dispose();
    _ownerPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Do this to every document', style: context.texts.titleSmall),
        AppSpacing.vSm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final BatchOperationKind kind in BatchOperationKind.values)
              ChoiceChip(
                label: Text(kind.label),
                selected: widget.operation.kind == kind,
                onSelected: widget.isEnabled
                    ? (_) => widget.onChanged(BatchOperation.defaultFor(kind))
                    : null,
              ),
          ],
        ),
        AppSpacing.vXs,
        Text(
          widget.operation.kind.detail,
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        AppSpacing.vXl,
        AbsorbPointer(
          absorbing: !widget.isEnabled,
          child: Opacity(
            opacity: widget.isEnabled ? 1 : 0.5,
            child: _panelFor(widget.operation),
          ),
        ),
      ],
    );
  }

  Widget _panelFor(BatchOperation operation) => switch (operation) {
    BatchCompress(:final CompressionSettings settings) =>
      CompressionLevelPicker(
        selected: settings.level,
        onSelected: (CompressionLevel level) =>
            widget.onChanged(BatchCompress(settings.copyWith(level: level))),
      ),
    BatchRotate(:final PageTurn turn) => _RotationChoice(
      turn: turn,
      onChanged: (PageTurn next) => widget.onChanged(BatchRotate(next)),
    ),
    BatchWatermark(:final Watermark watermark) => TextField(
      controller: _watermarkText,
      textCapitalization: TextCapitalization.characters,
      decoration: const InputDecoration(
        labelText: 'Watermark text',
        helperText: 'Stamped diagonally across every page of every document.',
      ),
      onChanged: (String text) =>
          widget.onChanged(BatchWatermark(watermark.copyWith(text: text))),
    ),
    BatchProtect(:final DocumentProtection protection) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PasswordField(
          controller: _openPassword,
          label: 'Password to open',
          showStrength: true,
          onChanged: (String value) => widget.onChanged(
            BatchProtect(protection.copyWith(openPassword: value)),
          ),
        ),
        AppSpacing.vLg,
        PasswordField(
          controller: _ownerPassword,
          label: 'Owner password',
          helper:
              'Needed to change the protection later. Must differ from the '
              'password above.',
          onChanged: (String value) => widget.onChanged(
            BatchProtect(protection.copyWith(ownerPassword: value)),
          ),
        ),
        AppSpacing.vMd,
        Text(
          'Every document in the queue gets the same password. A document that '
          'is already encrypted will fail rather than be re-encrypted, and the '
          'others carry on.',
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
    BatchUnlock() => Text(
      'Each document is written out without its password. Only documents you '
      'can already open can be unlocked — a forgotten password cannot be '
      'recovered by this app or any other.',
      style: context.texts.bodySmall?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
    ),
  };
}

class _RotationChoice extends StatelessWidget {
  const _RotationChoice({required this.turn, required this.onChanged});

  final PageTurn turn;
  final ValueChanged<PageTurn> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<PageTurn>(
      segments: const <ButtonSegment<PageTurn>>[
        ButtonSegment<PageTurn>(
          value: PageTurn.quarter,
          icon: Icon(Icons.rotate_right_rounded),
          label: Text('90° right'),
        ),
        ButtonSegment<PageTurn>(
          value: PageTurn.half,
          icon: Icon(Icons.flip_camera_android_rounded),
          label: Text('180°'),
        ),
        ButtonSegment<PageTurn>(
          value: PageTurn.threeQuarter,
          icon: Icon(Icons.rotate_left_rounded),
          label: Text('90° left'),
        ),
      ],
      selected: <PageTurn>{turn},
      showSelectedIcon: false,
      onSelectionChanged: (Set<PageTurn> next) => onChanged(next.first),
    );
  }
}
