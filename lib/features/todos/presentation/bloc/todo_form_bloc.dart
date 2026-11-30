import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/result.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/entities/todo_input.dart';
import '../../domain/usecases/create_todo_usecase.dart';
import '../../domain/usecases/update_todo_usecase.dart';

// ----------------------------------------------------------------- Events ---

sealed class TodoFormEvent extends Equatable {
  const TodoFormEvent();
}

final class CreateTodoRequested extends TodoFormEvent {
  const CreateTodoRequested(this.input);

  final TodoInput input;

  @override
  List<Object?> get props => [input];
}

final class UpdateTodoRequested extends TodoFormEvent {
  const UpdateTodoRequested({required this.id, required this.input});

  final String id;
  final TodoInput input;

  @override
  List<Object?> get props => [id, input];
}

// ------------------------------------------------------------------ State ---

enum TodoFormStatus { initial, submitting, success, failure }

class TodoFormState extends Equatable {
  const TodoFormState({
    this.status = TodoFormStatus.initial,
    this.savedTodo,
    this.errorMessage,
  });

  final TodoFormStatus status;
  final TodoEntity? savedTodo;
  final String? errorMessage;

  bool get isSubmitting => status == TodoFormStatus.submitting;

  @override
  List<Object?> get props => [status, savedTodo, errorMessage];
}

// ------------------------------------------------------------------- Bloc ---

/// Saves the Create / Edit todo form. One instance per form screen.
class TodoFormBloc extends Bloc<TodoFormEvent, TodoFormState> {
  TodoFormBloc({required this._createTodo, required this._updateTodo})
    : super(const TodoFormState()) {
    on<CreateTodoRequested>(
      (event, emit) => _submit(emit, () => _createTodo(event.input)),
    );
    on<UpdateTodoRequested>(
      (event, emit) => _submit(
        emit,
        () => _updateTodo(UpdateTodoParams(id: event.id, input: event.input)),
      ),
    );
  }

  final CreateTodoUseCase _createTodo;
  final UpdateTodoUseCase _updateTodo;

  Future<void> _submit(
    Emitter<TodoFormState> emit,
    Future<Result<TodoEntity>> Function() save,
  ) async {
    if (state.isSubmitting) return;
    emit(const TodoFormState(status: TodoFormStatus.submitting));
    final result = await save();
    emit(
      result.fold(
        (failure) => TodoFormState(
          status: TodoFormStatus.failure,
          errorMessage: failure.message,
        ),
        (todo) =>
            TodoFormState(status: TodoFormStatus.success, savedTodo: todo),
      ),
    );
  }
}
