import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/document_settings.dart';

void main() {
  group('DocumentProtection.validate', () {
    test('rejects a protection that would change nothing', () {
      expect(const DocumentProtection().validate(), isNotNull);
      expect(
        const DocumentProtection(allowed: DocumentPermission.all).validate(),
        isNotNull,
      );
    });

    test('accepts an open password on its own', () {
      expect(
        const DocumentProtection(openPassword: 'letmein').validate(),
        isNull,
      );
    });

    test('rejects an open password too short to be worth having', () {
      expect(
        const DocumentProtection(openPassword: 'ab').validate(),
        isNotNull,
      );
    });

    test('rejects a password past PDF\'s own 32-byte limit', () {
      // Longer than the classic security handler carries; readers truncate at
      // 32 and the user would be locked out of their own document elsewhere.
      final DocumentProtection long = DocumentProtection(
        openPassword: 'a' * 33,
      );
      expect(long.validate(), contains('32'));
    });

    test('rejects matching open and owner passwords', () {
      // A reader treats a document whose passwords match as unrestricted, so
      // the restrictions the user just set would silently do nothing.
      const DocumentProtection same = DocumentProtection(
        openPassword: 'secret1234',
        ownerPassword: 'secret1234',
      );
      expect(same.validate(), isNotNull);
    });

    test('rejects restrictions with no owner password to defend them', () {
      const DocumentProtection restricted = DocumentProtection(
        allowed: <DocumentPermission>{DocumentPermission.printing},
      );
      expect(restricted.validate(), contains('owner password'));
    });

    test('accepts restrictions once an owner password is set', () {
      const DocumentProtection restricted = DocumentProtection(
        ownerPassword: 'owner1234',
        allowed: DocumentPermission.readOnly,
      );
      expect(restricted.validate(), isNull);
    });

    test('accepts both passwords when they differ', () {
      expect(
        const DocumentProtection(
          openPassword: 'open1234',
          ownerPassword: 'owner1234',
          allowed: DocumentPermission.readOnly,
        ).validate(),
        isNull,
      );
    });
  });

  group('DocumentProtection', () {
    test('is not encrypting when nothing is set', () {
      expect(const DocumentProtection().isEncrypting, isFalse);
      expect(const DocumentProtection().isRestricting, isFalse);
    });

    test('is encrypting once anything is withheld', () {
      const DocumentProtection restricted = DocumentProtection(
        allowed: DocumentPermission.readOnly,
      );
      expect(restricted.isEncrypting, isTrue);
      expect(restricted.isRestricting, isTrue);
    });

    test('toggling removes a permission that is present', () {
      final DocumentProtection next = const DocumentProtection().toggling(
        DocumentPermission.printing,
      );
      expect(next.allowed, isNot(contains(DocumentPermission.printing)));
      expect(next.allowed.length, DocumentPermission.all.length - 1);
    });

    test('toggling adds a permission that is absent', () {
      const DocumentProtection none = DocumentProtection(
        allowed: <DocumentPermission>{},
      );
      expect(
        none.toggling(DocumentPermission.copying).allowed,
        <DocumentPermission>{DocumentPermission.copying},
      );
    });

    test('describes an unprotected document plainly', () {
      expect(
        const DocumentProtection().describe(),
        'No password, no restrictions',
      );
    });

    test('describes what a reader will meet', () {
      const DocumentProtection protection = DocumentProtection(
        openPassword: 'letmein',
      );
      expect(protection.describe(), contains('password to open'));
      expect(protection.describe(), contains('AES 256-bit'));
    });

    test('says so when a document opens without a password', () {
      const DocumentProtection protection = DocumentProtection(
        ownerPassword: 'owner1234',
        allowed: DocumentPermission.readOnly,
      );
      expect(protection.describe(), contains('opens without a password'));
      expect(protection.describe(), contains('3 restrictions'));
    });
  });

  group('DocumentProperties', () {
    test('an untouched value is empty', () {
      expect(DocumentProperties.empty.isEmpty, isTrue);
      expect(DocumentProperties.empty.filledCount, 0);
    });

    test('counts only fields carrying something', () {
      const DocumentProperties properties = DocumentProperties(
        title: 'Report',
        author: '   ',
        keywords: 'quarterly, finance',
      );
      expect(properties.filledCount, 2);
    });

    test('trimming collapses whitespace-only fields', () {
      const DocumentProperties untidy = DocumentProperties(
        title: '  Report  ',
        author: '   ',
      );
      expect(untidy.trimmed().title, 'Report');
      expect(untidy.trimmed().author, isEmpty);
    });

    test('two values with the same fields compare equal', () {
      // The metadata screen enables its button on `edited != original`, so
      // equality is what stops a no-op edit being offered as a save.
      const DocumentProperties a = DocumentProperties(title: 'Report');
      const DocumentProperties b = DocumentProperties(title: 'Report');
      expect(a, b);
    });
  });
}
