import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_x.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/responsive_center.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/todo_entity.dart';
import '../bloc/todo_bloc.dart';
import '../widgets/due_date_label.dart';
import '../widgets/todo_styles.dart';
import 'edit_todo_screen.dart';

/// Shows one task. It reads the task from TodoBloc by id, so it updates live
/// when the task is edited here, on another screen, or on another device.
class TodoDetailsScreen extends StatelessWidget {
  const TodoDetailsScreen({super.key, required this.todoId});

  final String todoId;

  static Route<void> route(String todoId) =>
      MaterialPageRoute(builder: (_) => TodoDetailsScreen(todoId: todoId));

  Future<void> _delete(BuildContext context, TodoEntity todo) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete task?',
      message: '"${todo.title}" will be permanently deleted.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    context.read<TodoBloc>().add(DeleteTodoRequested(todo));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final todo = context.select<TodoBloc, TodoEntity?>(
      (bloc) => bloc.state.findById(todoId),
    );

    if (todo == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyStateView(
          icon: Icons.search_off_rounded,
          title: 'Task not found',
          message: 'It may have been deleted on another device.',
        ),
      );
    }

    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task details'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                Navigator.of(context).push(EditTodoScreen.route(todo)),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, todo),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ResponsiveCenter(
          maxWidth: 600,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  TagChip(
                    label: todo.category.label,
                    color: todo.category.color,
                    icon: todo.category.icon,
                  ),
                  TagChip(
                    label: '${todo.priority.label} priority',
                    color: todo.priority.color,
                    icon: todo.priority.icon,
                  ),
                  if (todo.isOverdue(DateTime.now()))
                    TagChip(
                      label: 'Overdue',
                      color: colors.error,
                      icon: Icons.warning_amber_rounded,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                todo.title,
                style: context.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  decoration: todo.isCompleted
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                todo.description ?? 'No description',
                style: context.textTheme.bodyLarge?.copyWith(
                  color: todo.description == null
                      ? colors.onSurfaceVariant
                      : null,
                ),
              ),
              const SizedBox(height: 24),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.event_rounded),
                      title: const Text('Due'),
                      subtitle: Text(DueDateLabel.describe(context, todo)),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.add_circle_outline_rounded),
                      title: const Text('Created'),
                      subtitle: Text(
                        '${context.formatDate(todo.createdAt)}, '
                        '${context.formatTime(todo.createdAt)}',
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.update_rounded),
                      title: const Text('Last updated'),
                      subtitle: Text(
                        '${context.formatDate(todo.updatedAt)}, '
                        '${context.formatTime(todo.updatedAt)}',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: todo.isCompleted
                    ? OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: () => context.read<TodoBloc>().add(
                          CompleteTodoRequested(todo, isCompleted: false),
                        ),
                        icon: const Icon(Icons.undo_rounded),
                        label: const Text('Mark as pending'),
                      )
                    : FilledButton.icon(
                        onPressed: () => context.read<TodoBloc>().add(
                          CompleteTodoRequested(todo, isCompleted: true),
                        ),
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: const Text('Mark as completed'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
