import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:todo_app/core/errors/failures.dart';
import 'package:todo_app/core/utils/result.dart';
import 'package:todo_app/features/todos/domain/entities/todo_input.dart';
import 'package:todo_app/features/todos/domain/usecases/create_todo_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/update_todo_usecase.dart';
import 'package:todo_app/features/todos/presentation/bloc/todo_form_bloc.dart';

import '../../../../helpers/fixtures.dart';

class MockCreateTodo extends Mock implements CreateTodoUseCase {}

class MockUpdateTodo extends Mock implements UpdateTodoUseCase {}

void main() {
  late MockCreateTodo createTodo;
  late MockUpdateTodo updateTodo;

  const input = TodoInput(title: 'Plan trip');
  final saved = buildTodo(title: 'Plan trip');

  setUpAll(() {
    registerFallbackValue(input);
    registerFallbackValue(const UpdateTodoParams(id: '', input: input));
  });

  setUp(() {
    createTodo = MockCreateTodo();
    updateTodo = MockUpdateTodo();
  });

  TodoFormBloc buildBloc() =>
      TodoFormBloc(createTodo: createTodo, updateTodo: updateTodo);

  test('initial state is TodoFormStatus.initial', () {
    expect(buildBloc().state, const TodoFormState());
  });

  blocTest<TodoFormBloc, TodoFormState>(
    'successful task creation emits submitting then success with the todo',
    setUp: () =>
        when(() => createTodo(any())).thenAnswer((_) async => Ok(saved)),
    build: buildBloc,
    act: (bloc) => bloc.add(const CreateTodoRequested(input)),
    expect: () => [
      const TodoFormState(status: TodoFormStatus.submitting),
      TodoFormState(status: TodoFormStatus.success, savedTodo: saved),
    ],
  );

  blocTest<TodoFormBloc, TodoFormState>(
    'failed task creation emits submitting then failure with a message',
    setUp: () => when(() => createTodo(any())).thenAnswer(
      (_) async => const Err(ValidationFailure('Title is required.')),
    ),
    build: buildBloc,
    act: (bloc) => bloc.add(const CreateTodoRequested(input)),
    expect: () => [
      const TodoFormState(status: TodoFormStatus.submitting),
      const TodoFormState(
        status: TodoFormStatus.failure,
        errorMessage: 'Title is required.',
      ),
    ],
  );

  blocTest<TodoFormBloc, TodoFormState>(
    'UpdateTodoRequested calls the update use case with id and input',
    setUp: () =>
        when(() => updateTodo(any())).thenAnswer((_) async => Ok(saved)),
    build: buildBloc,
    act: (bloc) => bloc.add(const UpdateTodoRequested(id: '1', input: input)),
    verify: (_) => verify(
      () => updateTodo(const UpdateTodoParams(id: '1', input: input)),
    ).called(1),
  );
}
