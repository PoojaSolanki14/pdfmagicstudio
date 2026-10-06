import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/convert/domain/conversion.dart';

void main() {
  group('ImageExportSettings', () {
    test('quality only applies to the lossy format', () {
      const ImageExportSettings jpeg = ImageExportSettings();
      const ImageExportSettings png = ImageExportSettings(
        format: ImageFormat.png,
      );

      expect(jpeg.isQualityApplied, isTrue);
      expect(png.isQualityApplied, isFalse);
    });

    test('quality is clamped into the range an encoder accepts', () {
      expect(const ImageExportSettings(quality: 0).effectiveQuality, 1);
      expect(const ImageExportSettings(quality: 500).effectiveQuality, 100);
      expect(const ImageExportSettings(quality: 72).effectiveQuality, 72);
    });

    // The summary is what the action bar shows, and a PNG export claiming a
    // "quality 88" it does not have would be a small lie repeated every time.
    test('describe omits quality for PNG and includes it for JPEG', () {
      expect(const ImageExportSettings().describe(), contains('quality'));
      expect(
        const ImageExportSettings(format: ImageFormat.png).describe(),
        isNot(contains('quality')),
      );
    });

    test('describe names greyscale only when it is on', () {
      expect(
        const ImageExportSettings(greyscale: true).describe(),
        contains('greyscale'),
      );
      expect(
        const ImageExportSettings().describe(),
        isNot(contains('greyscale')),
      );
    });
  });

  group('TextToPdfSettings', () {
    test('font size and margin are clamped to usable values', () {
      const TextToPdfSettings tiny = TextToPdfSettings(
        fontSize: 1,
        marginPoints: -40,
      );
      const TextToPdfSettings huge = TextToPdfSettings(
        fontSize: 400,
        marginPoints: 9000,
      );

      expect(tiny.effectiveFontSize, 6);
      expect(tiny.effectiveMargin, 0);
      expect(huge.effectiveFontSize, 32);
      expect(huge.effectiveMargin, 200);
    });

    test('describe names the typeface that will actually be used', () {
      expect(const TextToPdfSettings().describe(), contains('Helvetica'));
      expect(
        const TextToPdfSettings(isMonospaced: true).describe(),
        contains('Courier'),
      );
    });
  });

  group('TextSourceFormat', () {
    test('resolves extensions with or without a dot, in any case', () {
      expect(TextSourceFormat.forExtension('txt'), TextSourceFormat.plain);
      expect(TextSourceFormat.forExtension('.TXT'), TextSourceFormat.plain);
      expect(TextSourceFormat.forExtension('  .Html '), TextSourceFormat.html);
      expect(TextSourceFormat.forExtension('rtf'), TextSourceFormat.rtf);
    });

    test('returns null for anything it cannot typeset', () {
      expect(TextSourceFormat.forExtension('docx'), isNull);
      expect(TextSourceFormat.forExtension('pdf'), isNull);
      expect(TextSourceFormat.forExtension(''), isNull);
      expect(TextSourceFormat.forExtension('.'), isNull);
    });

    // Which formats warn the user is a product decision, not an implementation
    // detail: plain text has nothing to lose and the other two do.
    test('only the marked-up formats lose formatting', () {
      expect(TextSourceFormat.plain.losesFormatting, isFalse);
      expect(TextSourceFormat.html.losesFormatting, isTrue);
      expect(TextSourceFormat.rtf.losesFormatting, isTrue);
    });
  });

  group('OfficeConversion', () {
    test('every catalog id maps to exactly one conversion', () {
      const List<String> ids = <String>[
        'pdf-to-word',
        'pdf-to-excel',
        'pdf-to-powerpoint',
        'office-to-pdf',
      ];

      for (final String id in ids) {
        expect(
          OfficeConversion.forToolId(id),
          isNotNull,
          reason: '$id has no OfficeConversion, so its screen cannot resolve',
        );
      }
      expect(OfficeConversion.values.length, ids.length);
    });

    test('an unknown id resolves to null rather than a default', () {
      expect(OfficeConversion.forToolId('merge'), isNull);
      expect(OfficeConversion.forToolId(''), isNull);
    });

    // The screen picks its input picker from this, so getting it backwards would
    // offer a library of PDFs to the one tool that wants a Word file.
    test('only office-to-pdf takes a non-PDF input', () {
      expect(OfficeConversion.pdfToWord.takesPdf, isTrue);
      expect(OfficeConversion.pdfToExcel.takesPdf, isTrue);
      expect(OfficeConversion.pdfToPowerpoint.takesPdf, isTrue);
      expect(OfficeConversion.officeToPdf.takesPdf, isFalse);
    });

    test('output extensions are bare, as the file system service expects', () {
      for (final OfficeConversion conversion in OfficeConversion.values) {
        expect(conversion.outputExtension, isNot(startsWith('.')));
        expect(conversion.endpoint, isNot(startsWith('/')));
      }
    });
  });

  group('ConversionStage.parse', () {
    test('accepts the spellings a service might reasonably use', () {
      for (final String queued in <String>[
        'queued',
        'PENDING',
        'accepted',
        ' waiting ',
      ]) {
        expect(ConversionStage.parse(queued), ConversionStage.queued);
      }
      for (final String running in <String>[
        'running',
        'processing',
        'in_progress',
        'STARTED',
      ]) {
        expect(ConversionStage.parse(running), ConversionStage.running);
      }
      for (final String done in <String>[
        'succeeded',
        'success',
        'completed',
        'complete',
        'done',
      ]) {
        expect(ConversionStage.parse(done), ConversionStage.succeeded);
      }
      for (final String bad in <String>[
        'failed',
        'error',
        'cancelled',
        'canceled',
      ]) {
        expect(ConversionStage.parse(bad), ConversionStage.failed);
      }
    });

    // An unknown status must not read as finished. Treating it as terminal would
    // make the client stop polling and report a failure on a job that was fine.
    test('an unknown or absent status is not terminal', () {
      expect(ConversionStage.parse('transmogrifying'), ConversionStage.unknown);
      expect(ConversionStage.parse(null), ConversionStage.unknown);
      expect(ConversionStage.parse(''), ConversionStage.unknown);
      expect(ConversionStage.unknown.isTerminal, isFalse);
    });

    test('only success and failure are terminal', () {
      expect(ConversionStage.succeeded.isTerminal, isTrue);
      expect(ConversionStage.failed.isTerminal, isTrue);
      expect(ConversionStage.queued.isTerminal, isFalse);
      expect(ConversionStage.running.isTerminal, isFalse);
    });
  });

  group('ConversionJob', () {
    test('is downloadable only when succeeded with a URL', () {
      const ConversionJob ready = ConversionJob(
        id: 'a',
        stage: ConversionStage.succeeded,
        downloadUrl: 'https://example.test/a.docx',
      );
      const ConversionJob succeededWithoutUrl = ConversionJob(
        id: 'a',
        stage: ConversionStage.succeeded,
      );
      const ConversionJob runningWithUrl = ConversionJob(
        id: 'a',
        stage: ConversionStage.running,
        downloadUrl: 'https://example.test/a.docx',
      );

      expect(ready.isDownloadable, isTrue);
      expect(succeededWithoutUrl.isDownloadable, isFalse);
      expect(runningWithUrl.isDownloadable, isFalse);
    });

    test('an empty URL does not count as one', () {
      const ConversionJob job = ConversionJob(
        id: 'a',
        stage: ConversionStage.succeeded,
        downloadUrl: '',
      );
      expect(job.isDownloadable, isFalse);
    });
  });
}
