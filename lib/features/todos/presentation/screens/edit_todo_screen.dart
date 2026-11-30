import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_x.dart';
import '../../../../core/widgets/responsive_center.dart';
import '../../../../injection_container.dart';
import '../../domain/entities/todo_entity.dart';
import '../bloc/todo_bloc.dart';
import '../bloc/todo_form_bloc.dart';
import '../widgets/todo_form.dart';

class EditTodoScreen extends StatelessWidget {
  const EditTodoScreen({super.key, required this.todo});

  final TodoEntity todo;

  static Route<void> route(TodoEntity todo) => MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => EditTodoScreen(todo: todo),
  );

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<TodoFormBloc>(),
      child: BlocConsumer<TodoFormBloc, TodoFormState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          switch (state.status) {
            case TodoFormStatus.success:
              context.read<TodoBloc>().add(TodoSaved(state.savedTodo!));
              context.showSnack('Changes saved');
              Navigator.of(context).pop();
            case TodoFormStatus.failure:
              context.showSnack(state.errorMessage!, isError: true);
            case TodoFormStatus.initial || TodoFormStatus.submitting:
              break;
          }
        },
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(title: const Text('Edit task')),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ResponsiveCenter(
                maxWidth: 600,
                child: TodoForm(
                  initial: todo,
                  submitLabel: 'Save changes',
                  isSubmitting: state.isSubmitting,
                  onSubmit: (input) => context.read<TodoFormBloc>().add(
                    UpdateTodoRequested(id: todo.id, input: input),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
