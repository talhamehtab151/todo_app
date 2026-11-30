import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/todo_entity.dart';
import '../entities/todo_input.dart';
import '../repositories/todo_repository.dart';

/// Validates the input, then saves a new todo.
class CreateTodoUseCase implements UseCase<TodoEntity, TodoInput> {
  const CreateTodoUseCase(this._repository);

  final TodoRepository _repository;

  @override
  Future<Result<TodoEntity>> call(TodoInput input) async {
    final error = input.validate();
    if (error != null) return Err(ValidationFailure(error));
    return _repository.createTodo(input.normalized());
  }
}
