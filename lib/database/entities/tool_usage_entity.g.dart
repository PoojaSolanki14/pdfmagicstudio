// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tool_usage_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetToolUsageEntityCollection on Isar {
  IsarCollection<ToolUsageEntity> get toolUsageEntitys => this.collection();
}

const ToolUsageEntitySchema = CollectionSchema(
  name: r'ToolUsageEntity',
  id: 1948533428266754594,
  properties: {
    r'failureCount': PropertySchema(
      id: 0,
      name: r'failureCount',
      type: IsarType.long,
    ),
    r'lastUsedAt': PropertySchema(
      id: 1,
      name: r'lastUsedAt',
      type: IsarType.dateTime,
    ),
    r'successCount': PropertySchema(
      id: 2,
      name: r'successCount',
      type: IsarType.long,
    ),
    r'toolId': PropertySchema(id: 3, name: r'toolId', type: IsarType.string),
    r'totalInputBytes': PropertySchema(
      id: 4,
      name: r'totalInputBytes',
      type: IsarType.long,
    ),
    r'totalOutputBytes': PropertySchema(
      id: 5,
      name: r'totalOutputBytes',
      type: IsarType.long,
    ),
    r'totalProcessingMs': PropertySchema(
      id: 6,
      name: r'totalProcessingMs',
      type: IsarType.long,
    ),
    r'useCount': PropertySchema(id: 7, name: r'useCount', type: IsarType.long),
  },

  estimateSize: _toolUsageEntityEstimateSize,
  serialize: _toolUsageEntitySerialize,
  deserialize: _toolUsageEntityDeserialize,
  deserializeProp: _toolUsageEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'toolId': IndexSchema(
      id: -1537962893477976456,
      name: r'toolId',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'toolId',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'lastUsedAt': IndexSchema(
      id: 458483797936957613,
      name: r'lastUsedAt',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'lastUsedAt',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _toolUsageEntityGetId,
  getLinks: _toolUsageEntityGetLinks,
  attach: _toolUsageEntityAttach,
  version: '3.3.2',
);

int _toolUsageEntityEstimateSize(
  ToolUsageEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.toolId.length * 3;
  return bytesCount;
}

void _toolUsageEntitySerialize(
  ToolUsageEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.failureCount);
  writer.writeDateTime(offsets[1], object.lastUsedAt);
  writer.writeLong(offsets[2], object.successCount);
  writer.writeString(offsets[3], object.toolId);
  writer.writeLong(offsets[4], object.totalInputBytes);
  writer.writeLong(offsets[5], object.totalOutputBytes);
  writer.writeLong(offsets[6], object.totalProcessingMs);
  writer.writeLong(offsets[7], object.useCount);
}

ToolUsageEntity _toolUsageEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = ToolUsageEntity();
  object.failureCount = reader.readLong(offsets[0]);
  object.id = id;
  object.lastUsedAt = reader.readDateTime(offsets[1]);
  object.successCount = reader.readLong(offsets[2]);
  object.toolId = reader.readString(offsets[3]);
  object.totalInputBytes = reader.readLong(offsets[4]);
  object.totalOutputBytes = reader.readLong(offsets[5]);
  object.totalProcessingMs = reader.readLong(offsets[6]);
  object.useCount = reader.readLong(offsets[7]);
  return object;
}

