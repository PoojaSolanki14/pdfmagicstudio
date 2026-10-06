// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_history_entity.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetSearchHistoryEntityCollection on Isar {
  IsarCollection<SearchHistoryEntity> get searchHistoryEntitys =>
      this.collection();
}

const SearchHistoryEntitySchema = CollectionSchema(
  name: r'SearchHistoryEntity',
  id: -7201285660364201334,
  properties: {
    r'displayTerm': PropertySchema(
      id: 0,
      name: r'displayTerm',
      type: IsarType.string,
    ),
    r'lastResultCount': PropertySchema(
      id: 1,
      name: r'lastResultCount',
      type: IsarType.long,
    ),
    r'scope': PropertySchema(
      id: 2,
      name: r'scope',
      type: IsarType.byte,
      enumMap: _SearchHistoryEntityscopeEnumValueMap,
    ),
    r'searchedAt': PropertySchema(
      id: 3,
      name: r'searchedAt',
      type: IsarType.dateTime,
    ),
    r'term': PropertySchema(id: 4, name: r'term', type: IsarType.string),
    r'useCount': PropertySchema(id: 5, name: r'useCount', type: IsarType.long),
  },

  estimateSize: _searchHistoryEntityEstimateSize,
  serialize: _searchHistoryEntitySerialize,
  deserialize: _searchHistoryEntityDeserialize,
  deserializeProp: _searchHistoryEntityDeserializeProp,
  idName: r'id',
  indexes: {
    r'term': IndexSchema(
      id: 5114652110782333408,
      name: r'term',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'term',
          type: IndexType.hash,
          caseSensitive: true,
        ),
      ],
    ),
    r'searchedAt': IndexSchema(
      id: 4437879492455379665,
      name: r'searchedAt',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'searchedAt',
          type: IndexType.value,
          caseSensitive: false,
        ),
      ],
    ),
  },
  links: {},
  embeddedSchemas: {},

  getId: _searchHistoryEntityGetId,
  getLinks: _searchHistoryEntityGetLinks,
  attach: _searchHistoryEntityAttach,
  version: '3.3.2',
);

int _searchHistoryEntityEstimateSize(
  SearchHistoryEntity object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.displayTerm.length * 3;
  bytesCount += 3 + object.term.length * 3;
  return bytesCount;
}

void _searchHistoryEntitySerialize(
  SearchHistoryEntity object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.displayTerm);
  writer.writeLong(offsets[1], object.lastResultCount);
  writer.writeByte(offsets[2], object.scope.index);
  writer.writeDateTime(offsets[3], object.searchedAt);
  writer.writeString(offsets[4], object.term);
  writer.writeLong(offsets[5], object.useCount);
}

SearchHistoryEntity _searchHistoryEntityDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = SearchHistoryEntity();
  object.displayTerm = reader.readString(offsets[0]);
  object.id = id;
  object.lastResultCount = reader.readLong(offsets[1]);
  object.scope =
      _SearchHistoryEntityscopeValueEnumMap[reader.readByteOrNull(
        offsets[2],
      )] ??
      SearchScope.library;
  object.searchedAt = reader.readDateTime(offsets[3]);
  object.term = reader.readString(offsets[4]);
  object.useCount = reader.readLong(offsets[5]);
  return object;
}

