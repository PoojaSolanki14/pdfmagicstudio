import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../pdf_operations/domain/document_settings.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import 'widgets/password_field.dart';

/// Decides what a reader may do with a document.
///
/// The honest framing matters more here than anywhere else in the app.
/// Permission flags are a *request*: the PDF spec gives a reader no obligation
/// to obey them, and any tool that can open the document can lift them. They
/// stop a colleague printing a draft by accident; they do not stop anyone who
/// means it. The screen says so at the top rather than at the bottom, because a
/// user who believes otherwise will send something they should not have.
///
/// The owner password is what makes the flags stick to the extent they do —
/// without one, a reader is entitled to ignore them entirely — so it is
/// required rather than optional, and [DocumentProtection.validate] is what
/// enforces that.
class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with SingleSourceToolState<PermissionsScreen> {
  final TextEditingController _owner = TextEditingController();
  final TextEditingController _open = TextEditingController();

  Set<DocumentPermission> _allowed = DocumentPermission.readOnly;
  bool _alsoRequirePassword = false;

  @override
  void dispose() {
    _owner.dispose();
    _open.dispose();
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _owner.clear();
    _open.clear();
    _allowed = DocumentPermission.readOnly;
    _alsoRequirePassword = false;
  });

  DocumentProtection get _protection => DocumentProtection(
    openPassword: _alsoRequirePassword ? _open.text : '',
    ownerPassword: _owner.text,
    allowed: _allowed,
  );

  bool get _canApply => hasSource && _protection.validate() == null;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Apply and save',
      actionIcon: Icons.admin_panel_settings_rounded,
      onAction: _canApply ? _apply : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vXl,

                const _AdvisoryNotice(),
                AppSpacing.vXxl,

                Text('Allow readers to', style: context.texts.titleSmall),
                AppSpacing.vSm,
                for (final DocumentPermission permission
                    in DocumentPermission.values)
                  SwitchListTile(
                    value: _allowed.contains(permission),
                    contentPadding: EdgeInsets.zero,
                    title: Text(permission.label),
                    subtitle: Text(
                      permission.detail,
                      style: context.texts.bodySmall,
                    ),
                    onChanged: (_) => setState(
                      () => _allowed = _protection.toggling(permission).allowed,
                    ),
                  ),
                AppSpacing.vSm,
                _Presets(
                  onPick: (Set<DocumentPermission> preset) =>
                      setState(() => _allowed = preset),
                ),

                AppSpacing.vXxl,
                PasswordField(
                  controller: _owner,
                  label: 'Owner password',
                  helper:
                      'Needed to change these settings later. Not needed to '
                      'read the document.',
                  onChanged: (_) => setState(() {}),
                ),

                AppSpacing.vXl,
                SwitchListTile(
                  value: _alsoRequirePassword,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Also require a password to open'),
                  subtitle: Text(
                    'Turns this into real encryption as well as a set of '
                    'restrictions.',
                    style: context.texts.bodySmall,
                  ),
                  onChanged: (bool next) =>
                      setState(() => _alsoRequirePassword = next),
                ),
                if (_alsoRequirePassword) ...<Widget>[
                  AppSpacing.vMd,
                  PasswordField(
                    controller: _open,
                    label: 'Password to open',
                    showStrength: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ],
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to restrict';

    final String? invalid = _protection.validate();
    if (invalid != null) return invalid;

    final int blocked = DocumentPermission.all.length - _allowed.length;
    return blocked == 0
        ? 'Everything allowed — nothing will be restricted'
        : '$blocked of ${DocumentPermission.all.length} actions restricted';
  }

  Future<void> _apply() async {
    final SourceDocument doc = source!;
    final DocumentProtection protection = _protection;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .protect(
                doc,
                protection,
                outputName: '${doc.displayName} — restricted',
                toolId: widget.tool.id,
                onProgress: onProgress,
              ),
        );
  }
}

/// The three sets people actually want, one tap each.
class _Presets extends StatelessWidget {
  const _Presets({required this.onPick});

  final ValueChanged<Set<DocumentPermission>> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        ActionChip(
          label: const Text('Read only'),
          onPressed: () => onPick(DocumentPermission.readOnly),
        ),
        ActionChip(
          label: const Text('No printing or copying'),
          onPressed: () => onPick(const <DocumentPermission>{
            DocumentPermission.formFilling,
            DocumentPermission.accessibility,
          }),
        ),
        ActionChip(
          label: const Text('Allow everything'),
          onPressed: () => onPick(DocumentPermission.all),
        ),
      ],
    );
  }
}

/// Says what permission flags are, before the user sets any.
class _AdvisoryNotice extends StatelessWidget {
  const _AdvisoryNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.info_rounded,
            size: 20,
            color: context.colors.onSurfaceVariant,
          ),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              'These are requests, not locks. Well-behaved readers honour '
              'them; the PDF format cannot enforce them, and any tool that '
              'opens the document can remove them. To genuinely control who '
              'sees a document, give it a password to open.',
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