P _toolUsageEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLong(offset)) as P;
    case 1:
      return (reader.readDateTime(offset)) as P;
    case 2:
      return (reader.readLong(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    case 4:
      return (reader.readLong(offset)) as P;
    case 5:
      return (reader.readLong(offset)) as P;
    case 6:
      return (reader.readLong(offset)) as P;
    case 7:
      return (reader.readLong(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _toolUsageEntityGetId(ToolUsageEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _toolUsageEntityGetLinks(ToolUsageEntity object) {
  return [];
}

void _toolUsageEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  ToolUsageEntity object,
) {
  object.id = id;
}

extension ToolUsageEntityByIndex on IsarCollection<ToolUsageEntity> {
  Future<ToolUsageEntity?> getByToolId(String toolId) {
    return getByIndex(r'toolId', [toolId]);
  }

  ToolUsageEntity? getByToolIdSync(String toolId) {
    return getByIndexSync(r'toolId', [toolId]);
  }

  Future<bool> deleteByToolId(String toolId) {
    return deleteByIndex(r'toolId', [toolId]);
  }

  bool deleteByToolIdSync(String toolId) {
    return deleteByIndexSync(r'toolId', [toolId]);
  }

  Future<List<ToolUsageEntity?>> getAllByToolId(List<String> toolIdValues) {
    final values = toolIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'toolId', values);
  }

  List<ToolUsageEntity?> getAllByToolIdSync(List<String> toolIdValues) {
    final values = toolIdValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'toolId', values);
  }

  Future<int> deleteAllByToolId(List<String> toolIdValues) {
    final values = toolIdValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'toolId', values);
  }

  int deleteAllByToolIdSync(List<String> toolIdValues) {
    final values = toolIdValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'toolId', values);
  }

  Future<Id> putByToolId(ToolUsageEntity object) {
    return putByIndex(r'toolId', object);
  }

  Id putByToolIdSync(ToolUsageEntity object, {bool saveLinks = true}) {
    return putByIndexSync(r'toolId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByToolId(List<ToolUsageEntity> objects) {
    return putAllByIndex(r'toolId', objects);
  }

  List<Id> putAllByToolIdSync(
    List<ToolUsageEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'toolId', objects, saveLinks: saveLinks);
  }
}

extension ToolUsageEntityQueryWhereSort
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QWhere> {
  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhere> anyLastUsedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'lastUsedAt'),
      );
    });
  }
}

