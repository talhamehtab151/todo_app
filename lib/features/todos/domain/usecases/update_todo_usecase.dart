import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/todo_entity.dart';
import '../entities/todo_input.dart';
import '../repositories/todo_repository.dart';

class UpdateTodoParams extends Equatable {
  const UpdateTodoParams({required this.id, required this.input});

  final String id;
  final TodoInput input;

  @override
  List<Object?> get props => [id, input];
}

/// Validates the input, then saves changes to an existing todo.
class UpdateTodoUseCase implements UseCase<TodoEntity, UpdateTodoParams> {
  const UpdateTodoUseCase(this._repository);

  final TodoRepository _repository;

  @override
  Future<Result<TodoEntity>> call(UpdateTodoParams params) async {
    final error = params.input.validate();
    if (error != null) return Err(ValidationFailure(error));
    return _repository.updateTodo(params.id, params.input.normalized());
  }
}
