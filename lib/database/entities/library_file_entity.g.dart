// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_file_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetLibraryFileEntityCollection on Isar {
  IsarCollection<LibraryFileEntity> get libraryFileEntitys => this.collection();
}

const LibraryFileEntitySchema = CollectionSchema(
  name: r'LibraryFileEntity',
  id: -2387179977131421218,
  properties: {
    r'addedAt': PropertySchema(
      id: 0,
      name: r'addedAt',
      type: IsarType.dateTime,
    ),
    r'contentKeywords': PropertySchema(
      id: 1,
      name: r'contentKeywords',
      type: IsarType.stringList,
    ),
    r'extension': PropertySchema(
      id: 2,
      name: r'extension',
      type: IsarType.string,
    ),
    r'fileName': PropertySchema(
      id: 3,
      name: r'fileName',
      type: IsarType.string,
    ),
    r'isEncrypted': PropertySchema(
      id: 4,
      name: r'isEncrypted',
      type: IsarType.bool,
    ),
    r'isFavourite': PropertySchema(
      id: 5,
      name: r'isFavourite',
      type: IsarType.bool,
    ),
    r'isMissing': PropertySchema(
      id: 6,
      name: r'isMissing',
      type: IsarType.bool,
    ),
    r'lastOpenedAt': PropertySchema(
      id: 7,
      name: r'lastOpenedAt',
      type: IsarType.dateTime,
    ),
    r'lastReadPage': PropertySchema(
      id: 8,
      name: r'lastReadPage',
      type: IsarType.long,
    ),
    r'metadata': PropertySchema(
      id: 9,
      name: r'metadata',
      type: IsarType.object,

      target: r'PdfMetadataEmbed',
    ),
    r'modifiedAt': PropertySchema(
      id: 10,
      name: r'modifiedAt',
      type: IsarType.dateTime,
    ),
    r'openCount': PropertySchema(
      id: 11,
      name: r'openCount',
      type: IsarType.long,
    ),
    r'origin': PropertySchema(
      id: 12,
      name: r'origin',
      type: IsarType.byte,
      enumMap: _LibraryFileEntityoriginEnumValueMap,
    ),
    r'pageCount': PropertySchema(
      id: 13,
      name: r'pageCount',
      type: IsarType.long,
    ),
    r'path': PropertySchema(id: 14, name: r'path', type: IsarType.string),
    r'producedByToolId': PropertySchema(
      id: 15,
      name: r'producedByToolId',
      type: IsarType.string,
    ),
    r'quickHash': PropertySchema(
      id: 16,
      name: r'quickHash',
      type: IsarType.string,
    ),
    r'sizeBytes': PropertySchema(
      id: 17,
      name: r'sizeBytes',
      type: IsarType.long,
    ),
    r'tags': PropertySchema(id: 18, name: r'tags', type: IsarType.stringList),
    r'thumbnailPath': PropertySchema(
      id: 19,
      name: r'thumbnailPath',
      type: IsarType.string,
    ),
  },

  estimateSize: _libraryFileEntityEstimateSize,
  serialize: _libraryFileEntitySerialize,
  deserialize: _libraryFileEntityDeserialize,
  deserializeProp: _libraryFileEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'path': IndexSchema(
      id: 8756705481922369689,
      name: r'path',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'path',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'fileName': IndexSchema(
      id: -6213672517780651480,
      name: r'fileName',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'fileName',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'quickHash': IndexSchema(
      id: 1272681883571589475,
      name: r'quickHash',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'quickHash',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'addedAt': IndexSchema(
      id: -8595779697745674092,
      name: r'addedAt',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'addedAt',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'lastOpenedAt': IndexSchema(
      id: -3498580983902171062,
      name: r'lastOpenedAt',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'lastOpenedAt',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'isFavourite': IndexSchema(
      id: -3295437635301440716,
      name: r'isFavourite',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'isFavourite',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'contentKeywords': IndexSchema(
      id: -1886432101832849572,
      name: r'contentKeywords',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'contentKeywords',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {r'PdfMetadataEmbed': PdfMetadataEmbedSchema},

  getId: _libraryFileEntityGetId,
  getLinks: _libraryFileEntityGetLinks,
  attach: _libraryFileEntityAttach,
  version: '3.3.2',
);

int _libraryFileEntityEstimateSize(
  LibraryFileEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.contentKeywords.length * 3;
  {
    for (var i = 0; i < object.contentKeywords.length; i++) {
      final value = object.contentKeywords[i];
      bytesCount += value.length * 3;
    }
  }
  bytesCount += 3 + object.extension.length * 3;
  bytesCount += 3 + object.fileName.length * 3;
  {
    final value = object.metadata;
    if (value != null) {
      bytesCount +=
          3 +
          PdfMetadataEmbedSchema.estimateSize(
            value,
            allOffsets[PdfMetadataEmbed]!,
            allOffsets,
          );
    }
  }
  bytesCount += 3 + object.path.length * 3;
  {
    final value = object.producedByToolId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.quickHash;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.tags.length * 3;
  {
    for (var i = 0; i < object.tags.length; i++) {
      final value = object.tags[i];
      bytesCount += value.length * 3;
    }
  }
  {
    final value = object.thumbnailPath;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _libraryFileEntitySerialize(
  LibraryFileEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.addedAt);
  writer.writeStringList(offsets[1], object.contentKeywords);
  writer.writeString(offsets[2], object.extension);
  writer.writeString(offsets[3], object.fileName);
  writer.writeBool(offsets[4], object.isEncrypted);
  writer.writeBool(offsets[5], object.isFavourite);
  writer.writeBool(offsets[6], object.isMissing);
  writer.writeDateTime(offsets[7], object.lastOpenedAt);
  writer.writeLong(offsets[8], object.lastReadPage);
  writer.writeObject<PdfMetadataEmbed>(
    offsets[9],
    allOffsets,
    PdfMetadataEmbedSchema.serialize,
    object.metadata,
  );
  writer.writeDateTime(offsets[10], object.modifiedAt);
  writer.writeLong(offsets[11], object.openCount);
  writer.writeByte(offsets[12], object.origin.index);
  writer.writeLong(offsets[13], object.pageCount);
  writer.writeString(offsets[14], object.path);
  writer.writeString(offsets[15], object.producedByToolId);
  writer.writeString(offsets[16], object.quickHash);
  writer.writeLong(offsets[17], object.sizeBytes);
  writer.writeStringList(offsets[18], object.tags);
  writer.writeString(offsets[19], object.thumbnailPath);
}

LibraryFileEntity _libraryFileEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = LibraryFileEntity();
  object.addedAt = reader.readDateTime(offsets[0]);
  object.contentKeywords = reader.readStringList(offsets[1]) ?? [];
  object.extension = reader.readString(offsets[2]);
  object.fileName = reader.readString(offsets[3]);
  object.id = id;
  object.isEncrypted = reader.readBool(offsets[4]);
  object.isFavourite = reader.readBool(offsets[5]);
  object.isMissing = reader.readBool(offsets[6]);
  object.lastOpenedAt = reader.readDateTime(offsets[7]);
  object.lastReadPage = reader.readLong(offsets[8]);
  object.metadata = reader.readObjectOrNull<PdfMetadataEmbed>(
    offsets[9],
    PdfMetadataEmbedSchema.deserialize,
    allOffsets,
  );
  object.modifiedAt = reader.readDateTimeOrNull(offsets[10]);
  object.openCount = reader.readLong(offsets[11]);
  object.origin =
      _LibraryFileEntityoriginValueEnumMap[reader.readByteOrNull(
        offsets[12],
      )] ??
      FileOrigin.imported;
  object.pageCount = reader.readLongOrNull(offsets[13]);
  object.path = reader.readString(offsets[14]);
  object.producedByToolId = reader.readStringOrNull(offsets[15]);
  object.quickHash = reader.readStringOrNull(offsets[16]);
  object.sizeBytes = reader.readLong(offsets[17]);
  object.tags = reader.readStringList(offsets[18]) ?? [];
  object.thumbnailPath = reader.readStringOrNull(offsets[19]);
  return object;
}

P _libraryFileEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDateTime(offset)) as P;
    case 1:
      return (reader.readStringList(offset) ?? []) as P;
    case 2:
      return (reader.readString(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    case 4:
      return (reader.readBool(offset)) as P;
    case 5:
      return (reader.readBool(offset)) as P;
    case 6:
      return (reader.readBool(offset)) as P;
    case 7:
      return (reader.readDateTime(offset)) as P;
    case 8:
      return (reader.readLong(offset)) as P;
    case 9:
      return (reader.readObjectOrNull<PdfMetadataEmbed>(
            offset,
            PdfMetadataEmbedSchema.deserialize,
            allOffsets,
          ))
          as P;
    case 10:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 11:
      return (reader.readLong(offset)) as P;
    case 12:
      return (_LibraryFileEntityoriginValueEnumMap[reader.readByteOrNull(
                offset,
              )] ??
              FileOrigin.imported)
          as P;
    case 13:
      return (reader.readLongOrNull(offset)) as P;
    case 14:
      return (reader.readString(offset)) as P;
    case 15:
      return (reader.readStringOrNull(offset)) as P;
    case 16:
      return (reader.readStringOrNull(offset)) as P;
    case 17:
      return (reader.readLong(offset)) as P;
    case 18:
      return (reader.readStringList(offset) ?? []) as P;
    case 19:
      return (reader.readStringOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _LibraryFileEntityoriginEnumValueMap = {
  'imported': 0,
  'scanned': 1,
  'generated': 2,
  'cloud': 3,
};
const _LibraryFileEntityoriginValueEnumMap = {
  0: FileOrigin.imported,
  1: FileOrigin.scanned,
  2: FileOrigin.generated,
  3: FileOrigin.cloud,
};

Id _libraryFileEntityGetId(LibraryFileEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _libraryFileEntityGetLinks(
  LibraryFileEntity object,
) {
  return [];
}

void _libraryFileEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  LibraryFileEntity object,
) {
  object.id = id;
}

extension LibraryFileEntityByIndex on IsarCollection<LibraryFileEntity> {
  Future<LibraryFileEntity?> getByPath(String path) {
    return getByIndex(r'path', [path]);
  }

  LibraryFileEntity? getByPathSync(String path) {
    return getByIndexSync(r'path', [path]);
  }

  Future<bool> deleteByPath(String path) {
    return deleteByIndex(r'path', [path]);
  }

  bool deleteByPathSync(String path) {
    return deleteByIndexSync(r'path', [path]);
  }

  Future<List<LibraryFileEntity?>> getAllByPath(List<String> pathValues) {
    final values = pathValues.map((e) => [e]).toList();
    return getAllByIndex(r'path', values);
  }

  List<LibraryFileEntity?> getAllByPathSync(List<String> pathValues) {
    final values = pathValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'path', values);
  }

  Future<int> deleteAllByPath(List<String> pathValues) {
    final values = pathValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'path', values);
  }

  int deleteAllByPathSync(List<String> pathValues) {
    final values = pathValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'path', values);
  }

  Future<Id> putByPath(LibraryFileEntity object) {
    return putByIndex(r'path', object);
  }

  Id putByPathSync(LibraryFileEntity object, {bool saveLinks = true}) {
    return putByIndexSync(r'path', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByPath(List<LibraryFileEntity> objects) {
    return putAllByIndex(r'path', objects);
  }

  List<Id> putAllByPathSync(
    List<LibraryFileEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'path', objects, saveLinks: saveLinks);
  }
}

extension LibraryFileEntityQueryWhereSort
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QWhere> {
  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhere>
  anyFileName() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'fileName'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhere> anyAddedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'addedAt'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhere>
  anyLastOpenedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'lastOpenedAt'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhere>
  anyIsFavourite() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'isFavourite'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhere>
  anyContentKeywordsElement() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'contentKeywords'),
      );
    });
  }
}

extension LibraryFileEntityQueryWhere
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QWhereClause> {
  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.between(
          lower: lowerId,
          includeLower: includeLower,
          upper: upperId,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  pathEqualTo(String path) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'path', value: [path]),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  pathNotEqualTo(String path) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'path',
                lower: [],
                upper: [path],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'path',
                lower: [path],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'path',
                lower: [path],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'path',
                lower: [],
                upper: [path],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  fileNameEqualTo(String fileName) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'fileName', value: [fileName]),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  fileNameNotEqualTo(String fileName) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'fileName',
                lower: [],
                upper: [fileName],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'fileName',
                lower: [fileName],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'fileName',
                lower: [fileName],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'fileName',
                lower: [],
                upper: [fileName],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  fileNameGreaterThan(String fileName, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'fileName',
          lower: [fileName],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  fileNameLessThan(String fileName, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'fileName',
          lower: [],
          upper: [fileName],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  fileNameBetween(
    String lowerFileName,
    String upperFileName, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'fileName',
          lower: [lowerFileName],
          includeLower: includeLower,
          upper: [upperFileName],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  fileNameStartsWith(String FileNamePrefix) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'fileName',
          lower: [FileNamePrefix],
          upper: ['$FileNamePrefix\u{FFFFF}'],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  fileNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'fileName', value: ['']),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  fileNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.lessThan(indexName: r'fileName', upper: ['']),
            )
            .addWhereClause(
              IndexWhereClause.greaterThan(indexName: r'fileName', lower: ['']),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.greaterThan(indexName: r'fileName', lower: ['']),
            )
            .addWhereClause(
              IndexWhereClause.lessThan(indexName: r'fileName', upper: ['']),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  quickHashIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'quickHash', value: [null]),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  quickHashIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'quickHash',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  quickHashEqualTo(String? quickHash) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'quickHash', value: [quickHash]),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  quickHashNotEqualTo(String? quickHash) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'quickHash',
                lower: [],
                upper: [quickHash],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'quickHash',
                lower: [quickHash],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'quickHash',
                lower: [quickHash],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'quickHash',
                lower: [],
                upper: [quickHash],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  addedAtEqualTo(DateTime addedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'addedAt', value: [addedAt]),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  addedAtNotEqualTo(DateTime addedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'addedAt',
                lower: [],
                upper: [addedAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'addedAt',
                lower: [addedAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'addedAt',
                lower: [addedAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'addedAt',
                lower: [],
                upper: [addedAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  addedAtGreaterThan(DateTime addedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'addedAt',
          lower: [addedAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  addedAtLessThan(DateTime addedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'addedAt',
          lower: [],
          upper: [addedAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  addedAtBetween(
    DateTime lowerAddedAt,
    DateTime upperAddedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'addedAt',
          lower: [lowerAddedAt],
          includeLower: includeLower,
          upper: [upperAddedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  lastOpenedAtEqualTo(DateTime lastOpenedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'lastOpenedAt',
          value: [lastOpenedAt],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  lastOpenedAtNotEqualTo(DateTime lastOpenedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'lastOpenedAt',
                lower: [],
                upper: [lastOpenedAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'lastOpenedAt',
                lower: [lastOpenedAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'lastOpenedAt',
                lower: [lastOpenedAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'lastOpenedAt',
                lower: [],
                upper: [lastOpenedAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  lastOpenedAtGreaterThan(DateTime lastOpenedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'lastOpenedAt',
          lower: [lastOpenedAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  lastOpenedAtLessThan(DateTime lastOpenedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'lastOpenedAt',
          lower: [],
          upper: [lastOpenedAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  lastOpenedAtBetween(
    DateTime lowerLastOpenedAt,
    DateTime upperLastOpenedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'lastOpenedAt',
          lower: [lowerLastOpenedAt],
          includeLower: includeLower,
          upper: [upperLastOpenedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  isFavouriteEqualTo(bool isFavourite) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'isFavourite',
          value: [isFavourite],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  isFavouriteNotEqualTo(bool isFavourite) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'isFavourite',
                lower: [],
                upper: [isFavourite],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'isFavourite',
                lower: [isFavourite],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'isFavourite',
                lower: [isFavourite],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'isFavourite',
                lower: [],
                upper: [isFavourite],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  contentKeywordsElementEqualTo(String contentKeywordsElement) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'contentKeywords',
          value: [contentKeywordsElement],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  contentKeywordsElementNotEqualTo(String contentKeywordsElement) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'contentKeywords',
                lower: [],
                upper: [contentKeywordsElement],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'contentKeywords',
                lower: [contentKeywordsElement],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'contentKeywords',
                lower: [contentKeywordsElement],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'contentKeywords',
                lower: [],
                upper: [contentKeywordsElement],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  contentKeywordsElementGreaterThan(
    String contentKeywordsElement, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'contentKeywords',
          lower: [contentKeywordsElement],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  contentKeywordsElementLessThan(
    String contentKeywordsElement, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'contentKeywords',
          lower: [],
          upper: [contentKeywordsElement],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  contentKeywordsElementBetween(
    String lowerContentKeywordsElement,
    String upperContentKeywordsElement, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'contentKeywords',
          lower: [lowerContentKeywordsElement],
          includeLower: includeLower,
          upper: [upperContentKeywordsElement],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  contentKeywordsElementStartsWith(String ContentKeywordsElementPrefix) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'contentKeywords',
          lower: [ContentKeywordsElementPrefix],
          upper: ['$ContentKeywordsElementPrefix\u{FFFFF}'],
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  contentKeywordsElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'contentKeywords', value: ['']),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterWhereClause>
  contentKeywordsElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.lessThan(
                indexName: r'contentKeywords',
                upper: [''],
              ),
            )
            .addWhereClause(
              IndexWhereClause.greaterThan(
                indexName: r'contentKeywords',
                lower: [''],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.greaterThan(
                indexName: r'contentKeywords',
                lower: [''],
              ),
            )
            .addWhereClause(
              IndexWhereClause.lessThan(
                indexName: r'contentKeywords',
                upper: [''],
              ),
            );
      }
    });
  }
}

extension LibraryFileEntityQueryFilter
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QFilterCondition> {
  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  addedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'addedAt', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  addedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'addedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  addedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'addedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  addedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'addedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'contentKeywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'contentKeywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'contentKeywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'contentKeywords',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'contentKeywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'contentKeywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'contentKeywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'contentKeywords',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'contentKeywords', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'contentKeywords', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'contentKeywords', length, true, length, true);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'contentKeywords', 0, true, 0, true);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'contentKeywords', 0, false, 999999, true);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'contentKeywords', 0, true, length, include);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'contentKeywords',
        length,
        include,
        999999,
        true,
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  contentKeywordsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'contentKeywords',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'extension',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'extension',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'extension',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'extension', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  extensionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'extension', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'fileName',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'fileName',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'fileName',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'fileName',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'fileName',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'fileName',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'fileName',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'fileName',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'fileName', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  fileNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'fileName', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  idGreaterThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  idLessThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'id',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  isEncryptedEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'isEncrypted', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  isFavouriteEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'isFavourite', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  isMissingEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'isMissing', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  lastOpenedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastOpenedAt', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  lastOpenedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastOpenedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  lastOpenedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastOpenedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  lastOpenedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastOpenedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  lastReadPageEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastReadPage', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  lastReadPageGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastReadPage',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  lastReadPageLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastReadPage',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  lastReadPageBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastReadPage',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  metadataIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'metadata'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  metadataIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'metadata'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  modifiedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'modifiedAt'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  modifiedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'modifiedAt'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  modifiedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'modifiedAt', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  modifiedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'modifiedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  modifiedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'modifiedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  modifiedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'modifiedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  openCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'openCount', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  openCountGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'openCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  openCountLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'openCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  openCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'openCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  originEqualTo(FileOrigin value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'origin', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  originGreaterThan(FileOrigin value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'origin',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  originLessThan(FileOrigin value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'origin',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  originBetween(
    FileOrigin lower,
    FileOrigin upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'origin',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pageCountIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'pageCount'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pageCountIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'pageCount'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pageCountEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'pageCount', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pageCountGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'pageCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pageCountLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'pageCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pageCountBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'pageCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'path',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'path',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'path',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'path',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'path',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'path',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'path',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'path',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'path', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  pathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'path', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'producedByToolId'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'producedByToolId'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'producedByToolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'producedByToolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'producedByToolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'producedByToolId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'producedByToolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'producedByToolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'producedByToolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'producedByToolId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'producedByToolId', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  producedByToolIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'producedByToolId', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'quickHash'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'quickHash'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'quickHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'quickHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'quickHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'quickHash',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'quickHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'quickHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'quickHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'quickHash',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'quickHash', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  quickHashIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'quickHash', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  sizeBytesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sizeBytes', value: value),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  sizeBytesGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'sizeBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  sizeBytesLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'sizeBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  sizeBytesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'sizeBytes',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'tags',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'tags',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'tags',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'tags',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'tags',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'tags',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'tags',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'tags',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'tags', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'tags', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'tags', length, true, length, true);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'tags', 0, true, 0, true);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'tags', 0, false, 999999, true);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'tags', 0, true, length, include);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'tags', length, include, 999999, true);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  tagsLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'tags',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'thumbnailPath'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'thumbnailPath'),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'thumbnailPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'thumbnailPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'thumbnailPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'thumbnailPath',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'thumbnailPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'thumbnailPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'thumbnailPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'thumbnailPath',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'thumbnailPath', value: ''),
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  thumbnailPathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'thumbnailPath', value: ''),
      );
    });
  }
}

extension LibraryFileEntityQueryObject
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QFilterCondition> {
  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterFilterCondition>
  metadata(FilterQuery<PdfMetadataEmbed> q) {
    return QueryBuilder.apply(this, (query) {
      return query.object(q, r'metadata');
    });
  }
}

extension LibraryFileEntityQueryLinks
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QFilterCondition> {}

extension LibraryFileEntityQuerySortBy
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QSortBy> {
  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByAddedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'addedAt', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByAddedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'addedAt', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByExtension() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByExtensionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByFileName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileName', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByFileNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileName', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByIsEncrypted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isEncrypted', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByIsEncryptedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isEncrypted', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByIsFavourite() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFavourite', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByIsFavouriteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFavourite', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByIsMissing() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isMissing', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByIsMissingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isMissing', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByLastOpenedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastOpenedAt', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByLastOpenedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastOpenedAt', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByLastReadPage() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastReadPage', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByLastReadPageDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastReadPage', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByModifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'modifiedAt', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByModifiedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'modifiedAt', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByOpenCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'openCount', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByOpenCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'openCount', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByOrigin() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'origin', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByOriginDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'origin', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByPageCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pageCount', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByPageCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pageCount', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'path', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'path', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByProducedByToolId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'producedByToolId', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByProducedByToolIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'producedByToolId', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByQuickHash() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quickHash', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByQuickHashDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quickHash', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortBySizeBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByThumbnailPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'thumbnailPath', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  sortByThumbnailPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'thumbnailPath', Sort.desc);
    });
  }
}

extension LibraryFileEntityQuerySortThenBy
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QSortThenBy> {
  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByAddedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'addedAt', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByAddedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'addedAt', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByExtension() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByExtensionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'extension', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByFileName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileName', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByFileNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileName', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByIsEncrypted() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isEncrypted', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByIsEncryptedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isEncrypted', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByIsFavourite() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFavourite', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByIsFavouriteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFavourite', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByIsMissing() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isMissing', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByIsMissingDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isMissing', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByLastOpenedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastOpenedAt', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByLastOpenedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastOpenedAt', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByLastReadPage() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastReadPage', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByLastReadPageDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastReadPage', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByModifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'modifiedAt', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByModifiedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'modifiedAt', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByOpenCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'openCount', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByOpenCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'openCount', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByOrigin() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'origin', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByOriginDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'origin', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByPageCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pageCount', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByPageCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pageCount', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'path', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'path', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByProducedByToolId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'producedByToolId', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByProducedByToolIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'producedByToolId', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByQuickHash() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quickHash', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByQuickHashDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'quickHash', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenBySizeBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.desc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByThumbnailPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'thumbnailPath', Sort.asc);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QAfterSortBy>
  thenByThumbnailPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'thumbnailPath', Sort.desc);
    });
  }
}

extension LibraryFileEntityQueryWhereDistinct
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct> {
  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByAddedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'addedAt');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByContentKeywords() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'contentKeywords');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByExtension({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'extension', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByFileName({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'fileName', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByIsEncrypted() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isEncrypted');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByIsFavourite() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isFavourite');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByIsMissing() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isMissing');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByLastOpenedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastOpenedAt');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByLastReadPage() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastReadPage');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByModifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'modifiedAt');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByOpenCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'openCount');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByOrigin() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'origin');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByPageCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'pageCount');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct> distinctByPath({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'path', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByProducedByToolId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'producedByToolId',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByQuickHash({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'quickHash', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sizeBytes');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByTags() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'tags');
    });
  }

  QueryBuilder<LibraryFileEntity, LibraryFileEntity, QDistinct>
  distinctByThumbnailPath({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'thumbnailPath',
        caseSensitive: caseSensitive,
      );
    });
  }
}

