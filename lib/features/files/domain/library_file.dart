import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../database/entities/library_file_entity.dart';

/// Document properties read from the PDF itself.
@immutable
class PdfMetadata extends Equatable {
  const PdfMetadata({
    this.title,
    this.author,
    this.subject,
    this.keywords,
    this.producer,
    this.creator,
    this.createdAt,
    this.modifiedAt,
  });

  final String? title;
  final String? author;
  final String? subject;
  final String? keywords;
  final String? producer;
  final String? creator;
  final DateTime? createdAt;
  final DateTime? modifiedAt;

  bool get isEmpty =>
      (title ?? '').isEmpty &&
      (author ?? '').isEmpty &&
      (subject ?? '').isEmpty &&
      (keywords ?? '').isEmpty;

  @override
  List<Object?> get props => <Object?>[
    title,
    author,
    subject,
    keywords,
    producer,
    creator,
    createdAt,
    modifiedAt,
  ];
}

/// A document in the user's library.
///
/// The domain counterpart of [LibraryFileEntity]. Everything above the
/// repository layer works with this: it is immutable, comparable, and carries
/// no Isar types, so a list can be diffed and a widget can be `const`-compared
/// without dragging the database into the presentation layer.
@immutable
class LibraryFile extends Equatable {
  const LibraryFile({
    required this.id,
    required this.path,
    required this.fileName,
    required this.extension,
    required this.sizeBytes,
    required this.addedAt,
    required this.lastOpenedAt,
    this.pageCount,
    this.quickHash,
    this.thumbnailPath,
    this.modifiedAt,
    this.isFavourite = false,
    this.isEncrypted = false,
    this.openCount = 0,
    this.lastReadPage = 0,
    this.origin = FileOrigin.imported,
    this.producedByToolId,
    this.tags = const <String>[],
    this.metadata,
    this.isMissing = false,
  });

  /// Builds the domain model from a stored row.
  factory LibraryFile.fromEntity(LibraryFileEntity entity) => LibraryFile(
    id: entity.id,
    path: entity.path,
    fileName: entity.fileName,
    extension: entity.extension,
    sizeBytes: entity.sizeBytes,
    pageCount: entity.pageCount,
    quickHash: entity.quickHash,
    thumbnailPath: entity.thumbnailPath,
    addedAt: entity.addedAt,
    lastOpenedAt: entity.lastOpenedAt,
    modifiedAt: entity.modifiedAt,
    isFavourite: entity.isFavourite,
    isEncrypted: entity.isEncrypted,
    openCount: entity.openCount,
    lastReadPage: entity.lastReadPage,
    origin: entity.origin,
    producedByToolId: entity.producedByToolId,
    tags: List<String>.unmodifiable(entity.tags),
    metadata: entity.metadata == null
        ? null
        : PdfMetadata(
            title: entity.metadata!.title,
            author: entity.metadata!.author,
            subject: entity.metadata!.subject,
            keywords: entity.metadata!.keywords,
            producer: entity.metadata!.producer,
            creator: entity.metadata!.creator,
            createdAt: entity.metadata!.createdAt,
            modifiedAt: entity.metadata!.modifiedAt,
          ),
    isMissing: entity.isMissing,
  );

  /// Isar's auto-increment id. Zero means "not yet persisted".
  final int id;

  final String path;
  final String fileName;
  final String extension;
  final int sizeBytes;
  final int? pageCount;
  final String? quickHash;
  final String? thumbnailPath;
  final DateTime addedAt;
  final DateTime lastOpenedAt;
  final DateTime? modifiedAt;
  final bool isFavourite;
  final bool isEncrypted;
  final int openCount;
  final int lastReadPage;
  final FileOrigin origin;
  final String? producedByToolId;
  final List<String> tags;
  final PdfMetadata? metadata;

  /// True when the row survives but the file behind it does not — a document
  /// deleted from outside the app, or on external storage that was unmounted.
  final bool isMissing;

  File get file => File(path);

  /// Name without the extension, for display and for pre-filling a rename.
  String get displayName => p.basenameWithoutExtension(fileName);

  bool get isPdf => extension == 'pdf';

  /// The title the user should see: the PDF's own title when it has a
  /// meaningful one, otherwise the file name. Many generators write a path or
  /// "untitled" into the title field, so those are rejected.
  String get title {
    final String? embedded = metadata?.title?.trim();
    if (embedded == null || embedded.isEmpty) return displayName;
    if (embedded.toLowerCase() == 'untitled') return displayName;
    if (embedded.contains(RegExp(r'[/\\]'))) return displayName;
    return embedded;
  }

  /// Later of opened and added, which is what "recent" should sort on.
  DateTime get lastActivityAt =>
      lastOpenedAt.isAfter(addedAt) ? lastOpenedAt : addedAt;

  bool get hasThumbnail => thumbnailPath != null;

  LibraryFile copyWith({
    String? path,
    String? fileName,
    int? sizeBytes,
    int? pageCount,
    String? quickHash,
    String? thumbnailPath,
    bool clearThumbnail = false,
    DateTime? lastOpenedAt,
    DateTime? modifiedAt,
    bool? isFavourite,
    bool? isEncrypted,
    int? openCount,
    int? lastReadPage,
    List<String>? tags,
    PdfMetadata? metadata,
    bool? isMissing,
  }) => LibraryFile(
    id: id,
    path: path ?? this.path,
    fileName: fileName ?? this.fileName,
    extension: extension,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    pageCount: pageCount ?? this.pageCount,
    quickHash: quickHash ?? this.quickHash,
    thumbnailPath: clearThumbnail
        ? null
        : (thumbnailPath ?? this.thumbnailPath),
    addedAt: addedAt,
    lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    modifiedAt: modifiedAt ?? this.modifiedAt,
    isFavourite: isFavourite ?? this.isFavourite,
    isEncrypted: isEncrypted ?? this.isEncrypted,
    openCount: openCount ?? this.openCount,
    lastReadPage: lastReadPage ?? this.lastReadPage,
    origin: origin,
    producedByToolId: producedByToolId,
    tags: tags ?? this.tags,
    metadata: metadata ?? this.metadata,
    isMissing: isMissing ?? this.isMissing,
  );

  @override
  List<Object?> get props => <Object?>[
    id,
    path,
    fileName,
    sizeBytes,
    pageCount,
    thumbnailPath,
    lastOpenedAt,
    isFavourite,
    isEncrypted,
    openCount,
    lastReadPage,
    tags,
    metadata,
    isMissing,
  ];
}

/// How the library list is ordered.
enum LibrarySort {
  recent('Recently used'),
  nameAscending('Name A–Z'),
  nameDescending('Name Z–A'),
  newestFirst('Date added'),
  largestFirst('Size'),
  mostUsed('Most opened');

  const LibrarySort(this.label);

  final String label;
}

/// Which slice of the library a list is showing.
enum LibraryFilter { all, recent, favourites, scanned, created }

/// How the list renders.
enum LibraryViewMode { list, grid }
