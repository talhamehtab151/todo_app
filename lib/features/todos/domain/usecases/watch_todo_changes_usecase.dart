import '../repositories/todo_repository.dart';

/// Realtime: a stream that fires whenever the user's todos change remotely.
class WatchTodoChangesUseCase {
  const WatchTodoChangesUseCase(this._repository);

  final TodoRepository _repository;

  Stream<void> call() => _repository.watchChanges();
}
