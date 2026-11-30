import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/extensions/context_x.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/todos/domain/entities/todo_filter.dart';
import '../features/todos/presentation/bloc/todo_bloc.dart';
import '../features/todos/presentation/screens/categories_screen.dart';
import '../features/todos/presentation/screens/create_todo_screen.dart';
import '../features/todos/presentation/screens/dashboard_screen.dart';
import '../features/todos/presentation/screens/todo_list_screen.dart';

/// Main layout after login: bottom navigation on phones, a side rail on
/// tablets/desktop.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _destinations = [
    (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Home'),
    (Icons.checklist_outlined, Icons.checklist_rounded, 'Tasks'),
    (Icons.grid_view_outlined, Icons.grid_view_rounded, 'Categories'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  void _openTasks(TodoStatusFilter status) {
    final bloc = context.read<TodoBloc>();
    bloc.add(FilterTodosRequested(bloc.state.filter.copyWith(status: status)));
    setState(() => _index = 1);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onOpenTasks: _openTasks),
      const TodoListScreen(),
      const CategoriesScreen(),
      const ProfileScreen(),
    ];
    final showFab = _index <= 1;
    final fab = FloatingActionButton.extended(
      onPressed: () => Navigator.of(context).push(CreateTodoScreen.route()),
      icon: const Icon(Icons.add_rounded),
      label: const Text('New task'),
    );

    // Snackbars for list actions (deleted, failed to update, ...), shown
    // once here instead of in every screen.
    return BlocListener<TodoBloc, TodoState>(
      listenWhen: (previous, current) =>
          current.notice != null && previous.notice != current.notice,
      listener: (context, state) => context.showSnack(
        state.notice!.message,
        isError: state.notice!.isError,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          final body = IndexedStack(index: _index, children: pages);

          if (wide) {
            return Scaffold(
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: (i) => setState(() => _index = i),
                    labelType: NavigationRailLabelType.all,
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: showFab
                          ? FloatingActionButton(
                              tooltip: 'New task',
                              onPressed: () => Navigator.of(
                                context,
                              ).push(CreateTodoScreen.route()),
                              child: const Icon(Icons.add_rounded),
                            )
                          : const SizedBox(height: 56),
                    ),
                    destinations: [
                      for (final (icon, selected, label) in _destinations)
                        NavigationRailDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selected),
                          label: Text(label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              ),
            );
          }

          return Scaffold(
            body: body,
            floatingActionButton: showFab ? fab : null,
            bottomNavigationBar: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final (icon, selected, label) in _destinations)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: label,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
