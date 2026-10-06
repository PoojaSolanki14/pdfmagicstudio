import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../files/domain/library_file.dart';
import '../../providers/pdf_operations_providers.dart';

/// What the user sees when an operation finishes.
///
/// Deliberately a sheet rather than a snackbar. A finished document is not a
/// notification — it is the thing the user came for, and the next thing they
/// want is to open it, send it, or start again. A snackbar that vanishes after
/// four seconds makes them hunt through the Files tab for output they were
/// looking at a moment ago.
class OperationResultSheet extends ConsumerWidget {
  const OperationResultSheet({required this.result, super.key});

  final PdfJobSucceeded result;

  /// Presents the sheet. Returns once it is dismissed.
  static Future<void> show(BuildContext context, PdfJobSucceeded result) =>
      AppFeedback.sheet<void>(
        context,
        child: OperationResultSheet(result: result),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<File> files = result.files;
    final int outputBytes = result.output.outputBytes;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.primary.withValues(alpha: 0.12),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 32,
                color: context.colors.primary,
              ),
            ),
          ),
          AppSpacing.vXl,
          Text(
            _headline(files),
            style: context.texts.headlineSmall,
            textAlign: TextAlign.center,
          ),
          AppSpacing.vXs,
          Text(
            _subtitle(outputBytes),
            style: context.texts.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          if (_sizeChange != null) ...<Widget>[
            AppSpacing.vMd,
            _SizeChange(text: _sizeChange!),
          ],
          if (result.output.note != null) ...<Widget>[
            AppSpacing.vMd,
            _Note(text: result.output.note!),
          ],
          AppSpacing.vXl,

          Flexible(
            child: _OutputList(files: files, savedTo: result.savedTo),
          ),

          AppSpacing.vXl,
          PrimaryButton(
            label: files.length == 1 ? 'Open' : 'Open the first file',
            icon: Icons.open_in_new_rounded,
            onPressed: () => _open(context, ref, files.first),
          ),
          AppSpacing.vMd,
          SecondaryButton(
            label: files.length == 1 ? 'Share' : 'Share all',
            icon: Icons.ios_share_rounded,
            onPressed: () => _share(context, ref, files),
          ),
          AppSpacing.vSm,
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  /// What the user just got, named by what it actually is.
  ///
  /// Every tool through Phase 7 produced a PDF, so "Document ready" was always
  /// true. Phase 8 produces JPEGs, text files and Word documents, and calling a
  /// folder of forty page renders a "document" is both wrong and confusing — the
  /// user is about to go looking for one file.
  static String _headline(List<File> files) {
    if (files.length == 1) {
      return switch (_kindOf(files.first)) {
        _OutputKind.pdf => 'Document ready',
        _OutputKind.image => 'Image ready',
        _OutputKind.text => 'Text file ready',
        _OutputKind.office => 'File ready',
      };
    }

    // A mixed set — extract-images can produce JPEGs and PNGs together — is
    // described by the neutral word rather than by whichever happened to be
    // first.
    final Set<_OutputKind> kinds = files.map(_kindOf).toSet();
    if (kinds.length == 1 && kinds.first == _OutputKind.image) {
      return '${files.length} images ready';
    }
    if (kinds.length == 1 && kinds.first == _OutputKind.pdf) {
      return '${files.length} documents ready';
    }
    return '${files.length} files ready';
  }

  /// `4.2 MB → 1.1 MB (-74%)`, or null when there is nothing to say.
  ///
  /// Only shown when the size actually moved. Every tool rewrites the file, so
  /// a line reporting a two-percent drift after a rotation would be noise on
  /// six screens to be useful on one — and the one it is useful on, compress,
  /// is the one where the number is the whole result.
  String? get _sizeChange {
    final int before = result.output.sourceBytes;
    final int after = result.output.outputBytes;
    if (before <= 0 || after <= 0) return null;

    final double delta = (before - after).abs() / before;
    if (delta < 0.05) return null;

    return '${before.asFileSize} → ${after.asFileSize} '
        '(${PercentX.reduction(before, after)})';
  }

  String _subtitle(int outputBytes) {
    final String size = outputBytes.asFileSize;
    final int? pages = result.output.pageCount;
    final String saved = result.savedTo.isEmpty
        ? 'Saved to your device'
        : 'Saved to your library';
    if (pages == null) return '$saved · $size';
    return '$saved · $pages ${pages == 1 ? 'page' : 'pages'} · $size';
  }

  /// Opens in the in-app reader when the file is a PDF that made it into the
  /// library, and hands off to the OS otherwise.
  ///
  /// Two reasons a file goes to the OS: the library does not know about it, so
  /// there is no id for the viewer route to resolve; or it is not a PDF, and the
  /// viewer would open a JPEG to an error. The second check matters from Phase 8
  /// on — before it, every output was a PDF.
  Future<void> _open(BuildContext context, WidgetRef ref, File file) async {
    final LibraryFile? record = _kindOf(file) == _OutputKind.pdf
        ? result.savedTo
              .where((LibraryFile f) => f.path == file.path)
              .firstOrNull
        : null;

    final NavigatorState navigator = Navigator.of(context);
    final GoRouter router = GoRouter.of(context);

    if (record != null) {
      navigator.pop();
      unawaited(router.push<void>(AppRoutes.viewerPath(record.id)));
      return;
    }

    final Result<void> opened = await ref
        .read(shareServiceProvider)
        .openExternally(file);

    if (!context.mounted) return;
    final Failure? failure = opened.failureOrNull;
    if (failure != null) AppFeedback.failure(context, failure);
  }

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    List<File> files,
  ) async {
    // iPad presents the share sheet as a popover and needs an anchor rect.
    final RenderBox? box = context.findRenderObject() as RenderBox?;

    final Result<void> shared = await ref
        .read(shareServiceProvider)
        .shareFiles(
          files,
          subject: p.basename(files.first.path),
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        );

    if (!context.mounted) return;
    final Failure? failure = shared.failureOrNull;
    if (failure != null) AppFeedback.failure(context, failure);
  }
}

