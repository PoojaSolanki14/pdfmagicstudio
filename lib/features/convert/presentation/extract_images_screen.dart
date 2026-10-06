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
import '../providers/convert_providers.dart';
import 'widgets/choice_cards.dart';

/// Recovers the images embedded in a document.
///
/// There are no options, and that is the honest shape of this tool: it either
/// finds pictures inside the file or it does not, and there is no dial that
/// changes the answer. What the screen does instead is set expectations about
/// three things it will be judged on.
///
/// **It is not PDF to Image.** That one renders a picture *of* each page. This
/// pulls out the photograph that was placed on the page, at whatever resolution
/// the author embedded it. Confusing the two is the single most likely way for
/// someone to think this tool is broken.
///
/// **Some encodings cannot be read.** JPEG and deflate-stored images come out;
/// JPEG 2000, fax and JBIG2 do not, because reading them needs decoders the app
/// does not carry. Those are counted and reported rather than quietly missing.
///
/// **Encrypted documents cannot be read at all.** The image streams are encrypted
/// with the file, so this needs the password removed first — not supplied.
class ExtractImagesScreen extends ConsumerStatefulWidget {
  const ExtractImagesScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<ExtractImagesScreen> createState() =>
      _ExtractImagesScreenState();
}

class _ExtractImagesScreenState extends ConsumerState<ExtractImagesScreen>
    with SingleSourceToolState<ExtractImagesScreen> {
  @override
  void onSourceChanged(SourceDocument? source) => setState(() {});

  bool get _isEncrypted => (source?.password ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Extract images',
      actionIcon: Icons.collections_rounded,
      onAction: hasSource && !_isEncrypted ? _extract : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),

                if (_isEncrypted) ...<Widget>[
                  AppSpacing.vXl,
                  const ToolNotice(
                    icon: Icons.lock_rounded,
                    isWarning: true,
                    message:
                        'The images inside an encrypted document are encrypted '
                        'with it, so they cannot be read out even with the '
                        'password. Remove it with Unlock first, then come back.',
                  ),
                ],

                AppSpacing.vXl,
                Text('What this does', style: context.texts.titleSmall),
                AppSpacing.vSm,
                const ToolNotice(
                  icon: Icons.image_search_rounded,
                  message:
                      'Finds the pictures placed inside the document and saves '
                      'each one as its own file, at the resolution it was '
                      'embedded at. Photographs come out as JPEGs exactly as '
                      'the author saved them — nothing is re-compressed.',
                ),

                AppSpacing.vMd,
                const ToolNotice(
                  icon: Icons.compare_arrows_rounded,
                  message:
                      'If what you actually want is a picture of each page — '
                      'the whole page, text and all — that is PDF to Image, '
                      'not this.',
                ),

                AppSpacing.vMd,
                const ToolNotice(
                  icon: Icons.rule_rounded,
                  message:
                      'A few older encodings (JPEG 2000, fax, JBIG2) need '
                      'decoders this app does not carry. Images stored that way '
                      'are counted and named in the result rather than left out '
                      'silently. Rules and spacers a few pixels across are '
                      'skipped — they are not pictures.',
                ),
              ],
            ),
    );
  }

  String get _summary {
    final SourceDocument? doc = source;
    if (doc == null) return 'Choose a PDF to look inside';
    if (_isEncrypted) return 'Unlock this document first';
    return 'Searching ${doc.pageCount} '
        '${doc.pageCount == 1 ? 'page' : 'pages'} for embedded images';
  }

  Future<void> _extract() async {
    final SourceDocument doc = source!;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          saveToLibrary: false,
          operation: (JobProgressCallback onProgress) => ref
              .read(conversionRepositoryProvider)
              .extractEmbeddedImages(doc, onProgress: onProgress),
        );
  }
}
