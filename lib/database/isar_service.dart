import 'dart:io';

import 'package:isar_community/isar.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/logging/app_logger.dart';
import 'entities/cloud_cache_entity.dart';
import 'entities/library_file_entity.dart';
import 'entities/ocr_result_entity.dart';
import 'entities/search_history_entity.dart';
import 'entities/tool_usage_entity.dart';

/// Opens and owns the single Isar instance.
///
/// Isar allows exactly one open instance per name per process. Everything goes
/// through this class so a hot restart, a test, or a second call from a
/// mis-scoped provider reuses the open handle instead of throwing.
///
/// The database lives in the *support* directory, not documents: it is app
/// state, not user content, so it should not appear in the user's file browser
/// and should not be included in a documents-only backup.
class IsarService {
  IsarService._(this.isar);

  final Isar isar;

  static const String _instanceName = 'pdf_magic_studio';
  static const int _maxSizeMiB = 512;

  static IsarService? _instance;

  static IsarService get instance {
    final IsarService? service = _instance;
    if (service == null) {
      throw StateError(
        'IsarService.open() must complete during bootstrap before the '
        'database is used.',
      );
    }
    return service;
  }

  static bool get isOpen => _instance != null;

  static const List<CollectionSchema<dynamic>> schemas =
      <CollectionSchema<dynamic>>[
        LibraryFileEntitySchema,
        SearchHistoryEntitySchema,
        OcrResultEntitySchema,
        CloudCacheEntitySchema,
        ToolUsageEntitySchema,
      ];

  static Future<IsarService> open() async {
    final IsarService? existing = _instance;
    if (existing != null) return existing;

    // A hot restart leaves the native instance open while Dart state resets.
    final Isar? alreadyOpen = Isar.getInstance(_instanceName);
    if (alreadyOpen != null) {
      return _instance = IsarService._(alreadyOpen);
    }

    final Directory directory = await getApplicationSupportDirectory();
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }

    final Isar isar = await Isar.open(
      schemas,
      name: _instanceName,
      directory: directory.path,
      maxSizeMiB: _maxSizeMiB,
      inspector: false,
    );

    AppLogger.info('Isar opened at ${p.join(directory.path, _instanceName)}');
    return _instance = IsarService._(isar);
  }

  /// Runs [body] inside a single write transaction.
  Future<T> write<T>(Future<T> Function(Isar isar) body) =>
      isar.writeTxn(() => body(isar));

  /// Total size of the database file on disk, for the storage screen.
  Future<int> sizeInBytes() => isar.getSize(includeIndexes: true);

  /// Reclaims space after large deletions. Cheap enough to run on the settings
  /// screen, too expensive to run on every launch.
  Future<void> compact() async {
    try {
      await isar.copyToFile(
        p.join((await getApplicationSupportDirectory()).path, 'compact.tmp'),
      );
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Isar compaction failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Wipes every collection. Used by "Reset app data" and by tests.
  Future<void> clear() => isar.writeTxn(isar.clear);

  Future<void> close() async {
    await isar.close();
    _instance = null;
  }

  /// Test seam: injects an in-memory or temp-directory instance.
  static void debugOverrideInstance(Isar isar) {
    _instance = IsarService._(isar);
  }
}
