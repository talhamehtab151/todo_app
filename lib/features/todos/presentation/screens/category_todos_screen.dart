import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/responsive_center.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../injection_container.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/entities/todo_enums.dart';
import '../../domain/entities/todo_filter.dart';
import '../../domain/usecases/filter_todos_usecase.dart';
import '../bloc/todo_bloc.dart';
import '../widgets/todo_styles.dart';
import '../widgets/todo_tile.dart';
import 'create_todo_screen.dart';

/// Tasks of one category. Uses its own filter so the "All tasks" tab's
/// filters are left untouched.
class CategoryTodosScreen extends StatelessWidget {
  const CategoryTodosScreen({super.key, required this.category});

  final TodoCategory category;

  static Route<void> route(TodoCategory category) => MaterialPageRoute(
    builder: (_) => CategoryTodosScreen(category: category),
  );

  @override
  Widget build(BuildContext context) {
    final allTodos = context.select<TodoBloc, List<TodoEntity>>(
      (bloc) => bloc.state.todos,
    );
    final todos = sl<FilterTodosUseCase>()(
      allTodos,
      TodoFilter(category: category, sort: TodoSort.dueDate),
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(category.icon, color: category.color),
            const SizedBox(width: 10),
            Text(category.label),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New task',
        onPressed: () => Navigator.of(context).push(CreateTodoScreen.route()),
        child: const Icon(Icons.add_rounded),
      ),
      body: todos.isEmpty
          ? EmptyStateView(
              icon: category.icon,
              title: 'No ${category.label.toLowerCase()} tasks',
              message: 'Tasks you add to this category will show up here.',
            )
          : ResponsiveCenter(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [TodoTileList(todos: todos)],
              ),
            ),
    );
  }
}
