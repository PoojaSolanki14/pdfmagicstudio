import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/convert/data/conversion_api_client.dart';
import 'package:pdf_magic_studio/features/convert/domain/conversion.dart';

/// Response parsing for the conversion service.
///
/// This is the one part of Phase 8 that cannot be exercised end to end until the
/// service exists, so the payload shapes are pinned here instead. The tolerance
/// being tested is deliberate: a client that breaks when `job_id` becomes `id`, or
/// when `status` starts saying `"complete"` instead of `"completed"`, is a client
/// that breaks on a server deploy it should have survived.
void main() {
  group('ConversionApiClient.jobFromJson', () {
    test('reads the canonical shape', () {
      final ConversionJob job = ConversionApiClient.jobFromJson(
        <String, dynamic>{'id': 'job-1', 'status': 'running', 'progress': 0.5},
      );

      expect(job.id, 'job-1');
      expect(job.stage, ConversionStage.running);
      expect(job.progress, 0.5);
      expect(job.isTerminal, isFalse);
    });

    test('accepts the alternative spellings of an id', () {
      for (final String key in <String>['id', 'job_id', 'jobId']) {
        final ConversionJob job = ConversionApiClient.jobFromJson(
          <String, dynamic>{key: 'abc', 'status': 'queued'},
        );
        expect(job.id, 'abc', reason: '$key was not read');
      }
    });

    test('accepts the alternative spellings of a download URL', () {
      for (final String key in <String>[
        'download_url',
        'downloadUrl',
        'result_url',
        'resultUrl',
        'url',
      ]) {
        final ConversionJob job = ConversionApiClient.jobFromJson(
          <String, dynamic>{
            'id': 'a',
            'status': 'succeeded',
            key: 'https://example.test/out.docx',
          },
        );
        expect(job.isDownloadable, isTrue, reason: '$key was not read');
      }
    });

    // A service that reports 0–100 and one that reports 0.0–1.0 are both
    // plausible, and a bar at 5000% is a visible bug.
    test('normalises a percentage into a fraction', () {
      expect(
        ConversionApiClient.jobFromJson(<String, dynamic>{
          'id': 'a',
          'progress': 50,
        }).progress,
        0.5,
      );
      expect(
        ConversionApiClient.jobFromJson(<String, dynamic>{
          'id': 'a',
          'progress': 0.5,
        }).progress,
        0.5,
      );
      expect(
        ConversionApiClient.jobFromJson(<String, dynamic>{
          'id': 'a',
          'percent': 100,
        }).progress,
        1.0,
      );
    });

    // Null progress means "the service does not report one", which leaves the bar
    // indeterminate. Defaulting to zero would show a bar pinned at the start for
    // the whole conversion.
    test('absent progress stays null rather than becoming zero', () {
      final ConversionJob job = ConversionApiClient.jobFromJson(
        <String, dynamic>{'id': 'a', 'status': 'running'},
      );
      expect(job.progress, isNull);
    });

    test('a non-numeric progress is ignored rather than throwing', () {
      final ConversionJob job = ConversionApiClient.jobFromJson(
        <String, dynamic>{'id': 'a', 'progress': 'half done'},
      );
      expect(job.progress, isNull);
    });

    test('the fallback id is used when the body carries none', () {
      final ConversionJob job = ConversionApiClient.jobFromJson(
        <String, dynamic>{'status': 'running'},
        fallbackId: 'known-id',
      );
      expect(job.id, 'known-id');
    });

    test('a blank id does not shadow the fallback', () {
      final ConversionJob job = ConversionApiClient.jobFromJson(
        <String, dynamic>{'id': '   ', 'status': 'running'},
        fallbackId: 'known-id',
      );
      expect(job.id, 'known-id');
    });

    test('an empty body yields an unknown, non-terminal job', () {
      final ConversionJob job = ConversionApiClient.jobFromJson(
        <String, dynamic>{},
      );
      expect(job.id, isEmpty);
      expect(job.stage, ConversionStage.unknown);
      expect(job.isTerminal, isFalse);
      expect(job.isDownloadable, isFalse);
    });

    test('reads a failure message from any of its usual keys', () {
      for (final String key in <String>['message', 'error', 'detail']) {
        final ConversionJob job = ConversionApiClient.jobFromJson(
          <String, dynamic>{'id': 'a', 'status': 'failed', key: 'Bad input'},
        );
        expect(job.message, 'Bad input', reason: '$key was not read');
        expect(job.stage, ConversionStage.failed);
      }
    });

    test('a job can arrive already finished, as a fast service would send', () {
      // The upload response is parsed the same way a poll response is, so a
      // service that converts in under a second never needs to be polled.
      final ConversionJob job = ConversionApiClient.jobFromJson(
        <String, dynamic>{
          'id': 'a',
          'status': 'completed',
          'download_url': '/files/a.docx',
        },
      );
      expect(job.isDownloadable, isTrue);
      expect(job.isTerminal, isTrue);
    });
  });

  group('ConversionApiClient.isConfigured', () {
    test('a build with no base URL reports the service as unconfigured', () {
      expect(ConversionApiClient(baseUrl: '').isConfigured, isFalse);
      expect(ConversionApiClient(baseUrl: '   ').isConfigured, isFalse);
    });

    // A bare host with no scheme cannot be requested, so treating it as
    // configured would offer a button that fails on every press.
    test('a value that is not a usable URL is not configured', () {
      expect(
        ConversionApiClient(baseUrl: 'api.example.test/v1').isConfigured,
        isFalse,
      );
    });

    test('a proper base URL is configured', () {
      expect(
        ConversionApiClient(
          baseUrl: 'https://api.example.test/v1',
        ).isConfigured,
        isTrue,
      );
    });
  });
}
