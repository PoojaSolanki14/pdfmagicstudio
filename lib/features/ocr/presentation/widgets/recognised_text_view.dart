import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/ocr_result.dart';

/// The recognised text, grouped by the page it came from.
///
/// Grouped rather than run together because a user checking OCR output is
/// almost always checking it against a particular page. A single scrolling
/// blob makes that comparison impossible past about page three.
class RecognisedTextView extends StatelessWidget {
  const RecognisedTextView({
    required this.result,
    required this.onCopyBlock,
    super.key,
  });

  final OcrResult result;

  /// Copies one page's text. The whole document is copied from the app bar.
  final ValueChanged<String> onCopyBlock;

  @override
  Widget build(BuildContext context) {
    final List<int> pages =
        result.blocks.map((OcrBlock b) => b.pageIndex).toSet().toList()..sort();

    if (pages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            'No text was recognised in this document.',
            textAlign: TextAlign.center,
            style: context.texts.bodyMedium,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      // One extra leading item for the confidence warning, when there is one.
      itemCount: pages.length + (result.isLowConfidence ? 1 : 0),
      itemBuilder: (BuildContext context, int index) {
        if (result.isLowConfidence && index == 0) {
          return const _ConfidenceWarning();
        }

        final int pageIndex = pages[result.isLowConfidence ? index - 1 : index];
        final String text = result
            .blocksOnPage(pageIndex)
            .map((OcrBlock b) => b.text)
            .join('\n');

        return _PageSection(
          pageNumber: pageIndex + 1,
          text: text,
          onCopy: () => onCopyBlock(text),
        );
      },
    );
  }
}

class _PageSection extends StatelessWidget {
  const _PageSection({
    required this.pageNumber,
    required this.text,
    required this.onCopy,
  });

  final int pageNumber;
  final String text;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Page $pageNumber',
                style: context.texts.labelLarge?.copyWith(
                  color: context.colors.primary,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Copy this page',
                icon: const Icon(Icons.copy_rounded, size: 18),
                visualDensity: VisualDensity.compact,
                onPressed: onCopy,
              ),
            ],
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadii.rMd,
              color: context.colors.surfaceContainerLow,
            ),
            // Selectable so a user can lift one line out without copying the
            // whole page — the most common thing anyone does with OCR output.
            child: SelectableText(
              text.isEmpty ? 'No text on this page.' : text,
              style: context.texts.bodyMedium?.copyWith(
                height: 1.5,
                color: text.isEmpty
                    ? context.colors.onSurfaceVariant
                    : context.colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfidenceWarning extends StatelessWidget {
  const _ConfidenceWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.errorContainer.withValues(alpha: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: context.colors.error,
          ),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              'Recognition was uncertain about much of this document. Check '
              'the text before relying on it — a sharper scan or better '
              'lighting usually helps more than running it again.',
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
