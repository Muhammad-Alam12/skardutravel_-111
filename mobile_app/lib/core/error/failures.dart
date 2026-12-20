/// Failures returned from repositories to the presentation layer.
sealed class Failure {
  final String message;
  const Failure(this.message);

  @override
  String toString() => message;
}

class ServerFailure extends Failure {
  final int? statusCode;
  const ServerFailure(super.message, {this.statusCode});
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'You are offline. Check your connection.']);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'No offline data available']);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}
