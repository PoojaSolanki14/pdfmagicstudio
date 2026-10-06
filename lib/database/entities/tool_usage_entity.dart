import 'package:isar_community/isar.dart';

part 'tool_usage_entity.g.dart';

/// Per-tool usage counters that drive the "Most used" section on the home
/// dashboard and the free-tier daily quota.
///
/// Deliberately local-only: this never leaves the device, so the dashboard
/// personalises itself without the app having to send a usage profile anywhere.
@collection
class ToolUsageEntity {
  Id id = Isar.autoIncrement;

  /// Matches `PdfTool.id` in the catalog.
  @Index(unique: true, replace: true)
  late String toolId;

  int useCount = 0;

  /// Successful completions. Diverging from [useCount] means users are opening
  /// the tool and abandoning it — worth knowing when tuning a flow.
  int successCount = 0;

  int failureCount = 0;

  @Index()
  late DateTime lastUsedAt;

  /// Total wall-clock time spent processing, for local performance tracking.
  int totalProcessingMs = 0;

  /// Total bytes read and written by this tool, used by the storage screen.
  int totalInputBytes = 0;
  int totalOutputBytes = 0;

  @ignore
  double get successRate => useCount == 0 ? 0 : successCount / useCount;

  @ignore
  Duration get averageProcessingTime => successCount == 0
      ? Duration.zero
      : Duration(milliseconds: totalProcessingMs ~/ successCount);
}
