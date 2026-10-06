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

/// Encrypts a document behind a password.
///
/// One field does the work — the password a reader will be asked for — and the
/// cipher is a disclosure rather than a decision: AES-256 is right for almost
/// everyone, and the alternatives exist for the person whose reader predates
/// them. Making that a prominent choice would ask the user a question they
/// cannot answer.
///
/// The screen states the two things people get wrong about PDF passwords: the
/// app cannot recover a forgotten one, and the encryption is real (unlike the
/// permission flags the sibling tool sets, which are honoured by convention).
class ProtectScreen extends ConsumerStatefulWidget {
  const ProtectScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<ProtectScreen> createState() => _ProtectScreenState();
}

class _ProtectScreenState extends ConsumerState<ProtectScreen>
    with SingleSourceToolState<ProtectScreen> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  EncryptionStrength _strength = EncryptionStrength.aes256;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _password.clear();
    _confirm.clear();
  });

  DocumentProtection get _protection =>
      DocumentProtection(openPassword: _password.text, strength: _strength);

  /// A mismatched confirmation is the one error worth showing on the field
  /// rather than in the summary: it is about *this* box, and the user is
  /// looking at it.
  String? get _confirmError =>
      _confirm.text.isEmpty || _confirm.text == _password.text
      ? null
      : 'The two passwords do not match';

  bool get _canProtect =>
      hasSource &&
      _protection.validate() == null &&
      _confirm.text == _password.text;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Encrypt and save',
      actionIcon: Icons.lock_rounded,
      onAction: _canProtect ? _protect : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vXxl,

                PasswordField(
                  controller: _password,
                  label: 'Password to open',
                  helper:
                      'Anyone opening this document will be asked for it, in '
                      'any reader.',
                  showStrength: true,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                ),
                AppSpacing.vXl,
                PasswordField(
                  controller: _confirm,
                  label: 'Confirm password',
                  errorText: _confirmError,
                  onChanged: (_) => setState(() {}),
                ),

                AppSpacing.vXxl,
                _StrengthPicker(
                  strength: _strength,
                  onChanged: (EncryptionStrength next) =>
                      setState(() => _strength = next),
                ),

                AppSpacing.vXxl,
                const _ForgottenPasswordNotice(),
              ],
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to protect';
    if (_password.text.isEmpty) return 'Choose a password to lock it with';
    if (_confirmError != null) return 'The two passwords do not match';
    if (_confirm.text.isEmpty) return 'Confirm the password to continue';
    return _protection.validate() ?? 'Encrypted with ${_strength.label}';
  }

  Future<void> _protect() async {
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
                toolId: widget.tool.id,
                onProgress: onProgress,
              ),
        );
  }
}

/// The cipher, presented as three named trade-offs rather than as jargon.
class _StrengthPicker extends StatelessWidget {
  const _StrengthPicker({required this.strength, required this.onChanged});

  final EncryptionStrength strength;
  final ValueChanged<EncryptionStrength> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Encryption', style: context.texts.titleSmall),
        AppSpacing.vSm,
        // RadioGroup owns the selection for its subtree; the per-tile
        // `groupValue`/`onChanged` pair was deprecated after Flutter 3.32.
        RadioGroup<EncryptionStrength>(
          groupValue: strength,
          onChanged: (EncryptionStrength? next) {
            if (next != null) onChanged(next);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final EncryptionStrength option in EncryptionStrength.values)
                RadioListTile<EncryptionStrength>(
                  value: option,
                  contentPadding: EdgeInsets.zero,
                  title: Text(option.label),
                  subtitle: Text(option.detail, style: context.texts.bodySmall),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Says the thing every support request about this feature is about.
class _ForgottenPasswordNotice extends StatelessWidget {
  const _ForgottenPasswordNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.errorContainer.withValues(alpha: 0.35),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: context.colors.onErrorContainer,
          ),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              'This password cannot be recovered — not by this app and not by '
              'anyone else. Write it down somewhere before you save. Your '
              'original document is left untouched.',
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
