// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ocr_result_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetOcrResultEntityCollection on Isar {
  IsarCollection<OcrResultEntity> get ocrResultEntitys => this.collection();
}

const OcrResultEntitySchema = CollectionSchema(
  name: r'OcrResultEntity',
  id: -1391525508511125781,
  properties: {
    r'averageConfidence': PropertySchema(
      id: 0,
      name: r'averageConfidence',
      type: IsarType.double,
    ),
    r'blocks': PropertySchema(
      id: 1,
      name: r'blocks',
      type: IsarType.objectList,

      target: r'OcrBlockEmbed',
    ),
    r'fileId': PropertySchema(id: 2, name: r'fileId', type: IsarType.long),
    r'fullText': PropertySchema(
      id: 3,
      name: r'fullText',
      type: IsarType.string,
    ),
    r'isEmbeddedInPdf': PropertySchema(
      id: 4,
      name: r'isEmbeddedInPdf',
      type: IsarType.bool,
    ),
    r'languages': PropertySchema(
      id: 5,
      name: r'languages',
      type: IsarType.stringList,
    ),
    r'pageCount': PropertySchema(
      id: 6,
      name: r'pageCount',
      type: IsarType.long,
    ),
    r'recognisedAt': PropertySchema(
      id: 7,
      name: r'recognisedAt',
      type: IsarType.dateTime,
    ),
    r'sourceHash': PropertySchema(
      id: 8,
      name: r'sourceHash',
      type: IsarType.string,
    ),
  },

  estimateSize: _ocrResultEntityEstimateSize,
  serialize: _ocrResultEntitySerialize,
  deserialize: _ocrResultEntityDeserialize,
  deserializeProp: _ocrResultEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'fileId': IndexSchema(
      id: -2092632783237962250,
      name: r'fileId',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'fileId',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
    r'sourceHash': IndexSchema(
      id: 4372355061955905982,
      name: r'sourceHash',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'sourceHash',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'recognisedAt': IndexSchema(
      id: 7541641839615733949,
      name: r'recognisedAt',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'recognisedAt',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {r'OcrBlockEmbed': OcrBlockEmbedSchema},

  getId: _ocrResultEntityGetId,
  getLinks: _ocrResultEntityGetLinks,
  attach: _ocrResultEntityAttach,
  version: '3.3.2',
);

int _ocrResultEntityEstimateSize(
  OcrResultEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.blocks.length * 3;
  {
    final offsets = allOffsets[OcrBlockEmbed]!;
    for (var i = 0; i < object.blocks.length; i++) {
      final value = object.blocks[i];
      bytesCount += OcrBlockEmbedSchema.estimateSize(
        value,
        offsets,
        allOffsets,
      );
    }
  }
  bytesCount += 3 + object.fullText.length * 3;
  bytesCount += 3 + object.languages.length * 3;
  {
    for (var i = 0; i < object.languages.length; i++) {
      final value = object.languages[i];
      bytesCount += value.length * 3;
    }
  }
  bytesCount += 3 + object.sourceHash.length * 3;
  return bytesCount;
}

void _ocrResultEntitySerialize(
  OcrResultEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDouble(offsets[0], object.averageConfidence);
  writer.writeObjectList<OcrBlockEmbed>(
    offsets[1],
    allOffsets,
    OcrBlockEmbedSchema.serialize,
    object.blocks,
  );
  writer.writeLong(offsets[2], object.fileId);
  writer.writeString(offsets[3], object.fullText);
  writer.writeBool(offsets[4], object.isEmbeddedInPdf);
  writer.writeStringList(offsets[5], object.languages);
  writer.writeLong(offsets[6], object.pageCount);
  writer.writeDateTime(offsets[7], object.recognisedAt);
  writer.writeString(offsets[8], object.sourceHash);
}

OcrResultEntity _ocrResultEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = OcrResultEntity();
  object.averageConfidence = reader.readDouble(offsets[0]);
  object.blocks =
      reader.readObjectList<OcrBlockEmbed>(
        offsets[1],
        OcrBlockEmbedSchema.deserialize,
        allOffsets,
        OcrBlockEmbed(),
      ) ??
      [];
  object.fileId = reader.readLong(offsets[2]);
  object.fullText = reader.readString(offsets[3]);
  object.id = id;
  object.isEmbeddedInPdf = reader.readBool(offsets[4]);
  object.languages = reader.readStringList(offsets[5]) ?? [];
  object.pageCount = reader.readLong(offsets[6]);
  object.recognisedAt = reader.readDateTime(offsets[7]);
  object.sourceHash = reader.readString(offsets[8]);
  return object;
}

P _ocrResultEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDouble(offset)) as P;
    case 1:
      return (reader.readObjectList<OcrBlockEmbed>(
                offset,
                OcrBlockEmbedSchema.deserialize,
                allOffsets,
                OcrBlockEmbed(),
              ) ??
              [])
          as P;
    case 2:
      return (reader.readLong(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    case 4:
      return (reader.readBool(offset)) as P;
    case 5:
      return (reader.readStringList(offset) ?? []) as P;
    case 6:
      return (reader.readLong(offset)) as P;
    case 7:
      return (reader.readDateTime(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _ocrResultEntityGetId(OcrResultEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _ocrResultEntityGetLinks(OcrResultEntity object) {
  return [];
}

void _ocrResultEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  OcrResultEntity object,
) {
  object.id = id;
}

extension OcrResultEntityQueryWhereSort
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QWhere> {
  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhere> anyFileId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'fileId'),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhere>
  anyRecognisedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'recognisedAt'),
      );
    });
  }
}

