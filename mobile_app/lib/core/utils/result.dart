import '../error/exceptions.dart';
import '../error/failures.dart';

/// Minimal Either-style result type (no dartz needed).
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;

  T? get dataOrNull => switch (this) {
        Ok<T>(:final data) => data,
        Err<T>() => null,
      };

  Failure? get failureOrNull => switch (this) {
        Ok<T>() => null,
        Err<T>(:final failure) => failure,
      };

  R fold<R>(R Function(Failure failure) onErr, R Function(T data) onOk) {
    final self = this;
    if (self is Ok<T>) return onOk(self.data);
    return onErr((self as Err<T>).failure);
  }

  Result<R> map<R>(R Function(T data) transform) => switch (this) {
        Ok<T>(:final data) => Ok<R>(transform(data)),
        Err<T>(:final failure) => Err<R>(failure),
      };
}

final class Ok<T> extends Result<T> {
  final T data;
  const Ok(this.data);
}

final class Err<T> extends Result<T> {
  final Failure failure;
  const Err(this.failure);
}

/// Runs a data-layer call and converts thrown exceptions into [Failure]s.
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Ok<T>(await body());
  } on ServerException catch (e) {
    return Err<T>(ServerFailure(e.message, statusCode: e.statusCode));
  } on NetworkException catch (e) {
    return Err<T>(NetworkFailure(e.message));
  } on CacheException catch (e) {
    return Err<T>(CacheFailure(e.message));
  } catch (e) {
    return Err<T>(UnknownFailure(e.toString()));
  }
}
