// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cloud_cache_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetCloudCacheEntityCollection on Isar {
  IsarCollection<CloudCacheEntity> get cloudCacheEntitys => this.collection();
}

const CloudCacheEntitySchema = CollectionSchema(
  name: r'CloudCacheEntity',
  id: -3962093051283489223,
  properties: {
    r'cachedAt': PropertySchema(
      id: 0,
      name: r'cachedAt',
      type: IsarType.dateTime,
    ),
    r'isFolder': PropertySchema(id: 1, name: r'isFolder', type: IsarType.bool),
    r'lastError': PropertySchema(
      id: 2,
      name: r'lastError',
      type: IsarType.string,
    ),
    r'lastSyncedAt': PropertySchema(
      id: 3,
      name: r'lastSyncedAt',
      type: IsarType.dateTime,
    ),
    r'libraryFileId': PropertySchema(
      id: 4,
      name: r'libraryFileId',
      type: IsarType.long,
    ),
    r'localPath': PropertySchema(
      id: 5,
      name: r'localPath',
      type: IsarType.string,
    ),
    r'mimeType': PropertySchema(
      id: 6,
      name: r'mimeType',
      type: IsarType.string,
    ),
    r'name': PropertySchema(id: 7, name: r'name', type: IsarType.string),
    r'parentRemoteId': PropertySchema(
      id: 8,
      name: r'parentRemoteId',
      type: IsarType.string,
    ),
    r'provider': PropertySchema(
      id: 9,
      name: r'provider',
      type: IsarType.byte,
      enumMap: _CloudCacheEntityproviderEnumValueMap,
    ),
    r'providerIndex': PropertySchema(
      id: 10,
      name: r'providerIndex',
      type: IsarType.long,
    ),
    r'remoteId': PropertySchema(
      id: 11,
      name: r'remoteId',
      type: IsarType.string,
    ),
    r'remoteModifiedAt': PropertySchema(
      id: 12,
      name: r'remoteModifiedAt',
      type: IsarType.dateTime,
    ),
    r'revision': PropertySchema(
      id: 13,
      name: r'revision',
      type: IsarType.string,
    ),
    r'sizeBytes': PropertySchema(
      id: 14,
      name: r'sizeBytes',
      type: IsarType.long,
    ),
    r'syncState': PropertySchema(
      id: 15,
      name: r'syncState',
      type: IsarType.byte,
      enumMap: _CloudCacheEntitysyncStateEnumValueMap,
    ),
  },

  estimateSize: _cloudCacheEntityEstimateSize,
  serialize: _cloudCacheEntitySerialize,
  deserialize: _cloudCacheEntityDeserialize,
  deserializeProp: _cloudCacheEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'providerIndex_remoteId': IndexSchema(
      id: -7505686431347439554,
      name: r'providerIndex_remoteId',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'providerIndex',
          type: IndexType.value,
          caseSensitive: false,
        ),
        IndexPropertySchema(
          name: r'remoteId',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'parentRemoteId': IndexSchema(
      id: -3138871925998273599,
      name: r'parentRemoteId',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'parentRemoteId',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'cachedAt': IndexSchema(
      id: -699654806693614168,
      name: r'cachedAt',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'cachedAt',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _cloudCacheEntityGetId,
  getLinks: _cloudCacheEntityGetLinks,
  attach: _cloudCacheEntityAttach,
  version: '3.3.2',
);

int _cloudCacheEntityEstimateSize(
  CloudCacheEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.lastError;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.localPath;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.mimeType;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.name.length * 3;
  {
    final value = object.parentRemoteId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.remoteId.length * 3;
  {
    final value = object.revision;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _cloudCacheEntitySerialize(
  CloudCacheEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.cachedAt);
  writer.writeBool(offsets[1], object.isFolder);
  writer.writeString(offsets[2], object.lastError);
  writer.writeDateTime(offsets[3], object.lastSyncedAt);
  writer.writeLong(offsets[4], object.libraryFileId);
  writer.writeString(offsets[5], object.localPath);
  writer.writeString(offsets[6], object.mimeType);
  writer.writeString(offsets[7], object.name);
  writer.writeString(offsets[8], object.parentRemoteId);
  writer.writeByte(offsets[9], object.provider.index);
  writer.writeLong(offsets[10], object.providerIndex);
  writer.writeString(offsets[11], object.remoteId);
  writer.writeDateTime(offsets[12], object.remoteModifiedAt);
  writer.writeString(offsets[13], object.revision);
  writer.writeLong(offsets[14], object.sizeBytes);
  writer.writeByte(offsets[15], object.syncState.index);
}

CloudCacheEntity _cloudCacheEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = CloudCacheEntity();
  object.cachedAt = reader.readDateTime(offsets[0]);
  object.id = id;
  object.isFolder = reader.readBool(offsets[1]);
  object.lastError = reader.readStringOrNull(offsets[2]);
  object.lastSyncedAt = reader.readDateTimeOrNull(offsets[3]);
  object.libraryFileId = reader.readLongOrNull(offsets[4]);
  object.localPath = reader.readStringOrNull(offsets[5]);
  object.mimeType = reader.readStringOrNull(offsets[6]);
  object.name = reader.readString(offsets[7]);
  object.parentRemoteId = reader.readStringOrNull(offsets[8]);
  object.provider =
      _CloudCacheEntityproviderValueEnumMap[reader.readByteOrNull(
        offsets[9],
      )] ??
      CloudProvider.googleDrive;
  object.providerIndex = reader.readLong(offsets[10]);
  object.remoteId = reader.readString(offsets[11]);
  object.remoteModifiedAt = reader.readDateTimeOrNull(offsets[12]);
  object.revision = reader.readStringOrNull(offsets[13]);
  object.sizeBytes = reader.readLong(offsets[14]);
  object.syncState =
      _CloudCacheEntitysyncStateValueEnumMap[reader.readByteOrNull(
        offsets[15],
      )] ??
      CloudSyncState.remoteOnly;
  return object;
}

P _cloudCacheEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDateTime(offset)) as P;
    case 1:
      return (reader.readBool(offset)) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 4:
      return (reader.readLongOrNull(offset)) as P;
    case 5:
      return (reader.readStringOrNull(offset)) as P;
    case 6:
      return (reader.readStringOrNull(offset)) as P;
    case 7:
      return (reader.readString(offset)) as P;
    case 8:
      return (reader.readStringOrNull(offset)) as P;
    case 9:
      return (_CloudCacheEntityproviderValueEnumMap[reader.readByteOrNull(
                offset,
              )] ??
              CloudProvider.googleDrive)
          as P;
    case 10:
      return (reader.readLong(offset)) as P;
    case 11:
      return (reader.readString(offset)) as P;
    case 12:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 13:
      return (reader.readStringOrNull(offset)) as P;
    case 14:
      return (reader.readLong(offset)) as P;
    case 15:
      return (_CloudCacheEntitysyncStateValueEnumMap[reader.readByteOrNull(
                offset,
              )] ??
              CloudSyncState.remoteOnly)
          as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _CloudCacheEntityproviderEnumValueMap = {
  'googleDrive': 0,
  'dropbox': 1,
  'oneDrive': 2,
  'iCloud': 3,
  'box': 4,
  'webDav': 5,
};
const _CloudCacheEntityproviderValueEnumMap = {
  0: CloudProvider.googleDrive,
  1: CloudProvider.dropbox,
  2: CloudProvider.oneDrive,
  3: CloudProvider.iCloud,
  4: CloudProvider.box,
  5: CloudProvider.webDav,
};
const _CloudCacheEntitysyncStateEnumValueMap = {
  'remoteOnly': 0,
  'downloading': 1,
  'cached': 2,
  'uploading': 3,
  'conflict': 4,
  'error': 5,
};
const _CloudCacheEntitysyncStateValueEnumMap = {
  0: CloudSyncState.remoteOnly,
  1: CloudSyncState.downloading,
  2: CloudSyncState.cached,
  3: CloudSyncState.uploading,
  4: CloudSyncState.conflict,
  5: CloudSyncState.error,
};

Id _cloudCacheEntityGetId(CloudCacheEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _cloudCacheEntityGetLinks(CloudCacheEntity object) {
  return [];
}

void _cloudCacheEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  CloudCacheEntity object,
) {
  object.id = id;
}

extension CloudCacheEntityByIndex on IsarCollection<CloudCacheEntity> {
  Future<CloudCacheEntity?> getByProviderIndexRemoteId(
    int providerIndex,
    String remoteId,
  ) {
    return getByIndex(r'providerIndex_remoteId', [providerIndex, remoteId]);
  }

  CloudCacheEntity? getByProviderIndexRemoteIdSync(
    int providerIndex,
    String remoteId,
  ) {
    return getByIndexSync(r'providerIndex_remoteId', [providerIndex, remoteId]);
  }

  Future<bool> deleteByProviderIndexRemoteId(
    int providerIndex,
    String remoteId,
  ) {
    return deleteByIndex(r'providerIndex_remoteId', [providerIndex, remoteId]);
  }

  bool deleteByProviderIndexRemoteIdSync(int providerIndex, String remoteId) {
    return deleteByIndexSync(r'providerIndex_remoteId', [
      providerIndex,
      remoteId,
    ]);
  }

  Future<List<CloudCacheEntity?>> getAllByProviderIndexRemoteId(
    List<int> providerIndexValues,
    List<String> remoteIdValues,
  ) {
    final len = providerIndexValues.length;
    assert(
      remoteIdValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([providerIndexValues[i], remoteIdValues[i]]);
    }

    return getAllByIndex(r'providerIndex_remoteId', values);
  }

  List<CloudCacheEntity?> getAllByProviderIndexRemoteIdSync(
    List<int> providerIndexValues,
    List<String> remoteIdValues,
  ) {
    final len = providerIndexValues.length;
    assert(
      remoteIdValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([providerIndexValues[i], remoteIdValues[i]]);
    }

    return getAllByIndexSync(r'providerIndex_remoteId', values);
  }

  Future<int> deleteAllByProviderIndexRemoteId(
    List<int> providerIndexValues,
    List<String> remoteIdValues,
  ) {
    final len = providerIndexValues.length;
    assert(
      remoteIdValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([providerIndexValues[i], remoteIdValues[i]]);
    }

    return deleteAllByIndex(r'providerIndex_remoteId', values);
  }

  int deleteAllByProviderIndexRemoteIdSync(
    List<int> providerIndexValues,
    List<String> remoteIdValues,
  ) {
    final len = providerIndexValues.length;
    assert(
      remoteIdValues.length == len,
      'All index values must have the same length',
    );
    final values = <List<dynamic>>[];
    for (var i = 0; i < len; i++) {
      values.add([providerIndexValues[i], remoteIdValues[i]]);
    }

    return deleteAllByIndexSync(r'providerIndex_remoteId', values);
  }

  Future<Id> putByProviderIndexRemoteId(CloudCacheEntity object) {
    return putByIndex(r'providerIndex_remoteId', object);
  }

  Id putByProviderIndexRemoteIdSync(
    CloudCacheEntity object, {
    bool saveLinks = true,
  }) {
    return putByIndexSync(
      r'providerIndex_remoteId',
      object,
      saveLinks: saveLinks,
    );
  }

  Future<List<Id>> putAllByProviderIndexRemoteId(
    List<CloudCacheEntity> objects,
  ) {
    return putAllByIndex(r'providerIndex_remoteId', objects);
  }

  List<Id> putAllByProviderIndexRemoteIdSync(
    List<CloudCacheEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(
      r'providerIndex_remoteId',
      objects,
      saveLinks: saveLinks,
    );
  }
}

extension CloudCacheEntityQueryWhereSort
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QWhere> {
  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhere> anyCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'cachedAt'),
      );
    });
  }
}