extension LibraryFileEntityQueryProperty
    on QueryBuilder<LibraryFileEntity, LibraryFileEntity, QQueryProperty> {
  QueryBuilder<LibraryFileEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<LibraryFileEntity, DateTime, QQueryOperations>
  addedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'addedAt');
    });
  }

  QueryBuilder<LibraryFileEntity, List<String>, QQueryOperations>
  contentKeywordsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'contentKeywords');
    });
  }

  QueryBuilder<LibraryFileEntity, String, QQueryOperations>
  extensionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'extension');
    });
  }

  QueryBuilder<LibraryFileEntity, String, QQueryOperations> fileNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'fileName');
    });
  }

  QueryBuilder<LibraryFileEntity, bool, QQueryOperations>
  isEncryptedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isEncrypted');
    });
  }

  QueryBuilder<LibraryFileEntity, bool, QQueryOperations>
  isFavouriteProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isFavourite');
    });
  }

  QueryBuilder<LibraryFileEntity, bool, QQueryOperations> isMissingProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isMissing');
    });
  }

  QueryBuilder<LibraryFileEntity, DateTime, QQueryOperations>
  lastOpenedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastOpenedAt');
    });
  }

  QueryBuilder<LibraryFileEntity, int, QQueryOperations>
  lastReadPageProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastReadPage');
    });
  }

  QueryBuilder<LibraryFileEntity, PdfMetadataEmbed?, QQueryOperations>
  metadataProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'metadata');
    });
  }

  QueryBuilder<LibraryFileEntity, DateTime?, QQueryOperations>
  modifiedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'modifiedAt');
    });
  }

  QueryBuilder<LibraryFileEntity, int, QQueryOperations> openCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'openCount');
    });
  }

  QueryBuilder<LibraryFileEntity, FileOrigin, QQueryOperations>
  originProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'origin');
    });
  }

  QueryBuilder<LibraryFileEntity, int?, QQueryOperations> pageCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'pageCount');
    });
  }

  QueryBuilder<LibraryFileEntity, String, QQueryOperations> pathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'path');
    });
  }

  QueryBuilder<LibraryFileEntity, String?, QQueryOperations>
  producedByToolIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'producedByToolId');
    });
  }

  QueryBuilder<LibraryFileEntity, String?, QQueryOperations>
  quickHashProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'quickHash');
    });
  }

  QueryBuilder<LibraryFileEntity, int, QQueryOperations> sizeBytesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sizeBytes');
    });
  }

  QueryBuilder<LibraryFileEntity, List<String>, QQueryOperations>
  tagsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'tags');
    });
  }

  QueryBuilder<LibraryFileEntity, String?, QQueryOperations>
  thumbnailPathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'thumbnailPath');
    });
  }
}

