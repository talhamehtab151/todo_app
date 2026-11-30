import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_x.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/todo_entity.dart';
import '../bloc/todo_bloc.dart';
import '../screens/todo_details_screen.dart';
import 'due_date_label.dart';
import 'todo_styles.dart';

/// One task row: checkbox, title, tags, due date. Swipe left to delete.
class TodoTile extends StatelessWidget {
  const TodoTile({super.key, required this.todo});

  final TodoEntity todo;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Dismissible(
      key: ValueKey('dismiss-${todo.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: colors.onErrorContainer,
        ),
      ),
      confirmDismiss: (_) => showConfirmDialog(
        context,
        title: 'Delete task?',
        message: '"${todo.title}" will be permanently deleted.',
        confirmLabel: 'Delete',
        isDestructive: true,
      ),
      onDismissed: (_) =>
          context.read<TodoBloc>().add(DeleteTodoRequested(todo)),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () =>
              Navigator.of(context).push(TodoDetailsScreen.route(todo.id)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
            child: Row(
              children: [
                Checkbox(
                  value: todo.isCompleted,
                  shape: const CircleBorder(),
                  onChanged: (value) => context.read<TodoBloc>().add(
                    CompleteTodoRequested(todo, isCompleted: value ?? false),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: context.textTheme.titleSmall!.copyWith(
                          decoration: todo.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: todo.isCompleted
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                        ),
                        child: Text(
                          todo.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (todo.description != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          todo.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TagChip(
                            label: todo.category.label,
                            color: todo.category.color,
                            icon: todo.category.icon,
                          ),
                          TagChip(
                            label: todo.priority.label,
                            color: todo.priority.color,
                            icon: todo.priority.icon,
                          ),
                          DueDateLabel(todo: todo),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A list of [TodoTile]s with spacing, for use inside scroll views.
class TodoTileList extends StatelessWidget {
  const TodoTileList({super.key, required this.todos});

  final List<TodoEntity> todos;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final todo in todos)
          Padding(
            key: ValueKey(todo.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: TodoTile(todo: todo),
          ),
      ],
    );
  }
}
