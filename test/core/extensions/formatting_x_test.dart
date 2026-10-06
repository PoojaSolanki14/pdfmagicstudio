import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/extensions/formatting_x.dart';

void main() {
  group('asFileSize', () {
    test('uses binary units with magnitude-appropriate precision', () {
      expect(0.asFileSize, '0 B');
      expect(948.asFileSize, '948 B');
      expect(1024.asFileSize, '1.0 KB');
      expect((1024 * 1024).asFileSize, '1.0 MB');
      expect((5 * 1024 * 1024).asFileSize, '5.0 MB');
      // Past 10 units the decimal is noise, so it is dropped.
      expect((312 * 1024 * 1024).asFileSize, '312 MB');
      expect((3 * 1024 * 1024 * 1024).asFileSize, '3.0 GB');
    });

    test('treats negatives as empty rather than producing nonsense', () {
      expect((-5).asFileSize, '0 B');
    });
  });

  group('asDurationLabel', () {
    test('scales the unit to the magnitude', () {
      expect(450.asDurationLabel, '450ms');
      expect(4000.asDurationLabel, '4s');
      expect(80000.asDurationLabel, '1m 20s');
      expect(3780000.asDurationLabel, '1h 03m');
    });
  });

  group('PercentX', () {
    test('formats a fraction and clamps out-of-range input', () {
      expect(0.42.asPercent, '42%');
      expect(1.8.asPercent, '100%');
      expect((-0.2).asPercent, '0%');
    });

    test('reduction reports the direction of the change', () {
      expect(PercentX.reduction(100, 16), '-84%');
      expect(PercentX.reduction(100, 120), '+20%');
      expect(PercentX.reduction(0, 10), '0%');
    });
  });

  group('ellipsiseFileName', () {
    test('leaves short names alone', () {
      expect('report.pdf'.ellipsiseFileName(), 'report.pdf');
    });

    test('keeps the extension visible when truncating', () {
      final String result = 'Quarterly financial report 2024 final.pdf'
          .ellipsiseFileName(24);

      expect(result.endsWith('.pdf'), isTrue);
      expect(result.contains('…'), isTrue);
      expect(result.length, lessThanOrEqualTo(25));
    });
  });

  group('extensionLabel', () {
    test('upper-cases the extension and falls back for none', () {
      expect('a/b/report.pdf'.extensionLabel, 'PDF');
      expect('scan.JPG'.extensionLabel, 'JPG');
      expect('README'.extensionLabel, 'FILE');
    });
  });

  group('DateTimeX.asRelativeLabel', () {
    test('describes recent instants relatively', () {
      final DateTime now = DateTime.now();

      expect(now.asRelativeLabel, 'Just now');
      expect(
        now.subtract(const Duration(minutes: 12)).asRelativeLabel,
        '12 min ago',
      );
    });

    test('startOfDay strips the time component', () {
      final DateTime start = DateTime(2026, 3, 4, 17, 42).startOfDay;
      expect(start, DateTime(2026, 3, 4));
    });
  });

  group('IterableX', () {
    test('firstWhereOrNull returns null instead of throwing', () {
      const List<int> numbers = <int>[1, 2, 3];
      expect(numbers.firstWhereOrNull((int n) => n > 2), 3);
      expect(numbers.firstWhereOrNull((int n) => n > 9), isNull);
    });

    test('groupBy preserves insertion order', () {
      final Map<bool, List<int>> grouped = <int>[
        1,
        2,
        3,
        4,
      ].groupBy((int n) => n.isEven);

      expect(grouped[true], <int>[2, 4]);
      expect(grouped[false], <int>[1, 3]);
    });
  });

  group('StringX.isBlank', () {
    test('treats whitespace as blank', () {
      expect(''.isBlank, isTrue);
      expect('   '.isBlank, isTrue);
      expect(' x '.isBlank, isFalse);
    });
  });
}
