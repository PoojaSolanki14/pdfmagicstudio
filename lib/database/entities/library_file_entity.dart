import 'package:isar_community/isar.dart';

part 'library_file_entity.g.dart';

/// How a file entered the library.
enum FileOrigin { imported, scanned, generated, cloud }

/// PDF document properties, mirrored locally so the library can be searched and
/// sorted without re-parsing every file on every launch.
@embedded
class PdfMetadataEmbed {
  PdfMetadataEmbed({
    this.title,
    this.author,
    this.subject,
    this.keywords,
    this.producer,
    this.creator,
    this.createdAt,
    this.modifiedAt,
  });

  String? title;
  String? author;
  String? subject;
  String? keywords;
  String? producer;
  String? creator;
  DateTime? createdAt;
  DateTime? modifiedAt;
}

/// One document known to the app.
///
/// Recents and favourites are two views over this single collection rather than
/// two collections: a file is one thing, and duplicating it would mean keeping
/// a rename or a delete in sync across tables — the classic source of "I
/// removed it but it is still in my favourites" bugs.
@collection
class LibraryFileEntity {
  Id id = Isar.autoIncrement;

  /// Absolute path on disk. Unique — re-importing the same file updates the
  /// existing row instead of creating a duplicate.
  @Index(unique: true, replace: true)
  late String path;

  /// File name including extension, as shown to the user.
  @Index(type: IndexType.value, caseSensitive: false)
  late String fileName;

  /// Lower-case extension without the dot.
  late String extension;

  late int sizeBytes;

  /// Page count, or `null` until the file has been opened once.
  int? pageCount;

  /// Cheap content fingerprint from `FileSystemService.quickHash`. Keys the
  /// thumbnail cache and any remembered password.
  @Index(type: IndexType.hash)
  String? quickHash;

  /// Cached thumbnail path, regenerated when [quickHash] changes.
  String? thumbnailPath;

  @Index()
  late DateTime addedAt;

  @Index()
  late DateTime lastOpenedAt;

  DateTime? modifiedAt;

  @Index()
  bool isFavourite = false;

  /// True when the PDF itself is encrypted.
  bool isEncrypted = false;

  /// Number of times the user has opened it — feeds "most used".
  int openCount = 0;

  /// Last page the user was reading, so the viewer can restore position.
  int lastReadPage = 0;

  @enumerated
  FileOrigin origin = FileOrigin.imported;

  /// Id of the tool that produced this file, when [origin] is `generated`.
  String? producedByToolId;

  /// Free-form user tags, lower-cased on write.
  List<String> tags = <String>[];

  /// Extracted text, populated by OCR. Indexed so library search can match
  /// document contents and not just file names.
  @Index(type: IndexType.value, caseSensitive: false)
  List<String> contentKeywords = <String>[];

  PdfMetadataEmbed? metadata;

  /// True when the file is missing from disk — set lazily when a read fails, so
  /// the list can show it greyed out rather than silently dropping it.
  bool isMissing = false;

  /// Composite sort key used by "recently used": the later of open and add.
  @ignore
  DateTime get lastActivityAt =>
      lastOpenedAt.isAfter(addedAt) ? lastOpenedAt : addedAt;
}
