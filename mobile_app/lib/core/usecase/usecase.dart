import '../utils/result.dart';

/// Base class for all use cases: one public operation per class.
abstract class UseCase<T, Params> {
  const UseCase();
  Future<Result<T>> call(Params params);
}

/// Use for use cases without parameters.
class NoParams {
  const NoParams();
}
