import 'dart:async';

import 'failure.dart';

/// A total, exhaustive alternative to try/catch at layer boundaries.
///
/// Repositories return `Result<T>`; controllers pattern-match on it. Because
/// [Result] is `sealed`, the compiler refuses to let a caller forget the error
/// branch — which is the whole point of using it instead of throwing.
sealed class Result<T> {
  const Result();

  const factory Result.success(T value) = Success<T>;

  const factory Result.failure(Failure failure) = FailureResult<T>;

  bool get isSuccess => this is Success<T>;

  bool get isFailure => this is FailureResult<T>;

  /// The value, or `null` when this is a failure.
  T? get valueOrNull => switch (this) {
    Success<T>(:final T value) => value,
    FailureResult<T>() => null,
  };

  /// The failure, or `null` when this is a success.
  Failure? get failureOrNull => switch (this) {
    Success<T>() => null,
    FailureResult<T>(:final Failure failure) => failure,
  };

  /// Collapses both branches into a single value.
  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(Failure failure) onFailure,
  }) => switch (this) {
    Success<T>(:final T value) => onSuccess(value),
    FailureResult<T>(:final Failure failure) => onFailure(failure),
  };

  /// Transforms the success value, leaving a failure untouched.
  Result<R> map<R>(R Function(T value) transform) => switch (this) {
    Success<T>(:final T value) => Result<R>.success(transform(value)),
    FailureResult<T>(:final Failure failure) => Result<R>.failure(failure),
  };

  /// Chains another fallible operation.
  Future<Result<R>> flatMap<R>(
    FutureOr<Result<R>> Function(T value) transform,
  ) async => switch (this) {
    Success<T>(:final T value) => await transform(value),
    FailureResult<T>(:final Failure failure) => Result<R>.failure(failure),
  };

  /// The value, or [fallback] when this is a failure.
  T getOrElse(T fallback) => valueOrNull ?? fallback;
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;

  @override
  String toString() => 'Success($value)';
}

final class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);

  final Failure failure;

  @override
  String toString() => 'FailureResult($failure)';
}

/// Convenience for the very common `Result<void>`.
typedef VoidResult = Result<void>;