/// What kind of file an operation produced, for the wording and the icon.
///
/// Coarse on purpose. The sheet needs to tell a document from a picture from a
/// text file, and nothing finer — the OS owns opening these, so a precise MIME
/// type would buy nothing that this does not.
enum _OutputKind {
  pdf(Icons.picture_as_pdf_rounded),
  image(Icons.image_rounded),
  text(Icons.text_snippet_rounded),
  office(Icons.article_rounded);

  const _OutputKind(this.icon);

  final IconData icon;
}

_OutputKind _kindOf(File file) => switch (p
    .extension(file.path)
    .replaceFirst('.', '')
    .toLowerCase()) {
  'pdf' => _OutputKind.pdf,
  'jpg' || 'jpeg' || 'png' || 'webp' || 'bmp' || 'heic' => _OutputKind.image,
  'txt' || 'text' || 'csv' || 'md' => _OutputKind.text,
  _ => _OutputKind.office,
};

/// The before-and-after, given its own chip so it reads as the result rather
/// than as another line of small print.
class _SizeChange extends StatelessWidget {
  const _SizeChange({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          borderRadius: AppRadii.rPill,
          color: context.colors.primary.withValues(alpha: 0.10),
        ),
        child: Text(
          text,
          style: context.texts.labelLarge?.copyWith(
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }
}

/// Something the operation has to admit to — repair reporting pages it could
/// not recover. Never shown when there is nothing to admit.
class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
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
            size: 18,
            color: context.colors.onSurfaceVariant,
          ),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              text,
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

class _OutputList extends StatelessWidget {
  const _OutputList({required this.files, required this.savedTo});

  final List<File> files;
  final List<LibraryFile> savedTo;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        itemCount: files.length,
        separatorBuilder: (BuildContext _, int _) =>
            Divider(height: 1, color: context.colors.outlineVariant),
        itemBuilder: (BuildContext context, int index) {
          final File file = files[index];
          final int size = file.existsSync() ? file.lengthSync() : 0;
          return ListTile(
            dense: true,
            leading: Icon(_kindOf(file).icon, color: context.colors.primary),
            title: Text(
              p.basename(file.path),
              style: context.texts.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(size.asFileSize, style: context.texts.bodySmall),
          );
        },
      ),
    );
  }
}
