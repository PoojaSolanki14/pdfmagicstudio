import 'package:isar_community/isar.dart';

part 'search_history_entity.g.dart';

/// Where a search was performed, so the suggestion list stays contextual.
enum SearchScope { library, tools, documentContent }

/// One term the user has searched for.
@collection
class SearchHistoryEntity {
  Id id = Isar.autoIncrement;

  /// The normalised (trimmed, lower-cased) term. Unique so repeating a search
  /// bumps the existing row rather than filling the list with duplicates.
  @Index(unique: true, replace: true)
  late String term;

  /// The term exactly as typed, used for display.
  late String displayTerm;

  @enumerated
  SearchScope scope = SearchScope.library;

  @Index()
  late DateTime searchedAt;

  int useCount = 1;

  /// Number of results the term produced last time — a term that has never
  /// matched anything is a poor suggestion.
  int lastResultCount = 0;
}
