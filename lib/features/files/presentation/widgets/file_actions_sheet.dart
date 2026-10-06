import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../domain/library_file.dart';
import '../../providers/library_providers.dart';
import 'file_thumbnail.dart';

/// Per-document action sheet: favourite, rename, tag, share, delete.
class FileActionsSheet extends ConsumerWidget {
  const FileActionsSheet({required this.file, super.key});

  final LibraryFile file;

  static Future<void> show(BuildContext context, LibraryFile file) =>
      AppFeedback.sheet<void>(context, child: FileActionsSheet(file: file));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LibraryActions actions = ref.read(libraryActionsProvider.notifier);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Header(file: file),
          const Divider(height: 1),
          AppSpacing.vSm,

          ListTile(
            leading: Icon(
              file.isFavourite
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
            ),
            title: Text(
              file.isFavourite ? 'Remove from favourites' : 'Add to favourites',
            ),
            onTap: () async {
              Navigator.of(context).pop();
              await actions.toggleFavourite(file);
            },
          ),

          ListTile(
            leading: const Icon(Icons.drive_file_rename_outline_rounded),
            title: const Text('Rename'),
            onTap: () async {
              Navigator.of(context).pop();
              await _rename(context, ref);
            },
          ),

          ListTile(
            leading: const Icon(Icons.sell_outlined),
            title: const Text('Tags'),
            subtitle: file.tags.isEmpty ? null : Text(file.tags.join(', ')),
            onTap: () async {
              Navigator.of(context).pop();
              await _editTags(context, ref);
            },
          ),

          ListTile(
            leading: const Icon(Icons.share_rounded),
            title: const Text('Share'),
            enabled: !file.isMissing,
            onTap: () async {
              Navigator.of(context).pop();
              await _share(context, ref);
            },
          ),

          ListTile(
            leading: const Icon(Icons.open_in_new_rounded),
            title: const Text('Open in another app'),
            enabled: !file.isMissing,
            onTap: () async {
              Navigator.of(context).pop();
              final Result<void> result = await ref
                  .read(shareServiceProvider)
                  .openExternally(file.file);
              if (context.mounted) _reportIfFailed(context, result);
            },
          ),

          const Divider(),

          ListTile(
            leading: Icon(
              Icons.delete_outline_rounded,
              color: context.colors.error,
            ),
            title: Text(
              'Remove',
              style: TextStyle(color: context.colors.error),
            ),
            onTap: () async {
              Navigator.of(context).pop();
              await _delete(context, ref);
            },
          ),

          AppSpacing.vLg,
        ],
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final String? newName = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) =>
          _RenameDialog(initialName: file.displayName),
    );
    if (newName == null || !context.mounted) return;

    final Result<LibraryFile> result = await ref
        .read(libraryActionsProvider.notifier)
        .rename(file, newName);
    if (context.mounted) _reportIfFailed(context, result, success: 'Renamed');
  }

  Future<void> _editTags(BuildContext context, WidgetRef ref) async {
    final List<String>? tags = await showDialog<List<String>>(
      context: context,
      builder: (BuildContext dialogContext) =>
          _TagsDialog(initialTags: file.tags),
    );
    if (tags == null || !context.mounted) {
      return;
    }

    final Result<LibraryFile> result = await ref
        .read(libraryActionsProvider.notifier)
        .setTags(file, tags);
    if (context.mounted) {
      _reportIfFailed(context, result, success: 'Tags saved');
    }
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    final Result<void> result = await ref
        .read(shareServiceProvider)
        .shareFiles(
          <File>[file.file],
          subject: file.title,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        );
    if (context.mounted) _reportIfFailed(context, result);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Remove "${file.title}"?',
      message:
          'This removes it from your library. The file itself stays where it '
          'is on your device.',
      confirmLabel: 'Remove',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !context.mounted) return;

    final Result<void> result = await ref
        .read(libraryActionsProvider.notifier)
        .delete(file);
    if (context.mounted) {
      _reportIfFailed(context, result, success: 'Removed from library');
    }
  }

  /// Reports the failure branch of any [Result].
  ///
  /// Generic rather than `Object`, so the actions returning `Result<void>` and
  /// those returning `Result<LibraryFile>` share one call site without any
  /// dynamic dispatch. The success message is optional because most of these
  /// actions are already visible in the list the moment they land.
  void _reportIfFailed<T>(
    BuildContext context,
    Result<T> result, {
    String? success,
  }) {
    final Failure? failure = result.failureOrNull;
    if (failure != null) {
      AppFeedback.failure(context, failure);
      return;
    }
    if (success != null) AppFeedback.success(context, success);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.file});

  final LibraryFile file;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        0,
        AppSpacing.xxl,
        AppSpacing.lg,
      ),
      child: Row(
        children: <Widget>[
          FileThumbnail(file: file, width: 40, height: 52),
          AppSpacing.hLg,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  file.title,
                  style: context.texts.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.vXxs,
                Text(
                  <String>[
                    file.sizeBytes.asFileSize,
                    if (file.pageCount != null) '${file.pageCount} pages',
                    file.lastActivityAt.asRelativeLabel,
                  ].join(' · '),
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

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename document'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          validator: Validators.fileName,
          onFieldSubmitted: (_) => _submit(),
          decoration: const InputDecoration(labelText: 'Name'),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          child: const Text('Rename'),
        ),
      ],
    );
  }
}

class _TagsDialog extends StatefulWidget {
  const _TagsDialog({required this.initialTags});

  final List<String> initialTags;

  @override
  State<_TagsDialog> createState() => _TagsDialogState();
}

class _TagsDialogState extends State<_TagsDialog> {
  late final TextEditingController _controller = TextEditingController();
  late final List<String> _tags = List<String>.of(widget.initialTags);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    final String tag = _controller.text.trim().toLowerCase();
    if (tag.isEmpty || _tags.contains(tag)) {
      _controller.clear();
      return;
    }
    setState(() {
      _tags.add(tag);
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tags'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _add(),
            decoration: InputDecoration(
              labelText: 'Add a tag',
              suffixIcon: IconButton(
                onPressed: _add,
                icon: const Icon(Icons.add_rounded),
                tooltip: 'Add',
              ),
            ),
          ),
          AppSpacing.vLg,
          if (_tags.isEmpty)
            Text(
              'No tags yet.',
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: _tags
                  .map(
                    (String tag) => InputChip(
                      label: Text(tag),
                      onDeleted: () => setState(() => _tags.remove(tag)),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_tags),
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
