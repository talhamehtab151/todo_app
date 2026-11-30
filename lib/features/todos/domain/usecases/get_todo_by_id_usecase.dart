import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

class GetTodoByIdUseCase implements UseCase<TodoEntity, String> {
  const GetTodoByIdUseCase(this._repository);

  final TodoRepository _repository;

  @override
  Future<Result<TodoEntity>> call(String id) => _repository.getTodoById(id);
}