extension ToolUsageEntityQueryWhere
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QWhereClause> {
  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause> idEqualTo(
    Id id,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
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

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause> idLessThan(
    Id id, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause> idBetween(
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

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
  toolIdEqualTo(String toolId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'toolId', value: [toolId]),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
  toolIdNotEqualTo(String toolId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'toolId',
                lower: [],
                upper: [toolId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'toolId',
                lower: [toolId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'toolId',
                lower: [toolId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'toolId',
                lower: [],
                upper: [toolId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
  lastUsedAtEqualTo(DateTime lastUsedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'lastUsedAt', value: [lastUsedAt]),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
  lastUsedAtNotEqualTo(DateTime lastUsedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'lastUsedAt',
                lower: [],
                upper: [lastUsedAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'lastUsedAt',
                lower: [lastUsedAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'lastUsedAt',
                lower: [lastUsedAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'lastUsedAt',
                lower: [],
                upper: [lastUsedAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
  lastUsedAtGreaterThan(DateTime lastUsedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'lastUsedAt',
          lower: [lastUsedAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
  lastUsedAtLessThan(DateTime lastUsedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'lastUsedAt',
          lower: [],
          upper: [lastUsedAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterWhereClause>
  lastUsedAtBetween(
    DateTime lowerLastUsedAt,
    DateTime upperLastUsedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'lastUsedAt',
          lower: [lowerLastUsedAt],
          includeLower: includeLower,
          upper: [upperLastUsedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension ToolUsageEntityQueryFilter
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QFilterCondition> {
  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  failureCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'failureCount', value: value),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  failureCountGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'failureCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  failureCountLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'failureCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  failureCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'failureCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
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

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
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

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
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

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  lastUsedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastUsedAt', value: value),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  lastUsedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastUsedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  lastUsedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastUsedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  lastUsedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastUsedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  successCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'successCount', value: value),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  successCountGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'successCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  successCountLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'successCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  successCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'successCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'toolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'toolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'toolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'toolId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'toolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'toolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'toolId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'toolId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'toolId', value: ''),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  toolIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'toolId', value: ''),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalInputBytesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'totalInputBytes', value: value),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalInputBytesGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'totalInputBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalInputBytesLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'totalInputBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalInputBytesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'totalInputBytes',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalOutputBytesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'totalOutputBytes', value: value),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalOutputBytesGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'totalOutputBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalOutputBytesLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'totalOutputBytes',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalOutputBytesBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'totalOutputBytes',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalProcessingMsEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'totalProcessingMs', value: value),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalProcessingMsGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'totalProcessingMs',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalProcessingMsLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'totalProcessingMs',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  totalProcessingMsBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'totalProcessingMs',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  useCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'useCount', value: value),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  useCountGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'useCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  useCountLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'useCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterFilterCondition>
  useCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'useCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension ToolUsageEntityQueryObject
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QFilterCondition> {}

extension ToolUsageEntityQueryLinks
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QFilterCondition> {}

extension ToolUsageEntityQuerySortBy
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QSortBy> {
  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByFailureCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCount', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByFailureCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCount', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByLastUsedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastUsedAt', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByLastUsedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastUsedAt', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortBySuccessCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'successCount', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortBySuccessCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'successCount', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy> sortByToolId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'toolId', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByToolIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'toolId', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByTotalInputBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalInputBytes', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByTotalInputBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalInputBytes', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByTotalOutputBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalOutputBytes', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByTotalOutputBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalOutputBytes', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByTotalProcessingMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalProcessingMs', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByTotalProcessingMsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalProcessingMs', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByUseCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useCount', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  sortByUseCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useCount', Sort.desc);
    });
  }
}

extension ToolUsageEntityQuerySortThenBy
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QSortThenBy> {
  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByFailureCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCount', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByFailureCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'failureCount', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByLastUsedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastUsedAt', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByLastUsedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastUsedAt', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenBySuccessCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'successCount', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenBySuccessCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'successCount', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy> thenByToolId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'toolId', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByToolIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'toolId', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByTotalInputBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalInputBytes', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByTotalInputBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalInputBytes', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByTotalOutputBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalOutputBytes', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByTotalOutputBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalOutputBytes', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByTotalProcessingMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalProcessingMs', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByTotalProcessingMsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'totalProcessingMs', Sort.desc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByUseCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useCount', Sort.asc);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QAfterSortBy>
  thenByUseCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useCount', Sort.desc);
    });
  }
}

extension ToolUsageEntityQueryWhereDistinct
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct> {
  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct>
  distinctByFailureCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'failureCount');
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct>
  distinctByLastUsedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastUsedAt');
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct>
  distinctBySuccessCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'successCount');
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct> distinctByToolId({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'toolId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct>
  distinctByTotalInputBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'totalInputBytes');
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct>
  distinctByTotalOutputBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'totalOutputBytes');
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct>
  distinctByTotalProcessingMs() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'totalProcessingMs');
    });
  }

  QueryBuilder<ToolUsageEntity, ToolUsageEntity, QDistinct>
  distinctByUseCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'useCount');
    });
  }
}

extension ToolUsageEntityQueryProperty
    on QueryBuilder<ToolUsageEntity, ToolUsageEntity, QQueryProperty> {
  QueryBuilder<ToolUsageEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<ToolUsageEntity, int, QQueryOperations> failureCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'failureCount');
    });
  }

  QueryBuilder<ToolUsageEntity, DateTime, QQueryOperations>
  lastUsedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastUsedAt');
    });
  }

  QueryBuilder<ToolUsageEntity, int, QQueryOperations> successCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'successCount');
    });
  }

  QueryBuilder<ToolUsageEntity, String, QQueryOperations> toolIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'toolId');
    });
  }

  QueryBuilder<ToolUsageEntity, int, QQueryOperations>
  totalInputBytesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'totalInputBytes');
    });
  }

  QueryBuilder<ToolUsageEntity, int, QQueryOperations>
  totalOutputBytesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'totalOutputBytes');
    });
  }

  QueryBuilder<ToolUsageEntity, int, QQueryOperations>
  totalProcessingMsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'totalProcessingMs');
    });
  }

  QueryBuilder<ToolUsageEntity, int, QQueryOperations> useCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'useCount');
    });
  }
}
