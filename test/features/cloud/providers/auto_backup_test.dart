import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/cloud/providers/auto_backup.dart';

/// The one part of the automatic pass that is pure.
///
/// Everything else about it needs preferences, an account and a radio; the
/// interval rule needs none of those, and it is the piece that decides whether a
/// phone spends battery on a check that will find nothing.
void main() {
  final DateTime now = DateTime(2026, 7, 30, 12);

  group('AutoBackupService.isDue', () {
    test('a device that has never backed up is due', () {
      expect(AutoBackupService.isDue(null, now), isTrue);
    });

    test('a pass inside the interval is not due', () {
      expect(
        AutoBackupService.isDue(now.subtract(const Duration(hours: 1)), now),
        isFalse,
      );
    });

    test('a pass at exactly the interval is due', () {
      expect(
        AutoBackupService.isDue(
          now.subtract(AutoBackupService.minimumInterval),
          now,
        ),
        isTrue,
      );
    });

    test('a pass beyond the interval is due', () {
      expect(
        AutoBackupService.isDue(now.subtract(const Duration(days: 3)), now),
        isTrue,
      );
    });

    // A timezone change or a manual clock correction can put the recorded time
    // in the future. Backup must not be locked out until the present catches
    // up, which on a device set a year ahead would be a year.
    test('a timestamp in the future does not lock backup out', () {
      expect(
        AutoBackupService.isDue(now.add(const Duration(days: 400)), now),
        isTrue,
      );
    });
  });
}
