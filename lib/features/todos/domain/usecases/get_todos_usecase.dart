import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

class GetTodosUseCase implements UseCase<List<TodoEntity>, NoParams> {
  const GetTodosUseCase(this._repository);

  final TodoRepository _repository;

  @override
  Future<Result<List<TodoEntity>>> call(NoParams params) =>
      _repository.getTodos();
}