extension OcrResultEntityQueryWhere
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QWhereClause> {
  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause> idEqualTo(
    Id id,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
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

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause> idLessThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause> idBetween(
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

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  fileIdEqualTo(int fileId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'fileId', value: [fileId]),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  fileIdNotEqualTo(int fileId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'fileId',
                lower: [],
                upper: [fileId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'fileId',
                lower: [fileId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'fileId',
                lower: [fileId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'fileId',
                lower: [],
                upper: [fileId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  fileIdGreaterThan(int fileId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'fileId',
          lower: [fileId],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  fileIdLessThan(int fileId, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'fileId',
          lower: [],
          upper: [fileId],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  fileIdBetween(
    int lowerFileId,
    int upperFileId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'fileId',
          lower: [lowerFileId],
          includeLower: includeLower,
          upper: [upperFileId],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  sourceHashEqualTo(String sourceHash) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'sourceHash', value: [sourceHash]),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  sourceHashNotEqualTo(String sourceHash) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'sourceHash',
                lower: [],
                upper: [sourceHash],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'sourceHash',
                lower: [sourceHash],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'sourceHash',
                lower: [sourceHash],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'sourceHash',
                lower: [],
                upper: [sourceHash],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  recognisedAtEqualTo(DateTime recognisedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'recognisedAt',
          value: [recognisedAt],
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  recognisedAtNotEqualTo(DateTime recognisedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'recognisedAt',
                lower: [],
                upper: [recognisedAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'recognisedAt',
                lower: [recognisedAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'recognisedAt',
                lower: [recognisedAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'recognisedAt',
                lower: [],
                upper: [recognisedAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  recognisedAtGreaterThan(DateTime recognisedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'recognisedAt',
          lower: [recognisedAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  recognisedAtLessThan(DateTime recognisedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'recognisedAt',
          lower: [],
          upper: [recognisedAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterWhereClause>
  recognisedAtBetween(
    DateTime lowerRecognisedAt,
    DateTime upperRecognisedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'recognisedAt',
          lower: [lowerRecognisedAt],
          includeLower: includeLower,
          upper: [upperRecognisedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension OcrResultEntityQueryFilter
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QFilterCondition> {
  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  averageConfidenceEqualTo(double value, {double epsilon = Query.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'averageConfidence',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  averageConfidenceGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'averageConfidence',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  averageConfidenceLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'averageConfidence',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  averageConfidenceBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'averageConfidence',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  blocksLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'blocks', length, true, length, true);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  blocksIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'blocks', 0, true, 0, true);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  blocksIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'blocks', 0, false, 999999, true);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  blocksLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'blocks', 0, true, length, include);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  blocksLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'blocks', length, include, 999999, true);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  blocksLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'blocks',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fileIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'fileId', value: value),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fileIdGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'fileId',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fileIdLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'fileId',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fileIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'fileId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'fullText',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'fullText',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'fullText',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'fullText',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'fullText',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'fullText',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'fullText',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'fullText',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'fullText', value: ''),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  fullTextIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'fullText', value: ''),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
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

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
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

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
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

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  isEmbeddedInPdfEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'isEmbeddedInPdf', value: value),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'languages',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'languages',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'languages',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'languages',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'languages',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'languages',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'languages',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'languages',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'languages', value: ''),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesElementIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'languages', value: ''),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'languages', length, true, length, true);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'languages', 0, true, 0, true);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'languages', 0, false, 999999, true);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'languages', 0, true, length, include);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'languages', length, include, 999999, true);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  languagesLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'languages',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  pageCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'pageCount', value: value),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  pageCountGreaterThan(int value, {bool include = false}) {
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

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  pageCountLessThan(int value, {bool include = false}) {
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

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  pageCountBetween(
    int lower,
    int upper, {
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

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  recognisedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'recognisedAt', value: value),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  recognisedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'recognisedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  recognisedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'recognisedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  recognisedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'recognisedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'sourceHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'sourceHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'sourceHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'sourceHash',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'sourceHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'sourceHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'sourceHash',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'sourceHash',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sourceHash', value: ''),
      );
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  sourceHashIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'sourceHash', value: ''),
      );
    });
  }
}

extension OcrResultEntityQueryObject
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QFilterCondition> {
  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterFilterCondition>
  blocksElement(FilterQuery<OcrBlockEmbed> q) {
    return QueryBuilder.apply(this, (query) {
      return query.object(q, r'blocks');
    });
  }
}

extension OcrResultEntityQueryLinks
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QFilterCondition> {}

extension OcrResultEntityQuerySortBy
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QSortBy> {
  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByAverageConfidence() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'averageConfidence', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByAverageConfidenceDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'averageConfidence', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy> sortByFileId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileId', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByFileIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileId', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByFullText() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fullText', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByFullTextDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fullText', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByIsEmbeddedInPdf() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isEmbeddedInPdf', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByIsEmbeddedInPdfDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isEmbeddedInPdf', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByPageCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pageCount', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByPageCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pageCount', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByRecognisedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recognisedAt', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortByRecognisedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recognisedAt', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortBySourceHash() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceHash', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  sortBySourceHashDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceHash', Sort.desc);
    });
  }
}

extension OcrResultEntityQuerySortThenBy
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QSortThenBy> {
  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByAverageConfidence() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'averageConfidence', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByAverageConfidenceDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'averageConfidence', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy> thenByFileId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileId', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByFileIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fileId', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByFullText() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fullText', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByFullTextDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'fullText', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByIsEmbeddedInPdf() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isEmbeddedInPdf', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByIsEmbeddedInPdfDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isEmbeddedInPdf', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByPageCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pageCount', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByPageCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pageCount', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByRecognisedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recognisedAt', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenByRecognisedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'recognisedAt', Sort.desc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenBySourceHash() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceHash', Sort.asc);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QAfterSortBy>
  thenBySourceHashDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sourceHash', Sort.desc);
    });
  }
}