// **************************************************************************
// IsarEmbeddedGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

const PdfMetadataEmbedSchema = Schema(
  name: r'PdfMetadataEmbed',
  id: -799200955483813938,
  properties: {
    r'author': PropertySchema(id: 0, name: r'author', type: IsarType.string),
    r'createdAt': PropertySchema(
      id: 1,
      name: r'createdAt',
      type: IsarType.dateTime,
    ),
    r'creator': PropertySchema(id: 2, name: r'creator', type: IsarType.string),
    r'keywords': PropertySchema(
      id: 3,
      name: r'keywords',
      type: IsarType.string,
    ),
    r'modifiedAt': PropertySchema(
      id: 4,
      name: r'modifiedAt',
      type: IsarType.dateTime,
    ),
    r'producer': PropertySchema(
      id: 5,
      name: r'producer',
      type: IsarType.string,
    ),
    r'subject': PropertySchema(id: 6, name: r'subject', type: IsarType.string),
    r'title': PropertySchema(id: 7, name: r'title', type: IsarType.string),
  },

  estimateSize: _pdfMetadataEmbedEstimateSize,
  serialize: _pdfMetadataEmbedSerialize,
  deserialize: _pdfMetadataEmbedDeserialize,
  deserializeProp: _pdfMetadataEmbedDeserializeProp,
);

