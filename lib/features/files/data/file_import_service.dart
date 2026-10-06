import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../../../core/constants/app_constants.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';

/// What kind of files a picker invocation should accept.
enum PickerScope { pdf, images, documents, any }

/// Opens the system file picker and prepares what it returns.
///
/// The subtlety this class exists to handle: on Android the picker returns a
/// URI that is copied into the app's cache, and on iOS it returns a
/// security-scoped path. Neither is a stable location — the cache entry can be
/// evicted by the OS at any time, and the iOS path stops resolving once the
/// scope is released. A library record pointing at either would silently rot.
///
/// So every picked file is copied into the app's own documents directory before
/// a record is created. That costs a copy, but it is the difference between a
/// library that still works next week and one full of dead entries.
class FileImportService {
  FileImportService(this._fileSystem);

  final FileSystemService _fileSystem;

  /// Picks one or more files and copies them into app storage.
  ///
  /// Returns an empty list when the user dismisses the picker — cancellation is
  /// a normal outcome, not an error, so it does not produce a [Failure].
  Future<Result<List<File>>> pick({
    PickerScope scope = PickerScope.pdf,
    bool allowMultiple = true,
  }) => guardAsync<List<File>>(() async {
    // file_picker 12 made these static and split single-file selection into
    // `pickFile`. Bytes are deliberately not requested: every picked file is
    // copied by path below, so pulling a 200 MB document through the platform
    // channel first would only waste memory.
    final List<PlatformFile> picked;
    if (allowMultiple) {
      final FilePickerResult? result = await FilePicker.pickFiles(
        type: _pickerType(scope),
        allowedExtensions: _extensionsFor(scope),
      );
      picked = result?.files ?? const <PlatformFile>[];
    } else {
      final PlatformFile? single = await FilePicker.pickFile(
        type: _pickerType(scope),
        allowedExtensions: _extensionsFor(scope),
      );
      picked = single == null ? const <PlatformFile>[] : <PlatformFile>[single];
    }

    if (picked.isEmpty) return const <File>[];

    final List<File> imported = <File>[];
    for (final PlatformFile candidate in picked) {
      final String? sourcePath = candidate.path;
      if (sourcePath == null) {
        AppLogger.warn(
          'Picker returned "${candidate.name}" with no usable path',
        );
        continue;
      }

      final File source = File(sourcePath);
      if (!source.existsSync()) continue;

      imported.add(await materialise(source, preferredName: candidate.name));
    }

    return imported;
  });

  /// Copies [source] into the app's documents directory if it is not already
  /// there, returning the file the library should record.
  ///
  /// Idempotent for files already inside app storage, so re-importing a
  /// document the app produced does not duplicate it on disk.
  Future<File> materialise(File source, {String? preferredName}) async {
    if (p.isWithin(_fileSystem.rootDir.path, source.path)) return source;

    final String name = preferredName ?? p.basename(source.path);
    final File target = _fileSystem.outputFile(
      p.basenameWithoutExtension(name),
      extension: p.extension(name),
    );

    await source.copy(target.path);
    return target;
  }

  /// Validates a file before it reaches the library.
  ///
  /// Returns null when acceptable, or the reason it was rejected.
  Future<Failure?> validate(
    File file, {
    PickerScope scope = PickerScope.pdf,
  }) async {
    if (!file.existsSync()) {
      return const StorageFailure(message: 'That file no longer exists.');
    }

    final int size = await file.length();
    if (size == 0) {
      return const ValidationFailure(message: 'That file is empty.');
    }

    final String extension = p
        .extension(file.path)
        .replaceFirst('.', '')
        .toLowerCase();

    final Set<String> allowed = switch (scope) {
      PickerScope.pdf => AppConstants.pdfExtensions,
      PickerScope.images => AppConstants.imageExtensions,
      PickerScope.documents => <String>{
        ...AppConstants.officeExtensions,
        ...AppConstants.textExtensions,
      },
      PickerScope.any => AppConstants.allSupportedExtensions,
    };

    if (!allowed.contains(extension)) {
      return ValidationFailure(
        message: extension.isEmpty
            ? 'That file has no extension, so its type cannot be determined.'
            : '.$extension files are not supported here.',
      );
    }

    return null;
  }

  FileType _pickerType(PickerScope scope) => switch (scope) {
    PickerScope.images => FileType.image,
    PickerScope.pdf ||
    PickerScope.documents ||
    PickerScope.any => FileType.custom,
  };

  /// `FileType.image` supplies its own filter, and passing extensions alongside
  /// it is an error in the plugin — hence the null.
  List<String>? _extensionsFor(PickerScope scope) => switch (scope) {
    PickerScope.images => null,
    PickerScope.pdf => AppConstants.pdfExtensions.toList(),
    PickerScope.documents => <String>[
      ...AppConstants.officeExtensions,
      ...AppConstants.textExtensions,
    ],
    PickerScope.any => AppConstants.allSupportedExtensions.toList(),
  };
}
