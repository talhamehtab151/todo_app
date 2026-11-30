import 'package:equatable/equatable.dart';

import '../utils/result.dart';

/// Contract for an asynchronous business operation.
///
/// Every use case does exactly one thing and is called like a function:
/// `await loginUser(LoginParams(...))`.
abstract interface class UseCase<T, Params> {
  Future<Result<T>> call(Params params);
}

/// For use cases that need no input.
final class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
