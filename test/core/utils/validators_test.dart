import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepts ordinary addresses', () {
      expect(Validators.email('user@example.com'), isNull);
      expect(Validators.email('  spaced@example.co.uk  '), isNull);
      expect(Validators.email('first.last+tag@sub.example.org'), isNull);
    });

    test('rejects malformed addresses', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
      expect(Validators.email('no-at-sign'), isNotNull);
      expect(Validators.email('two@@example.com'), isNotNull);
      expect(Validators.email('trailing@example'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('requires length, a letter and a digit', () {
      expect(Validators.password('abcd1234'), isNull);
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('alllettershere'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
    });
  });

  group('Validators.fileName', () {
    test('accepts a normal name', () {
      expect(Validators.fileName('Quarterly report'), isNull);
    });

    test('rejects reserved characters, leading dots and empty input', () {
      expect(Validators.fileName('report:final'), isNotNull);
      expect(Validators.fileName('a/b'), isNotNull);
      expect(Validators.fileName('.hidden'), isNotNull);
      expect(Validators.fileName('   '), isNotNull);
    });
  });

  group('Validators.pdfPassword', () {
    test('enforces the 32-byte limit of the PDF security handler', () {
      expect(Validators.pdfPassword('hunter22'), isNull);
      expect(Validators.pdfPassword('abc'), isNotNull);
      expect(Validators.pdfPassword('x' * 33), isNotNull);
      expect(Validators.pdfPassword('x' * 32), isNull);
    });
  });

  // Page-range parsing moved to `PageExpression` in Phase 3; its tests live in
  // test/features/pdf_operations/domain/page_selection_test.dart.

  group('Validators.isSupportedExtension', () {
    test('is case- and dot-insensitive', () {
      expect(Validators.isSupportedExtension('.PDF'), isTrue);
      expect(Validators.isSupportedExtension('docx'), isTrue);
      expect(Validators.isSupportedExtension('heic'), isTrue);
      expect(Validators.isSupportedExtension('exe'), isFalse);
    });
  });
}
