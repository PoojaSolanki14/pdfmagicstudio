import 'dart:io';
import 'dart:ui';

import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../error/error_mapper.dart';
import '../error/failure.dart';
import '../error/result.dart';
import '../logging/app_logger.dart';

/// Sharing and handing files off to other apps.
///
/// [sharePositionOrigin] is not optional on iPad: `UIActivityViewController` is
/// presented as a popover and iOS raises an exception without an anchor rect.
/// Callers pass the source widget's global rect.
class ShareService {
  Future<Result<void>> shareFiles(
    List<File> files, {
    String? subject,
    String? text,
    Rect? sharePositionOrigin,
  }) async {
    if (files.isEmpty) {
      return const Result<void>.failure(
        ValidationFailure(message: 'There is nothing to share.'),
      );
    }

    return guardAsync<void>(() async {
      final List<XFile> attachments = files
          .map((File f) => XFile(f.path))
          .toList(growable: false);

      final ShareResult result = await SharePlus.instance.share(
        ShareParams(
          files: attachments,
          subject: subject,
          text: text,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );

      AppLogger.debug('Share sheet closed with ${result.status}');
    });
  }

  Future<Result<void>> shareText(
    String text, {
    String? subject,
    Rect? sharePositionOrigin,
  }) => guardAsync<void>(
    () => SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: subject,
        sharePositionOrigin: sharePositionOrigin,
      ),
    ),
  );

  /// Opens [file] in whichever app the OS considers the handler.
  Future<Result<void>> openExternally(File file) async {
    if (!file.existsSync()) {
      return const Result<void>.failure(
        StorageFailure(message: 'That file no longer exists.'),
      );
    }

    return guardAsync<void>(() async {
      final OpenResult result = await OpenFilex.open(file.path);
      if (result.type == ResultType.done) return;

      throw switch (result.type) {
        ResultType.noAppToOpen => const StorageFailure(
          message: 'No app on this device can open that file type.',
          code: 'no_handler',
        ),
        ResultType.permissionDenied => const PermissionFailure(
          message: 'Permission is required to open that file.',
        ),
        ResultType.fileNotFound => const StorageFailure(
          message: 'That file no longer exists.',
        ),
        ResultType.error || ResultType.done => StorageFailure(
          message: result.message,
          code: 'open_failed',
        ),
      };
    });
  }
}
