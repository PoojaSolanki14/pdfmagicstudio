import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

extension FileSizeX on int {
  /// Human file size using binary units, matching what a file manager shows.
  ///
  /// Precision scales with magnitude: `948 B`, `1.4 MB`, `312 MB` — showing
  /// `1.40 MB` and `312.00 MB` with the same two decimals reads as noise.
  String get asFileSize {
    if (this <= 0) return '0 B';
    const List<String> units = <String>['B', 'KB', 'MB', 'GB', 'TB'];
    final int exponent = math.min(
      (math.log(this) / math.log(1024)).floor(),
      units.length - 1,
    );
    final double value = this / math.pow(1024, exponent);
    final int decimals = exponent == 0
        ? 0
        : value < 10
        ? 1
        : 0;
    return '${value.toStringAsFixed(decimals)} ${units[exponent]}';
  }

  /// Duration readout for progress panels: `4s`, `1m 20s`, `1h 03m`.
  String get asDurationLabel {
    final Duration d = Duration(milliseconds: this);
    if (d.inHours > 0) {
      return '${d.inHours}h ${(d.inMinutes % 60).toString().padLeft(2, '0')}m';
    }
    if (d.inMinutes > 0) {
      return '${d.inMinutes}m ${(d.inSeconds % 60).toString().padLeft(2, '0')}s';
    }
    if (d.inSeconds > 0) return '${d.inSeconds}s';
    return '${d.inMilliseconds}ms';
  }
}

extension PercentX on double {
  /// `0.0`–`1.0` as a whole-number percentage string.
  String get asPercent => '${(clamp(0.0, 1.0) * 100).round()}%';

  /// Size reduction between two byte counts, e.g. `-84%`.
  static String reduction(int before, int after) {
    if (before <= 0) return '0%';
    final double delta = (before - after) / before;
    final int percent = (delta * 100).round();
    return percent >= 0 ? '-$percent%' : '+${percent.abs()}%';
  }
}

extension DateTimeX on DateTime {
  /// Relative label used in file lists: `Just now`, `12 min ago`, `Yesterday`,
  /// `4 Mar`, `4 Mar 2024`.
  String get asRelativeLabel {
    final DateTime now = DateTime.now();
    final Duration diff = now.difference(this);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24 && now.day == day) {
      return DateFormat.jm().format(this);
    }
    if (diff.inDays < 2) return 'Yesterday';
    if (diff.inDays < 7) return DateFormat.EEEE().format(this);
    if (year == now.year) return DateFormat('d MMM').format(this);
    return DateFormat('d MMM yyyy').format(this);
  }

  String get asFullLabel => DateFormat('d MMM yyyy, HH:mm').format(this);

  String get asDateLabel => DateFormat('d MMM yyyy').format(this);

  /// Midnight on the same calendar day, for grouping a list by date.
  DateTime get startOfDay => DateTime(year, month, day);

  bool get isToday {
    final DateTime now = DateTime.now();
    return now.year == year && now.month == month && now.day == day;
  }
}

extension StringX on String {
  /// Trims to [maxLength], keeping the file extension visible.
  ///
  /// `Quarterly financial report 2024 final.pdf` becomes
  /// `Quarterly financia….pdf` rather than `Quarterly financial rep…`, so the
  /// user can still tell what kind of file it is.
  String ellipsiseFileName([int maxLength = 28]) {
    if (length <= maxLength) return this;
    final String ext = p.extension(this);
    final String stem = p.basenameWithoutExtension(this);
    final int keep = math.max(4, maxLength - ext.length - 1);
    if (stem.length <= keep) return this;
    return '${stem.substring(0, keep)}…$ext';
  }

  String get capitalised =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  /// Upper-case extension without the dot, for a file-type badge: `PDF`.
  String get extensionLabel {
    final String ext = p.extension(this).replaceFirst('.', '');
    return ext.isEmpty ? 'FILE' : ext.toUpperCase();
  }

  /// Collapses whitespace and lower-cases, for search comparison.
  String get normalisedForSearch =>
      trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  bool get isBlank => trim().isEmpty;
}

extension IterableX<T> on Iterable<T> {
  /// First element matching [test], or null. `firstWhere` throws, which forces
  /// a try/catch at every call site.
  T? firstWhereOrNull(bool Function(T element) test) {
    for (final T element in this) {
      if (test(element)) return element;
    }
    return null;
  }

  /// Splits into buckets keyed by [keyOf], preserving insertion order.
  Map<K, List<T>> groupBy<K>(K Function(T element) keyOf) {
    final Map<K, List<T>> result = <K, List<T>>{};
    for (final T element in this) {
      result.putIfAbsent(keyOf(element), () => <T>[]).add(element);
    }
    return result;
  }
}
