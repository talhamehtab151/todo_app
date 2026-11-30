import '../errors/failures.dart';

/// The outcome of an operation that can fail: either [Ok] with a value or
/// [Err] with a [Failure].
///
/// Use cases and repositories return `Result` instead of throwing, so callers
/// are forced (by the compiler) to handle the error case.
///
/// ```dart
/// switch (await getTodos()) {
///   case Ok(:final value): ...
///   case Err(:final failure): ...
/// }
/// ```
sealed class Result<T> {
  const Result();

  R fold<R>(R Function(Failure failure) onErr, R Function(T value) onOk) {
    return switch (this) {
      Ok<T>(:final value) => onOk(value),
      Err<T>(:final failure) => onErr(failure),
    };
  }

  bool get isOk => this is Ok<T>;
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
