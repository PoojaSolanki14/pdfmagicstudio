import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../files/data/file_import_service.dart';
import '../../../files/providers/library_providers.dart';

/// Picks a file that is not a PDF, for the tools that consume one.
///
/// A separate path from `SourcePickerSheet`, which is right rather than
/// duplicative. That sheet's whole design is "your library first, the device
/// second", and it resolves everything it returns into a [SourceDocument] with a
/// page count. Neither applies here: the library holds PDFs, a `.docx` has no page
/// count this app can read, and offering a list of the user's PDFs to a tool that
/// wants a Word file would be actively confusing.
///
/// So this goes straight to the system picker, scoped to the extensions the tool
/// accepts, and hands back a plain [File].
mixin SourceFileToolState<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  File? _sourceFile;

  /// The chosen file, or null before one has been picked.
  File? get sourceFile => _sourceFile;

  bool get hasSourceFile => _sourceFile != null;

  /// Which extensions the picker should offer.
  PickerScope get pickerScope;

  /// Rejects a file the tool cannot use, returning the reason to show.
  ///
  /// The picker's own filter is a hint rather than a guarantee — on Android a
  /// user can pick "any file" through a file-manager provider that ignores the
  /// requested types — so the check happens here as well.
  String? rejectionReasonFor(File file);

  /// Called after the file changes, so a tool can reset derived state.
  void onSourceFileChanged(File? file);

  /// Opens the system picker and adopts what comes back.
  ///
  /// The file is *copied into app storage* by [FileImportService.materialise]
  /// before being used. On Android the picker hands back a cache entry the OS may
  /// evict at any moment, and on iOS a security-scoped path that stops resolving
  /// once the scope closes — either would rot underneath a conversion that takes
  /// a minute. It is not catalogued: this is an input, not a document the library
  /// should list.
  Future<void> chooseSourceFile() async {
    final FileImportService importer = ref.read(fileImportServiceProvider);

    final Result<List<File>> picked = await importer.pick(
      scope: pickerScope,
      allowMultiple: false,
    );

    if (!mounted) return;

    final Failure? failure = picked.failureOrNull;
    if (failure != null) {
      AppFeedback.failure(context, failure);
      return;
    }

    final List<File> files = picked.valueOrNull ?? const <File>[];
    if (files.isEmpty) return;

    final File file = files.first;
    final String? reason = rejectionReasonFor(file);
    if (reason != null) {
      AppFeedback.warning(context, reason);
      return;
    }

    setState(() => _sourceFile = file);
    onSourceFileChanged(file);
  }
}

/// The chosen non-PDF file, shown at the top of a tool's body.
///
/// Mirrors `ToolSourceHeader` so the two kinds of tool look the same, but shows
/// the file's type badge where that one shows a page count — for a Word document
/// the extension is the useful fact, and a page count is one the app cannot read.
class SourceFileHeader extends StatelessWidget {
  const SourceFileHeader({
    required this.file,
    super.key,
    this.onChange,
    this.subtitle,
  });

  final File file;
  final VoidCallback? onChange;

  /// Replaces the default `TXT · 12 KB` line.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final String extension = p
        .extension(file.path)
        .replaceFirst('.', '')
        .toUpperCase();
    final int size = file.existsSync() ? file.lengthSync() : 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: AppRadii.rXs,
              color: context.colors.primary.withValues(alpha: 0.10),
            ),
            child: Text(
              extension.isEmpty ? '?' : extension,
              style: context.texts.labelSmall?.copyWith(
                color: context.colors.primary,
              ),
            ),
          ),
          AppSpacing.hMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  p.basenameWithoutExtension(file.path),
                  style: context.texts.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.vXxs,
                Text(
                  subtitle ??
                      <String>[
                        if (extension.isNotEmpty) extension,
                        size.asFileSize,
                      ].join(' · '),
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (onChange != null)
            TextButton(onPressed: onChange, child: const Text('Change')),
        ],
      ),
    );
  }
}