P _searchHistoryEntityDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readString(offset)) as P;
    case 1:
      return (reader.readLong(offset)) as P;
    case 2:
      return (_SearchHistoryEntityscopeValueEnumMap[reader.readByteOrNull(
                offset,
              )] ??
              SearchScope.library)
          as P;
    case 3:
      return (reader.readDateTime(offset)) as P;
    case 4:
      return (reader.readString(offset)) as P;
    case 5:
      return (reader.readLong(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _SearchHistoryEntityscopeEnumValueMap = {
  'library': 0,
  'tools': 1,
  'documentContent': 2,
};
const _SearchHistoryEntityscopeValueEnumMap = {
  0: SearchScope.library,
  1: SearchScope.tools,
  2: SearchScope.documentContent,
};

Id _searchHistoryEntityGetId(SearchHistoryEntity object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _searchHistoryEntityGetLinks(
  SearchHistoryEntity object,
) {
  return [];
}

void _searchHistoryEntityAttach(
  IsarCollection<dynamic> col,
  Id id,
  SearchHistoryEntity object,
) {
  object.id = id;
}

extension SearchHistoryEntityByIndex on IsarCollection<SearchHistoryEntity> {
  Future<SearchHistoryEntity?> getByTerm(String term) {
    return getByIndex(r'term', [term]);
  }

  SearchHistoryEntity? getByTermSync(String term) {
    return getByIndexSync(r'term', [term]);
  }

  Future<bool> deleteByTerm(String term) {
    return deleteByIndex(r'term', [term]);
  }

  bool deleteByTermSync(String term) {
    return deleteByIndexSync(r'term', [term]);
  }

  Future<List<SearchHistoryEntity?>> getAllByTerm(List<String> termValues) {
    final values = termValues.map((e) => [e]).toList();
    return getAllByIndex(r'term', values);
  }

  List<SearchHistoryEntity?> getAllByTermSync(List<String> termValues) {
    final values = termValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'term', values);
  }

  Future<int> deleteAllByTerm(List<String> termValues) {
    final values = termValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'term', values);
  }

  int deleteAllByTermSync(List<String> termValues) {
    final values = termValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'term', values);
  }

  Future<Id> putByTerm(SearchHistoryEntity object) {
    return putByIndex(r'term', object);
  }

  Id putByTermSync(SearchHistoryEntity object, {bool saveLinks = true}) {
    return putByIndexSync(r'term', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByTerm(List<SearchHistoryEntity> objects) {
    return putAllByIndex(r'term', objects);
  }

  List<Id> putAllByTermSync(
    List<SearchHistoryEntity> objects, {
    bool saveLinks = true,
  }) {
    return putAllByIndexSync(r'term', objects, saveLinks: saveLinks);
  }
}

extension SearchHistoryEntityQueryWhereSort
    on QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QWhere> {
  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhere>
  anySearchedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'searchedAt'),
      );
    });
  }
}

extension SearchHistoryEntityQueryWhere
    on QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QWhereClause> {
  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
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

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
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

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  termEqualTo(String term) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'term', value: [term]),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  termNotEqualTo(String term) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'term',
                lower: [],
                upper: [term],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'term',
                lower: [term],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'term',
                lower: [term],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'term',
                lower: [],
                upper: [term],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  searchedAtEqualTo(DateTime searchedAt) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.equalTo(indexName: r'searchedAt', value: [searchedAt]),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  searchedAtNotEqualTo(DateTime searchedAt) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'searchedAt',
                lower: [],
                upper: [searchedAt],
                includeUpper: false,
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'searchedAt',
                lower: [searchedAt],
                includeLower: false,
                upper: [],
              ),
            );
      } else {
        return query
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'searchedAt',
                lower: [searchedAt],
                includeLower: false,
                upper: [],
              ),
            )
            .addWhereClause(
              IndexWhereClause.between(
                indexName: r'searchedAt',
                lower: [],
                upper: [searchedAt],
                includeUpper: false,
              ),
            );
      }
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  searchedAtGreaterThan(DateTime searchedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'searchedAt',
          lower: [searchedAt],
          includeLower: include,
          upper: [],
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  searchedAtLessThan(DateTime searchedAt, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'searchedAt',
          lower: [],
          upper: [searchedAt],
          includeUpper: include,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterWhereClause>
  searchedAtBetween(
    DateTime lowerSearchedAt,
    DateTime upperSearchedAt, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IndexWhereClause.between(
          indexName: r'searchedAt',
          lower: [lowerSearchedAt],
          includeLower: includeLower,
          upper: [upperSearchedAt],
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension SearchHistoryEntityQueryFilter
    on
        QueryBuilder<
          SearchHistoryEntity,
          SearchHistoryEntity,
          QFilterCondition
        > {
  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'displayTerm',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'displayTerm',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'displayTerm',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'displayTerm',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'displayTerm',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'displayTerm',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'displayTerm',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'displayTerm',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'displayTerm', value: ''),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  displayTermIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'displayTerm', value: ''),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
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

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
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

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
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

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  lastResultCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'lastResultCount', value: value),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  lastResultCountGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'lastResultCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  lastResultCountLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'lastResultCount',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  lastResultCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'lastResultCount',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  scopeEqualTo(SearchScope value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'scope', value: value),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  scopeGreaterThan(SearchScope value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'scope',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  scopeLessThan(SearchScope value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'scope',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  scopeBetween(
    SearchScope lower,
    SearchScope upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'scope',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  searchedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'searchedAt', value: value),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  searchedAtGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'searchedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  searchedAtLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'searchedAt',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  searchedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'searchedAt',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'term',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'term',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'term',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'term',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'term',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'term',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'term',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'term',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'term', value: ''),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  termIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'term', value: ''),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
  useCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'useCount', value: value),
      );
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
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

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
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

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterFilterCondition>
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

