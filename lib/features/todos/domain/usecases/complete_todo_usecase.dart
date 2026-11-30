import 'package:equatable/equatable.dart';

import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/todo_entity.dart';
import '../repositories/todo_repository.dart';

class CompleteTodoParams extends Equatable {
  const CompleteTodoParams({required this.id, required this.isCompleted});

  final String id;
  final bool isCompleted;

  @override
  List<Object?> get props => [id, isCompleted];
}

/// Marks a todo as completed, or as pending again.
class CompleteTodoUseCase implements UseCase<TodoEntity, CompleteTodoParams> {
  const CompleteTodoUseCase(this._repository);

  final TodoRepository _repository;

  @override
  Future<Result<TodoEntity>> call(CompleteTodoParams params) =>
      _repository.setCompleted(params.id, isCompleted: params.isCompleted);
}
