import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../files/domain/library_file.dart';
import '../../files/domain/library_repository.dart';
import '../../files/providers/library_providers.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';

/// Rebuilds a document that will not open.
///
/// This tool has a problem none of the others have: **its input is a file the
/// rest of the app cannot read**. Every other screen picks a document through
/// the shared source picker, which needs a page count and hands back nothing
/// when it cannot get one — and a damaged PDF is exactly the case where it
/// cannot. A repair tool that could only accept documents that already open
/// would be useless.
///
/// So this screen picks by path instead. It shows the library's PDFs with the
/// unreadable ones listed *first*, because those are the ones somebody came
/// here for, and it never asks the engine to inspect a file before handing it
/// over.
class RepairScreen extends ConsumerStatefulWidget {
  const RepairScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<RepairScreen> createState() => _RepairScreenState();
}

class _RepairScreenState extends ConsumerState<RepairScreen> {
  LibraryFile? _chosen;

  @override
  Widget build(BuildContext context) {
    final LibraryFile? file = _chosen;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Repair and save a copy',
      actionIcon: Icons.healing_rounded,
      onAction: file == null ? null : _repair,
      summary: file == null
          ? 'Choose the document that will not open'
          : 'A repaired copy is saved separately — the original is not touched',
      onResultDismissed: () => setState(() => _chosen = null),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _WhatRepairCanDo(),
          AppSpacing.vXl,
          if (file == null)
            _DamagedFilePicker(
              onChosen: (LibraryFile picked) =>
                  setState(() => _chosen = picked),
            )
          else
            _ChosenFile(
              file: file,
              onChange: () => setState(() => _chosen = null),
            ),
        ],
      ),
    );
  }

  Future<void> _repair() async {
    final LibraryFile file = _chosen!;

    // Built by hand rather than through `sourceFromLibraryFile`, which reads a
    // page count first and returns null when it cannot — which is every
    // document this tool exists for. The engine re-reads the count anyway, and
    // it is the one component in the app equipped to do so on a broken file.
    final SourceDocument source = SourceDocument(
      file: file.file,
      displayName: file.displayName,
      pageCount: file.pageCount ?? 0,
      libraryFileId: file.id,
      sizeBytes: file.sizeBytes,
    );

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .repair(source, onProgress: onProgress),
        );
  }
}

/// The honest scope of the tool, before it is pointed at anything.
class _WhatRepairCanDo extends StatelessWidget {
  const _WhatRepairCanDo();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.healing_rounded,
                size: 20,
                color: context.colors.onSurfaceVariant,
              ),
              AppSpacing.hMd,
              Text('What this can fix', style: context.texts.titleSmall),
            ],
          ),
          AppSpacing.vMd,
          const _Point(
            'A broken index over content that is still there — the most common '
            'reason a file "will not open".',
          ),
          const _Point(
            'Rubbish wrapped around the document: an error page saved instead '
            'of the file, or bytes left on the end by a bad download.',
          ),
          const _Point(
            'A few unreadable pages in an otherwise sound document. Those '
            'pages are left out, and the result says how many.',
          ),
          AppSpacing.vMd,
          Text(
            'It cannot rebuild content that is genuinely gone. If the bytes '
            'describing a page have been overwritten, no tool on any device '
            'can put them back — and one that claims to is guessing.',
            style: context.texts.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Icon(
              Icons.circle,
              size: 5,
              color: context.colors.onSurfaceVariant,
            ),
          ),
          AppSpacing.hMd,
          Expanded(child: Text(text, style: context.texts.bodySmall)),
        ],
      ),
    );
  }
}

/// Lists the library's PDFs, unreadable ones first.
class _DamagedFilePicker extends ConsumerWidget {
  const _DamagedFilePicker({required this.onChosen});

  final ValueChanged<LibraryFile> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<LibraryFile>> listing = ref.watch(
      libraryListingProvider(const LibraryQuery(sort: LibrarySort.recent)),
    );

    return listing.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object _, StackTrace _) => Text(
        'The library could not be read.',
        style: context.texts.bodyMedium,
      ),
      data: (List<LibraryFile> all) {
        final List<LibraryFile>
        pdfs = all.where((LibraryFile f) => f.isPdf && !f.isMissing).toList()
          // A document the library could not count the pages of is a document
          // that would not parse, which is precisely this tool's subject.
          ..sort((LibraryFile a, LibraryFile b) {
            final bool aSuspect = a.pageCount == null;
            final bool bSuspect = b.pageCount == null;
            if (aSuspect == bSuspect) return 0;
            return aSuspect ? -1 : 1;
          });

        if (pdfs.isEmpty) {
          return Text(
            'There are no documents in your library yet.',
            style: context.texts.bodyMedium,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Choose a document', style: context.texts.titleSmall),
            AppSpacing.vSm,
            for (final LibraryFile file in pdfs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  file.pageCount == null
                      ? Icons.error_outline_rounded
                      : Icons.picture_as_pdf_rounded,
                  color: file.pageCount == null
                      ? context.colors.error
                      : context.colors.primary,
                ),
                title: Text(
                  file.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  file.pageCount == null
                      ? 'Could not be read — likely damaged or locked'
                      : '${file.pageCount} pages',
                  style: context.texts.bodySmall,
                ),
                onTap: () => onChosen(file),
              ),
          ],
        );
      },
    );
  }
}

class _ChosenFile extends StatelessWidget {
  const _ChosenFile({required this.file, required this.onChange});

  final LibraryFile file;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(file.title, style: context.texts.titleSmall),
          AppSpacing.vXxs,
          Text(
            file.path,
            style: context.texts.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          AppSpacing.vMd,
          SecondaryButton(
            label: 'Choose a different document',
            icon: Icons.swap_horiz_rounded,
            onPressed: onChange,
          ),
        ],
      ),
    );
  }
}
