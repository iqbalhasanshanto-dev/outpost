/// Typed error handling and `Result` monad for Outpost repositories and services.
///
/// Per `rules.md`, repositories and services return `Result<T, Failure>` instead
/// of throwing exceptions across architectural layers.
library;

/// Base sealed class representing a typed failure across the Outpost app.
sealed class Failure {
  /// Creates a [Failure] with a human-readable [message] and optional debug details.
  const Failure({
    required this.message,
    this.cause,
    this.stackTrace,
  });

  /// User-safe or developer-readable description of what went wrong.
  final String message;

  /// Underlying exception or error object for debug logging only.
  final Object? cause;

  /// Optional stack trace captured at the failure boundary.
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType(message: $message)';
}

/// Failure originating from local SQLite / Drift database operations.
final class DatabaseFailure extends Failure {
  /// Creates a [DatabaseFailure].
  const DatabaseFailure({
    required super.message,
    super.cause,
    super.stackTrace,
  });
}

/// Failure originating from network requests or sync connectivity issues.
final class NetworkFailure extends Failure {
  /// Creates a [NetworkFailure] with an optional HTTP [statusCode].
  const NetworkFailure({
    required super.message,
    this.statusCode,
    super.cause,
    super.stackTrace,
  });

  /// HTTP status code if the failure came from a server response.
  final int? statusCode;
}

/// Failure originating from invalid or missing input at a repository/screen boundary.
final class ValidationFailure extends Failure {
  /// Creates a [ValidationFailure] with an optional offending [field] name.
  const ValidationFailure({
    required super.message,
    this.field,
    super.cause,
    super.stackTrace,
  });

  /// Name of the field or parameter that failed validation.
  final String? field;
}

/// Fallback failure for unexpected errors that do not match a specific category.
final class UnknownFailure extends Failure {
  /// Creates an [UnknownFailure].
  const UnknownFailure({
    required super.message,
    super.cause,
    super.stackTrace,
  });
}

/// Discriminated union representing either a [Success] value of type [T]
/// or an [Err] containing a typed [Failure] of type [F].
sealed class Result<T, F extends Failure> {
  const Result();

  /// Creates a successful [Result] wrapping [value].
  const factory Result.success(T value) = Success<T, F>;

  /// Creates a failed [Result] wrapping [failure].
  const factory Result.failure(F failure) = Err<T, F>;

  /// Returns `true` if this result is a [Success].
  bool get isSuccess => this is Success<T, F>;

  /// Returns `true` if this result is an [Err].
  bool get isFailure => this is Err<T, F>;

  /// Returns the wrapped value if [Success], or `null` otherwise.
  T? get valueOrNull => switch (this) {
        Success<T, F>(:final value) => value,
        Err<T, F>() => null,
      };

  /// Returns the wrapped failure if [Err], or `null` otherwise.
  F? get failureOrNull => switch (this) {
        Success<T, F>() => null,
        Err<T, F>(:final failure) => failure,
      };

  /// Pattern-matches on the result, invoking [onSuccess] or [onFailure].
  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(F failure) onFailure,
  }) {
    return switch (this) {
      Success<T, F>(:final value) => onSuccess(value),
      Err<T, F>(:final failure) => onFailure(failure),
    };
  }

  /// Transforms the [Success] value using [transform], leaving [Err] untouched.
  Result<R, F> map<R>(R Function(T value) transform) {
    return switch (this) {
      Success<T, F>(:final value) => Result<R, F>.success(transform(value)),
      Err<T, F>(:final failure) => Result<R, F>.failure(failure),
    };
  }
}

/// Successful outcome of an operation holding [value].
final class Success<T, F extends Failure> extends Result<T, F> {
  /// Creates a [Success] result.
  const Success(this.value);

  /// The returned value.
  final T value;
}

/// Failed outcome of an operation holding [failure].
final class Err<T, F extends Failure> extends Result<T, F> {
  /// Creates an [Err] result.
  const Err(this.failure);

  /// The typed failure describing why the operation did not succeed.
  final F failure;
}