extension OcrResultEntityQueryWhereDistinct
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct> {
  QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct>
  distinctByAverageConfidence() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'averageConfidence');
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct> distinctByFileId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'fileId');
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct> distinctByFullText({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'fullText', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct>
  distinctByIsEmbeddedInPdf() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isEmbeddedInPdf');
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct>
  distinctByLanguages() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'languages');
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct>
  distinctByPageCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'pageCount');
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct>
  distinctByRecognisedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'recognisedAt');
    });
  }

  QueryBuilder<OcrResultEntity, OcrResultEntity, QDistinct>
  distinctBySourceHash({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sourceHash', caseSensitive: caseSensitive);
    });
  }
}

extension OcrResultEntityQueryProperty
    on QueryBuilder<OcrResultEntity, OcrResultEntity, QQueryProperty> {
  QueryBuilder<OcrResultEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<OcrResultEntity, double, QQueryOperations>
  averageConfidenceProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'averageConfidence');
    });
  }

  QueryBuilder<OcrResultEntity, List<OcrBlockEmbed>, QQueryOperations>
  blocksProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'blocks');
    });
  }

  QueryBuilder<OcrResultEntity, int, QQueryOperations> fileIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'fileId');
    });
  }

  QueryBuilder<OcrResultEntity, String, QQueryOperations> fullTextProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'fullText');
    });
  }

  QueryBuilder<OcrResultEntity, bool, QQueryOperations>
  isEmbeddedInPdfProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isEmbeddedInPdf');
    });
  }

  QueryBuilder<OcrResultEntity, List<String>, QQueryOperations>
  languagesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'languages');
    });
  }

  QueryBuilder<OcrResultEntity, int, QQueryOperations> pageCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'pageCount');
    });
  }

  QueryBuilder<OcrResultEntity, DateTime, QQueryOperations>
  recognisedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'recognisedAt');
    });
  }

  QueryBuilder<OcrResultEntity, String, QQueryOperations> sourceHashProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sourceHash');
    });
  }
}

// **************************************************************************
// IsarEmbeddedGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