int _pdfMetadataEmbedEstimateSize(
  PdfMetadataEmbed object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.author;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.creator;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.keywords;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.producer;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.subject;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.title;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _pdfMetadataEmbedSerialize(
  PdfMetadataEmbed object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.author);
  writer.writeDateTime(offsets[1], object.createdAt);
  writer.writeString(offsets[2], object.creator);
  writer.writeString(offsets[3], object.keywords);
  writer.writeDateTime(offsets[4], object.modifiedAt);
  writer.writeString(offsets[5], object.producer);
  writer.writeString(offsets[6], object.subject);
  writer.writeString(offsets[7], object.title);
}

PdfMetadataEmbed _pdfMetadataEmbedDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = PdfMetadataEmbed(
    author: reader.readStringOrNull(offsets[0]),
    createdAt: reader.readDateTimeOrNull(offsets[1]),
    creator: reader.readStringOrNull(offsets[2]),
    keywords: reader.readStringOrNull(offsets[3]),
    modifiedAt: reader.readDateTimeOrNull(offsets[4]),
    producer: reader.readStringOrNull(offsets[5]),
    subject: reader.readStringOrNull(offsets[6]),
    title: reader.readStringOrNull(offsets[7]),
  );
  return object;
}

P _pdfMetadataEmbedDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readStringOrNull(offset)) as P;
    case 1:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readStringOrNull(offset)) as P;
    case 4:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 5:
      return (reader.readStringOrNull(offset)) as P;
    case 6:
      return (reader.readStringOrNull(offset)) as P;
    case 7:
      return (reader.readStringOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

extension PdfMetadataEmbedQueryFilter
    on QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QFilterCondition> {
  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'author'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'author'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'author',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'author',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'author',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'author',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'author',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'author',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'author',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'author',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'author', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  authorIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'author', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  createdAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'createdAt'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  createdAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'createdAt'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  createdAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'createdAt', value: value),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  createdAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'createdAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  createdAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'createdAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  createdAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'createdAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'creator'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'creator'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'creator',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'creator',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'creator',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'creator',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'creator',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'creator',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'creator',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'creator',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'creator', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  creatorIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'creator', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'keywords'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'keywords'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'keywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'keywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'keywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'keywords',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'keywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'keywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'keywords',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'keywords',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'keywords', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  keywordsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'keywords', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  modifiedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'modifiedAt'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  modifiedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'modifiedAt'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  modifiedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'modifiedAt', value: value),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  modifiedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'modifiedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  modifiedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'modifiedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  modifiedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'modifiedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'producer'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'producer'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'producer',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'producer',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'producer',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'producer',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'producer',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'producer',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'producer',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'producer',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'producer', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  producerIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'producer', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'subject'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'subject'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'subject',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'subject',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'subject',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'subject',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'subject',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'subject',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'subject',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'subject',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'subject', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  subjectIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'subject', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'title'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'title'),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'title',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'title',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'title',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'title', value: ''),
      );
    });
  }

  QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QAfterFilterCondition>
  titleIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'title', value: ''),
      );
    });
  }
}

extension PdfMetadataEmbedQueryObject
    on QueryBuilder<PdfMetadataEmbed, PdfMetadataEmbed, QFilterCondition> {}
