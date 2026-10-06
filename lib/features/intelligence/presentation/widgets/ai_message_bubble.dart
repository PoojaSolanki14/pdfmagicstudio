import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../domain/ai_conversation.dart';

/// One turn in the thread.
///
/// The interesting part is the bottom of an assistant turn, which has four
/// mutually exclusive endings — still writing, cited, refused, failed — and each
/// one has to read differently. A refusal that looked like a failure would send
/// the user to retry it; a failure that looked like a finished answer would let
/// them act on half of one.
class AiMessageBubble extends StatelessWidget {
  const AiMessageBubble({
    required this.message,
    required this.onCitationTap,
    super.key,
  });

  final AiMessage message;

  /// Receives the page to open. Null where there is no document to open into.
  final void Function(AiCitation citation)? onCitationTap;

  @override
  Widget build(BuildContext context) {
    final bool isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: context.screenWidth * 0.86),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rLg,
            color: isUser
                ? context.colors.primary.withValues(alpha: 0.10)
                : context.colors.surfaceContainerLow,
            border: Border.all(
              color: message.hasFailed
                  ? context.colors.error.withValues(alpha: 0.4)
                  : context.colors.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (message.text.isNotEmpty)
                SelectableText(message.text, style: context.texts.bodyMedium),

              if (message.isStreaming && message.text.isEmpty)
                const _ThinkingIndicator(),

              if (message.citations.isNotEmpty) ...<Widget>[
                AppSpacing.vMd,
                _Citations(citations: message.citations, onTap: onCitationTap),
              ],

              if (message.wasRefused) ...<Widget>[
                AppSpacing.vMd,
                _Ending(
                  icon: Icons.block_rounded,
                  // Deliberately not the error colour. A refusal is a decision,
                  // not a malfunction, and painting it red would tell the user
                  // something broke.
                  colour: context.colors.onSurfaceVariant,
                  text: message.refusalReason!,
                ),
              ],

              if (message.hasFailed) ...<Widget>[
                AppSpacing.vMd,
                _Ending(
                  icon: Icons.error_outline_rounded,
                  colour: context.colors.error,
                  // The half-written answer above stays on screen. Someone who
                  // watched two paragraphs arrive should not be left with an
                  // empty bubble and a snackbar.
                  text: message.text.isEmpty
                      ? message.failure!.message
                      : '${message.failure!.message} What is above is as far as '
                            'it got.',
                ),
              ],

              if (!isUser && !message.isStreaming && message.text.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _copy(context),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: message.text));
    if (!context.mounted) return;
    AppFeedback.success(context, 'Answer copied');
  }
}

/// The row of page chips under a cited answer.
///
/// These are the reason this tool belongs in a PDF app rather than a chat app:
/// each one is a destination, and tapping it opens the reader at that page so
/// the user can check the answer instead of trusting it.
class _Citations extends StatelessWidget {
  const _Citations({required this.citations, required this.onTap});

  final List<AiCitation> citations;
  final void Function(AiCitation citation)? onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        for (final AiCitation citation in citations)
          ActionChip(
            avatar: const Icon(Icons.menu_book_rounded, size: 16),
            label: Text(citation.label),
            // The quoted passage on long-press, so a user can see what was
            // drawn on without leaving the thread.
            tooltip: citation.quotedText.isEmpty ? null : citation.quotedText,
            onPressed: onTap == null ? null : () => onTap!(citation),
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }
}

class _Ending extends StatelessWidget {
  const _Ending({required this.icon, required this.colour, required this.text});

  final IconData icon;
  final Color colour;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Icon(icon, size: 16, color: colour),
      AppSpacing.hSm,
      Expanded(
        child: Text(
          text,
          style: context.texts.bodySmall?.copyWith(color: colour),
        ),
      ),
    ],
  );
}

/// The gap between sending a question and the first token.
///
/// It can be several seconds on a long document — long enough that an empty
/// bubble reads as a hang.
class _ThinkingIndicator extends StatelessWidget {
  const _ThinkingIndicator();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: context.colors.onSurfaceVariant,
        ),
      ),
      AppSpacing.hMd,
      Text(
        'Reading the document',
        style: context.texts.bodySmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    ],
  );
}