const OcrBlockEmbedSchema = Schema(
  name: r'OcrBlockEmbed',
  id: -2651950415327000114,
  properties: {
    r'confidence': PropertySchema(
      id: 0,
      name: r'confidence',
      type: IsarType.double,
    ),
    r'height': PropertySchema(id: 1, name: r'height', type: IsarType.double),
    r'left': PropertySchema(id: 2, name: r'left', type: IsarType.double),
    r'pageIndex': PropertySchema(
      id: 3,
      name: r'pageIndex',
      type: IsarType.long,
    ),
    r'text': PropertySchema(id: 4, name: r'text', type: IsarType.string),
    r'top': PropertySchema(id: 5, name: r'top', type: IsarType.double),
    r'width': PropertySchema(id: 6, name: r'width', type: IsarType.double),
  },

  estimateSize: _ocrBlockEmbedEstimateSize,
  serialize: _ocrBlockEmbedSerialize,
  deserialize: _ocrBlockEmbedDeserialize,
  deserializeProp: _ocrBlockEmbedDeserializeProp,
);

int _ocrBlockEmbedEstimateSize(
  OcrBlockEmbed object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.text.length * 3;
  return bytesCount;
}

void _ocrBlockEmbedSerialize(
  OcrBlockEmbed object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDouble(offsets[0], object.confidence);
  writer.writeDouble(offsets[1], object.height);
  writer.writeDouble(offsets[2], object.left);
  writer.writeLong(offsets[3], object.pageIndex);
  writer.writeString(offsets[4], object.text);
  writer.writeDouble(offsets[5], object.top);
  writer.writeDouble(offsets[6], object.width);
}

OcrBlockEmbed _ocrBlockEmbedDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = OcrBlockEmbed(
    confidence: reader.readDoubleOrNull(offsets[0]) ?? 0,
    height: reader.readDoubleOrNull(offsets[1]) ?? 0,
    left: reader.readDoubleOrNull(offsets[2]) ?? 0,
    pageIndex: reader.readLongOrNull(offsets[3]) ?? 0,
    text: reader.readStringOrNull(offsets[4]) ?? '',
    top: reader.readDoubleOrNull(offsets[5]) ?? 0,
    width: reader.readDoubleOrNull(offsets[6]) ?? 0,
  );
  return object;
}

P _ocrBlockEmbedDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDoubleOrNull(offset) ?? 0) as P;
    case 1:
      return (reader.readDoubleOrNull(offset) ?? 0) as P;
    case 2:
      return (reader.readDoubleOrNull(offset) ?? 0) as P;
    case 3:
      return (reader.readLongOrNull(offset) ?? 0) as P;
    case 4:
      return (reader.readStringOrNull(offset) ?? '') as P;
    case 5:
      return (reader.readDoubleOrNull(offset) ?? 0) as P;
    case 6:
      return (reader.readDoubleOrNull(offset) ?? 0) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

extension OcrBlockEmbedQueryFilter
    on QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QFilterCondition> {
  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  confidenceEqualTo(double value, {double epsilon = Query.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'confidence',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  confidenceGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'confidence',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  confidenceLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'confidence',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  confidenceBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'confidence',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  heightEqualTo(double value, {double epsilon = Query.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'height',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  heightGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'height',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  heightLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'height',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  heightBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'height',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition> leftEqualTo(
    double value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'left',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  leftGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'left',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  leftLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'left',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition> leftBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'left',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  pageIndexEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'pageIndex', value: value),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  pageIndexGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'pageIndex',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  pageIndexLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'pageIndex',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  pageIndexBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'pageIndex',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition> textEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'text',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  textGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'text',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  textLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'text',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition> textBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'text',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  textStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'text',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  textEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'text',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  textContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'text',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition> textMatches(
    String pattern, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'text',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  textIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'text', value: ''),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  textIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'text', value: ''),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition> topEqualTo(
    double value, {
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'top',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  topGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'top',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition> topLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'top',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition> topBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'top',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  widthEqualTo(double value, {double epsilon = Query.epsilon}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'width',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  widthGreaterThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'width',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  widthLessThan(
    double value, {
    bool include = false,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'width',
          value: value,

          epsilon: epsilon,
        ),
      );
    });
  }

  QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QAfterFilterCondition>
  widthBetween(
    double lower,
    double upper, {
    bool includeLower = true,
    bool includeUpper = true,
    double epsilon = Query.epsilon,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'width',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,

          epsilon: epsilon,
        ),
      );
    });
  }
}

extension OcrBlockEmbedQueryObject
    on QueryBuilder<OcrBlockEmbed, OcrBlockEmbed, QFilterCondition> {}
