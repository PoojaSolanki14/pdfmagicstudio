import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/error/error_mapper.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/core/error/result.dart';

void main() {
  group('Result', () {
    test('success exposes its value and no failure', () {
      const Result<int> result = Result<int>.success(42);

      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, 42);
      expect(result.failureOrNull, isNull);
    });

    test('failure exposes its failure and no value', () {
      const Result<int> result = Result<int>.failure(
        ValidationFailure(message: 'nope'),
      );

      expect(result.isFailure, isTrue);
      expect(result.valueOrNull, isNull);
      expect(result.failureOrNull?.message, 'nope');
    });

    test('fold runs exactly one branch', () {
      const Result<int> ok = Result<int>.success(2);
      const Result<int> bad = Result<int>.failure(UnknownFailure());

      expect(ok.fold(onSuccess: (int v) => v * 2, onFailure: (_) => -1), 4);
      expect(bad.fold(onSuccess: (int v) => v * 2, onFailure: (_) => -1), -1);
    });

    test('map transforms a success and passes a failure through untouched', () {
      const Failure failure = StorageFailure();

      expect(
        const Result<int>.success(3).map((int v) => v.toString()).valueOrNull,
        '3',
      );
      expect(
        const Result<int>.failure(
          failure,
        ).map((int v) => v.toString()).failureOrNull,
        same(failure),
      );
    });

    test('flatMap chains only on success', () async {
      Future<Result<String>> double(int value) async =>
          Result<String>.success('${value * 2}');

      expect(
        (await const Result<int>.success(5).flatMap(double)).valueOrNull,
        '10',
      );

      bool called = false;
      final Result<String> chained =
          await const Result<int>.failure(UnknownFailure()).flatMap((
            int value,
          ) async {
            called = true;
            return const Result<String>.success('unreachable');
          });

      expect(called, isFalse);
      expect(chained.isFailure, isTrue);
    });

    test('getOrElse falls back only for failures', () {
      expect(const Result<int>.success(7).getOrElse(0), 7);
      expect(const Result<int>.failure(UnknownFailure()).getOrElse(0), 0);
    });
  });

  group('Failure.isRetryable', () {
    test('is true for transient conditions', () {
      expect(const NetworkFailure().isRetryable, isTrue);
      expect(const StorageFailure().isRetryable, isTrue);
      expect(const UnknownFailure().isRetryable, isTrue);
    });

    test('is false where retrying cannot help', () {
      expect(const PermissionFailure().isRetryable, isFalse);
      expect(const PdfPasswordFailure().isRetryable, isFalse);
      expect(const PremiumRequiredFailure().isRetryable, isFalse);
      expect(const ValidationFailure(message: 'x').isRetryable, isFalse);
      expect(const CancelledFailure().isRetryable, isFalse);
    });
  });

  group('guardAsync', () {
    test('wraps a returned value', () async {
      final Result<int> result = await guardAsync<int>(() async => 1);
      expect(result.valueOrNull, 1);
    });

    test('converts a throw into a mapped failure', () async {
      final Result<int> result = await guardAsync<int>(
        () async => throw const FormatException('bad'),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
    });

    test('passes an existing Failure through without re-wrapping', () async {
      const Failure original = PdfPasswordFailure();
      final Result<int> result = await guardAsync<int>(
        () async => throw original,
      );
      expect(result.failureOrNull, same(original));
    });
  });
}