extension CloudCacheEntityQueryWhere
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QWhereClause> {
  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause> idEqualTo(
    Id id,
  ) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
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

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause> idBetween(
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

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  providerIndexEqualToAnyRemoteId(int providerIndex) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'providerIndex_remoteId',
          value: [providerIndex],
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  providerIndexNotEqualToAnyRemoteId(int providerIndex) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'providerIndex_remoteId',
                lower: [],
                upper: [providerIndex],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'providerIndex_remoteId',
                lower: [providerIndex],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'providerIndex_remoteId',
                lower: [providerIndex],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'providerIndex_remoteId',
                lower: [],
                upper: [providerIndex],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  providerIndexGreaterThanAnyRemoteId(
    int providerIndex, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'providerIndex_remoteId',
          lower: [providerIndex],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  providerIndexLessThanAnyRemoteId(int providerIndex, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'providerIndex_remoteId',
          lower: [],
          upper: [providerIndex],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  providerIndexBetweenAnyRemoteId(
    int lowerProviderIndex,
    int upperProviderIndex, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'providerIndex_remoteId',
          lower: [lowerProviderIndex],
          includeLower: includeLower,
          upper: [upperProviderIndex],
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  providerIndexRemoteIdEqualTo(int providerIndex, String remoteId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'providerIndex_remoteId',
          value: [providerIndex, remoteId],
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  providerIndexEqualToRemoteIdNotEqualTo(int providerIndex, String remoteId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'providerIndex_remoteId',
                lower: [providerIndex],
                upper: [providerIndex, remoteId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'providerIndex_remoteId',
                lower: [providerIndex, remoteId],
                includeLower: false,
                upper: [providerIndex],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'providerIndex_remoteId',
                lower: [providerIndex, remoteId],
                includeLower: false,
                upper: [providerIndex],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'providerIndex_remoteId',
                lower: [providerIndex],
                upper: [providerIndex, remoteId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  parentRemoteIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'parentRemoteId', value: [null]),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  parentRemoteIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'parentRemoteId',
          lower: [null],
          includeLower: false,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  parentRemoteIdEqualTo(String? parentRemoteId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(
          indexName: r'parentRemoteId',
          value: [parentRemoteId],
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  parentRemoteIdNotEqualTo(String? parentRemoteId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'parentRemoteId',
                lower: [],
                upper: [parentRemoteId],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'parentRemoteId',
                lower: [parentRemoteId],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'parentRemoteId',
                lower: [parentRemoteId],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'parentRemoteId',
                lower: [],
                upper: [parentRemoteId],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  cachedAtEqualTo(DateTime cachedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'cachedAt', value: [cachedAt]),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  cachedAtNotEqualTo(DateTime cachedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'cachedAt',
                lower: [],
                upper: [cachedAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'cachedAt',
                lower: [cachedAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'cachedAt',
                lower: [cachedAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'cachedAt',
                lower: [],
                upper: [cachedAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  cachedAtGreaterThan(DateTime cachedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'cachedAt',
          lower: [cachedAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  cachedAtLessThan(DateTime cachedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'cachedAt',
          lower: [],
          upper: [cachedAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterWhereClause>
  cachedAtBetween(
    DateTime lowerCachedAt,
    DateTime upperCachedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'cachedAt',
          lower: [lowerCachedAt],
          includeLower: includeLower,
          upper: [upperCachedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension CloudCacheEntityQueryFilter
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QFilterCondition> {
  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  cachedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'cachedAt', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  cachedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'cachedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  cachedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'cachedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  cachedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'cachedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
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

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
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

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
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

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  isFolderEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'isFolder', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lastError'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lastError'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'lastError',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastError',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastError',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastError',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'lastError',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'lastError',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'lastError',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'lastError',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastError', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastErrorIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'lastError', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastSyncedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'lastSyncedAt'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastSyncedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'lastSyncedAt'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastSyncedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastSyncedAt', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastSyncedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastSyncedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastSyncedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastSyncedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  lastSyncedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastSyncedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  libraryFileIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'libraryFileId'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  libraryFileIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'libraryFileId'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  libraryFileIdEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'libraryFileId', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  libraryFileIdGreaterThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'libraryFileId',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  libraryFileIdLessThan(int? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'libraryFileId',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  libraryFileIdBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'libraryFileId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'localPath'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'localPath'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'localPath',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'localPath',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'localPath',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'localPath', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  localPathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'localPath', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'mimeType'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'mimeType'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'mimeType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'mimeType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'mimeType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'mimeType',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'mimeType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'mimeType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'mimeType',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'mimeType',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'mimeType', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  mimeTypeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'mimeType', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'name',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'name',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'name',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'name', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  nameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'name', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'parentRemoteId'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'parentRemoteId'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'parentRemoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'parentRemoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'parentRemoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'parentRemoteId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'parentRemoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'parentRemoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'parentRemoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'parentRemoteId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'parentRemoteId', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  parentRemoteIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'parentRemoteId', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  providerEqualTo(CloudProvider value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'provider', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  providerGreaterThan(CloudProvider value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'provider',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  providerLessThan(CloudProvider value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'provider',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  providerBetween(
    CloudProvider lower,
    CloudProvider upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'provider',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  providerIndexEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'providerIndex', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  providerIndexGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'providerIndex',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  providerIndexLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'providerIndex',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  providerIndexBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'providerIndex',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'remoteId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'remoteId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'remoteId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'remoteId', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'remoteId', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteModifiedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'remoteModifiedAt'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteModifiedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'remoteModifiedAt'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteModifiedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'remoteModifiedAt', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteModifiedAtGreaterThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'remoteModifiedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteModifiedAtLessThan(DateTime? value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'remoteModifiedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  remoteModifiedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'remoteModifiedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'revision'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'revision'),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'revision',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'revision',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'revision',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'revision', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  revisionIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'revision', value: ''),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  sizeBytesEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'sizeBytes', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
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

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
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

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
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

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  syncStateEqualTo(CloudSyncState value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'syncState', value: value),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  syncStateGreaterThan(CloudSyncState value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'syncState',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  syncStateLessThan(CloudSyncState value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'syncState',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterFilterCondition>
  syncStateBetween(
    CloudSyncState lower,
    CloudSyncState upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'syncState',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension CloudCacheEntityQueryObject
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QFilterCondition> {}

extension CloudCacheEntityQueryLinks
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QFilterCondition> {}

extension CloudCacheEntityQuerySortBy
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QSortBy> {
  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByCachedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByIsFolder() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFolder', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByIsFolderDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFolder', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByLastError() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastError', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByLastErrorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastError', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByLastSyncedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByLibraryFileId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'libraryFileId', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByLibraryFileIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'libraryFileId', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByLocalPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'localPath', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByLocalPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'localPath', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByMimeType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mimeType', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByMimeTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mimeType', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy> sortByName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByParentRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'parentRemoteId', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByParentRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'parentRemoteId', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByProvider() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'provider', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByProviderDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'provider', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByProviderIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerIndex', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByProviderIndexDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerIndex', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByRemoteModifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteModifiedAt', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByRemoteModifiedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteModifiedAt', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortByRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortBySizeBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortBySyncState() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'syncState', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  sortBySyncStateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'syncState', Sort.desc);
    });
  }
}

extension CloudCacheEntityQuerySortThenBy
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QSortThenBy> {
  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByCachedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByIsFolder() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFolder', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByIsFolderDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isFolder', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByLastError() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastError', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByLastErrorDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastError', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByLastSyncedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByLibraryFileId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'libraryFileId', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByLibraryFileIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'libraryFileId', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByLocalPath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'localPath', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByLocalPathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'localPath', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByMimeType() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mimeType', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByMimeTypeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'mimeType', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy> thenByName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'name', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByParentRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'parentRemoteId', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByParentRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'parentRemoteId', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByProvider() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'provider', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByProviderDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'provider', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByProviderIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerIndex', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByProviderIndexDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'providerIndex', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByRemoteId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByRemoteIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteId', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByRemoteModifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteModifiedAt', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByRemoteModifiedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'remoteModifiedAt', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByRevision() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenByRevisionDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'revision', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenBySizeBytesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sizeBytes', Sort.desc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenBySyncState() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'syncState', Sort.asc);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QAfterSortBy>
  thenBySyncStateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'syncState', Sort.desc);
    });
  }
}

extension CloudCacheEntityQueryWhereDistinct
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct> {
  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cachedAt');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByIsFolder() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isFolder');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByLastError({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastError', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastSyncedAt');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByLibraryFileId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'libraryFileId');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByLocalPath({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'localPath', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByMimeType({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'mimeType', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct> distinctByName({
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'name', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByParentRemoteId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'parentRemoteId',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByProvider() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'provider');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByProviderIndex() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'providerIndex');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByRemoteId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'remoteId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByRemoteModifiedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'remoteModifiedAt');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctByRevision({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'revision', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctBySizeBytes() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sizeBytes');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudCacheEntity, QDistinct>
  distinctBySyncState() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'syncState');
    });
  }
}

extension CloudCacheEntityQueryProperty
    on QueryBuilder<CloudCacheEntity, CloudCacheEntity, QQueryProperty> {
  QueryBuilder<CloudCacheEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<CloudCacheEntity, DateTime, QQueryOperations>
  cachedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cachedAt');
    });
  }

  QueryBuilder<CloudCacheEntity, bool, QQueryOperations> isFolderProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isFolder');
    });
  }

  QueryBuilder<CloudCacheEntity, String?, QQueryOperations>
  lastErrorProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastError');
    });
  }

  QueryBuilder<CloudCacheEntity, DateTime?, QQueryOperations>
  lastSyncedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastSyncedAt');
    });
  }

  QueryBuilder<CloudCacheEntity, int?, QQueryOperations>
  libraryFileIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'libraryFileId');
    });
  }

  QueryBuilder<CloudCacheEntity, String?, QQueryOperations>
  localPathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'localPath');
    });
  }

  QueryBuilder<CloudCacheEntity, String?, QQueryOperations> mimeTypeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'mimeType');
    });
  }

  QueryBuilder<CloudCacheEntity, String, QQueryOperations> nameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'name');
    });
  }

  QueryBuilder<CloudCacheEntity, String?, QQueryOperations>
  parentRemoteIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'parentRemoteId');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudProvider, QQueryOperations>
  providerProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'provider');
    });
  }

  QueryBuilder<CloudCacheEntity, int, QQueryOperations>
  providerIndexProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'providerIndex');
    });
  }

  QueryBuilder<CloudCacheEntity, String, QQueryOperations> remoteIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteId');
    });
  }

  QueryBuilder<CloudCacheEntity, DateTime?, QQueryOperations>
  remoteModifiedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'remoteModifiedAt');
    });
  }

  QueryBuilder<CloudCacheEntity, String?, QQueryOperations> revisionProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'revision');
    });
  }

  QueryBuilder<CloudCacheEntity, int, QQueryOperations> sizeBytesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sizeBytes');
    });
  }

  QueryBuilder<CloudCacheEntity, CloudSyncState, QQueryOperations>
  syncStateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'syncState');
    });
  }
}
