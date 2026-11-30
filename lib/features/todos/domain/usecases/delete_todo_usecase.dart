import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/todo_repository.dart';

class DeleteTodoUseCase implements UseCase<void, String> {
  const DeleteTodoUseCase(this._repository);

  final TodoRepository _repository;

  @override
  Future<Result<void>> call(String id) => _repository.deleteTodo(id);
}