extension SearchHistoryEntityQueryObject
    on
        QueryBuilder<
          SearchHistoryEntity,
          SearchHistoryEntity,
          QFilterCondition
        > {}

extension SearchHistoryEntityQueryLinks
    on
        QueryBuilder<
          SearchHistoryEntity,
          SearchHistoryEntity,
          QFilterCondition
        > {}

extension SearchHistoryEntityQuerySortBy
    on QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QSortBy> {
  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByDisplayTerm() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'displayTerm', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByDisplayTermDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'displayTerm', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByLastResultCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastResultCount', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByLastResultCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastResultCount', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByScope() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scope', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByScopeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scope', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortBySearchedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'searchedAt', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortBySearchedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'searchedAt', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByTerm() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'term', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByTermDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'term', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByUseCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useCount', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  sortByUseCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useCount', Sort.desc);
    });
  }
}

extension SearchHistoryEntityQuerySortThenBy
    on QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QSortThenBy> {
  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByDisplayTerm() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'displayTerm', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByDisplayTermDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'displayTerm', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByLastResultCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastResultCount', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByLastResultCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastResultCount', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByScope() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scope', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByScopeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'scope', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenBySearchedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'searchedAt', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenBySearchedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'searchedAt', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByTerm() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'term', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByTermDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'term', Sort.desc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByUseCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useCount', Sort.asc);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QAfterSortBy>
  thenByUseCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'useCount', Sort.desc);
    });
  }
}

extension SearchHistoryEntityQueryWhereDistinct
    on QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QDistinct> {
  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QDistinct>
  distinctByDisplayTerm({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'displayTerm', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QDistinct>
  distinctByLastResultCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastResultCount');
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QDistinct>
  distinctByScope() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'scope');
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QDistinct>
  distinctBySearchedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'searchedAt');
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QDistinct>
  distinctByTerm({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'term', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QDistinct>
  distinctByUseCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'useCount');
    });
  }
}

extension SearchHistoryEntityQueryProperty
    on QueryBuilder<SearchHistoryEntity, SearchHistoryEntity, QQueryProperty> {
  QueryBuilder<SearchHistoryEntity, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<SearchHistoryEntity, String, QQueryOperations>
  displayTermProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'displayTerm');
    });
  }

  QueryBuilder<SearchHistoryEntity, int, QQueryOperations>
  lastResultCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastResultCount');
    });
  }

  QueryBuilder<SearchHistoryEntity, SearchScope, QQueryOperations>
  scopeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'scope');
    });
  }

  QueryBuilder<SearchHistoryEntity, DateTime, QQueryOperations>
  searchedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'searchedAt');
    });
  }

  QueryBuilder<SearchHistoryEntity, String, QQueryOperations> termProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'term');
    });
  }

  QueryBuilder<SearchHistoryEntity, int, QQueryOperations> useCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'useCount');
    });
  }
}
