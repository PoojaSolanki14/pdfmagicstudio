import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';

/// Writes an unencrypted copy of a document whose password the user knows.
///
/// There is deliberately no password field here. The picker already asks for
/// one when a document will not open, and it has to — every tool needs that,
/// not just this one. By the time a document is on this screen it is open, so
/// the only remaining question is whether to save it without its protection.
///
/// What that means for the two kinds of locked document is worth being precise
/// about, and the screen says which one is in front of the user:
///
///  * one that asked for a password loses the password *and* any restrictions;
///  * one that opened without asking was only ever restricted, so it loses the
///    restrictions.
///
/// This removes protection the user can already get past. It does not break
/// encryption, and nothing here would help someone who does not have the
/// password.
class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen>
    with SingleSourceToolState<UnlockScreen> {
  @override
  void onSourceChanged(SourceDocument? source) => setState(() {});

  /// True when the picker had to ask for a password to open this document.
  bool get _neededPassword => (source?.password ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Save an unlocked copy',
      actionIcon: Icons.lock_open_rounded,
      onAction: hasSource ? _unlock : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vXxl,

                _StatusCard(neededPassword: _neededPassword),
                AppSpacing.vXl,

                _RemovalList(neededPassword: _neededPassword),
                AppSpacing.vXxl,

                Text(
                  'The original stays exactly as it is. The copy is saved '
                  'alongside it with nothing to open it with — treat it as you '
                  'would the contents.',
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a protected PDF';
    return _neededPassword
        ? 'Removes the open password and any restrictions'
        : 'Removes the restrictions — this document opened without a password';
  }

  Future<void> _unlock() async {
    final SourceDocument doc = source!;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .removeProtection(doc, onProgress: onProgress),
        );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.neededPassword});

  final bool neededPassword;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            neededPassword ? Icons.lock_rounded : Icons.shield_rounded,
            size: 20,
            color: context.colors.primary,
          ),
          AppSpacing.hMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  neededPassword
                      ? 'Opened with your password'
                      : 'Opened without a password',
                  style: context.texts.titleSmall,
                ),
                AppSpacing.vXxs,
                Text(
                  neededPassword
                      ? 'This document is encrypted. The copy will not be.'
                      : 'This document is not password protected, but it may '
                            'still carry restrictions on printing or copying.',
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RemovalList extends StatelessWidget {
  const _RemovalList({required this.neededPassword});

  final bool neededPassword;

  @override
  Widget build(BuildContext context) {
    final List<(IconData, String)> items = <(IconData, String)>[
      if (neededPassword)
        (Icons.password_rounded, 'The password needed to open it'),
      (Icons.admin_panel_settings_rounded, 'Printing and copying restrictions'),
      (Icons.enhanced_encryption_rounded, 'The encryption itself'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('What the copy loses', style: context.texts.titleSmall),
        AppSpacing.vMd,
        for (final (IconData icon, String label) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: <Widget>[
                Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
                AppSpacing.hMd,
                Expanded(child: Text(label, style: context.texts.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}
