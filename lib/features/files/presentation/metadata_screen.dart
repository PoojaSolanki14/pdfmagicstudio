import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../pdf_operations/domain/document_settings.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../data/pdf_inspector.dart';
import '../domain/library_file.dart';

/// Edits the properties a PDF carries about itself.
///
/// It lives in the files feature rather than with the security tools because
/// this is the same data the library already models, shows in a document's
/// details and searches against — [PdfMetadata] read from the file. Editing it
/// is the write half of something this feature already owns the read half of.
///
/// The fields are pre-filled from the document, which makes the tool as useful
/// for *removing* an author's name as for setting one: an empty field is
/// written as empty rather than skipped, and the output is a full rewrite so
/// the previous value is not left behind in an earlier revision of the file.
class MetadataScreen extends ConsumerStatefulWidget {
  const MetadataScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<MetadataScreen> createState() => _MetadataScreenState();
}

class _MetadataScreenState extends ConsumerState<MetadataScreen>
    with SingleSourceToolState<MetadataScreen> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _author = TextEditingController();
  final TextEditingController _subject = TextEditingController();
  final TextEditingController _keywords = TextEditingController();

  /// What the document said when it was opened, so the screen can tell an edit
  /// from a no-op and offer to put it back.
  DocumentProperties _original = DocumentProperties.empty;
  PdfMetadata? _readOnly;
  bool _isReading = false;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _subject.dispose();
    _keywords.dispose();
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) {
    setState(() {
      _original = DocumentProperties.empty;
      _readOnly = null;
      _isReading = source != null;
      for (final TextEditingController field in _fields) {
        field.clear();
      }
    });
    if (source != null) unawaited(_read(source));
  }

  List<TextEditingController> get _fields => <TextEditingController>[
    _title,
    _author,
    _subject,
    _keywords,
  ];

  Future<void> _read(SourceDocument source) async {
    final PdfInspection? inspection = await PdfInspector.tryInspect(
      source.file,
      password: source.password,
    );
    if (!mounted || this.source?.path != source.path) return;

    final PdfMetadata? metadata = inspection?.metadata;
    setState(() {
      _isReading = false;
      _readOnly = metadata;
      _original = DocumentProperties(
        title: metadata?.title ?? '',
        author: metadata?.author ?? '',
        subject: metadata?.subject ?? '',
        keywords: metadata?.keywords ?? '',
      );
      _title.text = _original.title;
      _author.text = _original.author;
      _subject.text = _original.subject;
      _keywords.text = _original.keywords;
    });
  }

  DocumentProperties get _edited => DocumentProperties(
    title: _title.text,
    author: _author.text,
    subject: _subject.text,
    keywords: _keywords.text,
  ).trimmed();

  bool get _hasChanges => _edited != _original.trimmed();

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Save a copy',
      actionIcon: Icons.save_rounded,
      onAction: hasSource && _hasChanges && !_isReading ? _apply : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      appBarActions: <Widget>[
        if (hasSource)
          IconButton(
            tooltip: 'Clear every field',
            icon: const Icon(Icons.clear_all_rounded),
            onPressed: () => setState(() {
              for (final TextEditingController field in _fields) {
                field.clear();
              }
            }),
          ),
      ],
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vXxl,

                if (_isReading)
                  const Center(child: CircularProgressIndicator())
                else ...<Widget>[
                  _Field(
                    controller: _title,
                    label: 'Title',
                    helper:
                        'Shown instead of the file name in most readers, and '
                        'in this app.',
                    icon: Icons.title_rounded,
                    onChanged: _onEdited,
                  ),
                  AppSpacing.vLg,
                  _Field(
                    controller: _author,
                    label: 'Author',
                    icon: Icons.person_rounded,
                    onChanged: _onEdited,
                  ),
                  AppSpacing.vLg,
                  _Field(
                    controller: _subject,
                    label: 'Subject',
                    icon: Icons.subject_rounded,
                    onChanged: _onEdited,
                  ),
                  AppSpacing.vLg,
                  _Field(
                    controller: _keywords,
                    label: 'Keywords',
                    helper: 'Separated by commas.',
                    icon: Icons.sell_rounded,
                    onChanged: _onEdited,
                  ),

                  AppSpacing.vXxl,
                  _ReadOnlyProperties(metadata: _readOnly),
                ],
              ],
            ),
    );
  }

  void _onEdited(String _) => setState(() {});

  String get _summary {
    if (!hasSource) return 'Choose a PDF';
    if (_isReading) return 'Reading the current properties…';
    if (!_hasChanges) return 'Nothing changed yet';

    final int filled = _edited.filledCount;
    final int cleared = _original.trimmed().filledCount - filled;
    return cleared > 0
        ? '$filled set · $cleared cleared'
        : '$filled of 4 properties set';
  }

  Future<void> _apply() async {
    final SourceDocument doc = source!;
    final DocumentProperties properties = _edited;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .updateProperties(doc, properties, onProgress: onProgress),
        );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    required this.onChanged,
    this.helper,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? helper;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      prefixIcon: Icon(icon),
      suffixIcon: controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Clear',
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                controller.clear();
                onChanged('');
              },
            ),
    ),
    onChanged: onChanged,
  );
}

/// What the document records that this tool deliberately does not touch.
///
/// Producer and creator say which software made the file and which made the
/// original. Overwriting them with this app's name would be a small lie in a
/// field people use to work out where a document came from, so they are shown
/// rather than offered.
class _ReadOnlyProperties extends StatelessWidget {
  const _ReadOnlyProperties({required this.metadata});

  final PdfMetadata? metadata;

  @override
  Widget build(BuildContext context) {
    final PdfMetadata? data = metadata;
    final List<(String, String)> rows = <(String, String)>[
      if ((data?.creator ?? '').isNotEmpty) ('Created with', data!.creator!),
      if ((data?.producer ?? '').isNotEmpty) ('Produced by', data!.producer!),
      if (data?.createdAt != null)
        ('Created', data!.createdAt!.asRelativeLabel),
      if (data?.modifiedAt != null)
        ('Modified', data!.modifiedAt!.asRelativeLabel),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Recorded by the document', style: context.texts.titleSmall),
        AppSpacing.vXs,
        Text(
          'Left as they are — these say what made the file.',
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        AppSpacing.vMd,
        for (final (String label, String value) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 116,
                  child: Text(
                    label,
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(child: Text(value, style: context.texts.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}
