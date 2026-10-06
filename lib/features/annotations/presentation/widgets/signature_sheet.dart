import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_signaturepad/signaturepad.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../data/signature_store.dart';
import '../../providers/annotation_providers.dart';

/// Picks a signature: draw a new one, or reuse one already saved.
///
/// Saved signatures come first when there are any. Signing a document is a
/// thing people do repeatedly with the *same* signature, and redrawing it every
/// time both wastes their effort and produces a visibly different mark each
/// time — which is the opposite of what a signature is for.
class SignatureSheet extends ConsumerStatefulWidget {
  const SignatureSheet({super.key});

  /// Presents the sheet and returns the chosen signature, or null.
  static Future<SavedSignature?> pick(BuildContext context) =>
      AppFeedback.sheet<SavedSignature>(
        context,
        title: 'Signature',
        child: const SignatureSheet(),
      );

  @override
  ConsumerState<SignatureSheet> createState() => _SignatureSheetState();
}

class _SignatureSheetState extends ConsumerState<SignatureSheet> {
  final GlobalKey<SfSignaturePadState> _padKey =
      GlobalKey<SfSignaturePadState>();

  Color _ink = const Color(0xFF1A237E);
  bool _isSaving = false;
  bool _hasDrawn = false;

  /// Blue and black, because those are the two colours anyone signs in.
  static const List<Color> _inkColours = <Color>[
    Color(0xFF1A237E),
    Color(0xFF000000),
  ];

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<SavedSignature>> saved = ref.watch(
      savedSignaturesProvider,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        0,
        AppSpacing.xxl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          saved.maybeWhen(
            data: (List<SavedSignature> signatures) => signatures.isEmpty
                ? const SizedBox.shrink()
                : _SavedRow(
                    signatures: signatures,
                    onPick: (SavedSignature s) => Navigator.of(context).pop(s),
                    onDelete: _delete,
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
          Text('Draw a new signature', style: context.texts.titleSmall),
          AppSpacing.vMd,
          _Pad(padKey: _padKey, ink: _ink, onDraw: _markDrawn),
          AppSpacing.vMd,
          Row(
            children: <Widget>[
              for (final Color colour in _inkColours)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: _InkSwatch(
                    colour: colour,
                    isSelected: colour == _ink,
                    onTap: () => setState(() => _ink = colour),
                  ),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: const Text('Clear'),
              ),
            ],
          ),
          AppSpacing.vMd,
          PrimaryButton(
            label: 'Use this signature',
            icon: Icons.check_rounded,
            isLoading: _isSaving,
            isEnabled: _hasDrawn,
            onPressed: _hasDrawn ? _save : null,
          ),
        ],
      ),
    );
  }

  void _markDrawn() {
    if (!_hasDrawn) setState(() => _hasDrawn = true);
  }

  void _clear() {
    _padKey.currentState?.clear();
    setState(() => _hasDrawn = false);
  }

  Future<void> _delete(SavedSignature signature) async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Delete this signature?',
      message: 'It will be removed from this device.',
      confirmLabel: 'Delete',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed) return;

    await ref.read(signatureStoreProvider).delete(signature);
    ref.invalidate(savedSignaturesProvider);
  }

  Future<void> _save() async {
    final SfSignaturePadState? pad = _padKey.currentState;
    if (pad == null) return;

    setState(() => _isSaving = true);

    final ui.Image drawn = await pad.toImage(
      pixelRatio: signatureCapturePixelRatio,
    );
    final Result<SavedSignature> result = await ref
        .read(signatureStoreProvider)
        .save(drawn);

    if (!mounted) return;
    setState(() => _isSaving = false);

    final Failure? failure = result.failureOrNull;
    if (failure != null) {
      AppFeedback.failure(context, failure);
      return;
    }

    ref.invalidate(savedSignaturesProvider);
    Navigator.of(context).pop(result.valueOrNull);
  }
}

/// The drawing surface.
///
/// Held at a wide aspect because signatures are wide, and on a light background
/// regardless of theme: a signature is stamped onto white paper, and drawing it
/// white-on-black would show the user something quite unlike the result.
class _Pad extends StatelessWidget {
  const _Pad({required this.padKey, required this.ink, required this.onDraw});

  final GlobalKey<SfSignaturePadState> padKey;
  final Color ink;
  final VoidCallback onDraw;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2.4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadii.rMd,
          border: Border.all(color: context.colors.outlineVariant),
          color: Colors.white,
        ),
        child: ClipRRect(
          borderRadius: AppRadii.rMd,
          child: Stack(
            children: <Widget>[
              // A guide line, the way a paper form has one.
              Positioned(
                left: AppSpacing.xl,
                right: AppSpacing.xl,
                bottom: 28,
                child: Container(height: 1, color: const Color(0xFFE0E0E0)),
              ),
              SfSignaturePad(
                key: padKey,
                strokeColor: ink,
                minimumStrokeWidth: 1.5,
                maximumStrokeWidth: 4,
                onDrawEnd: onDraw,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({
    required this.signatures,
    required this.onPick,
    required this.onDelete,
  });

  final List<SavedSignature> signatures;
  final ValueChanged<SavedSignature> onPick;
  final ValueChanged<SavedSignature> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Saved signatures', style: context.texts.titleSmall),
        AppSpacing.vMd,
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: signatures.length,
            separatorBuilder: (BuildContext _, int _) => AppSpacing.hMd,
            itemBuilder: (BuildContext context, int index) {
              final SavedSignature signature = signatures[index];
              return _SavedTile(
                signature: signature,
                onTap: () => onPick(signature),
                onLongPress: () => onDelete(signature),
              );
            },
          ),
        ),
        AppSpacing.vXl,
      ],
    );
  }
}

class _SavedTile extends StatelessWidget {
  const _SavedTile({
    required this.signature,
    required this.onTap,
    required this.onLongPress,
  });

  final SavedSignature signature;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message:
          'Saved ${signature.savedAt.asRelativeLabel}. '
          'Long-press to delete.',
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: AppRadii.rMd,
        child: Container(
          width: 150,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rMd,
            color: Colors.white,
            border: Border.all(color: context.colors.outlineVariant),
          ),
          child: Image.file(
            signature.file,
            fit: BoxFit.contain,
            errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
                const Icon(Icons.broken_image_outlined, size: 18),
          ),
        ),
      ),
    );
  }
}

class _InkSwatch extends StatelessWidget {
  const _InkSwatch({
    required this.colour,
    required this.isSelected,
    required this.onTap,
  });

  final Color colour;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ink colour',
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colour,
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
