import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/responsive_center.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/todo_filter.dart';
import '../bloc/todo_bloc.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/todo_tile.dart';

/// "All Tasks": search, status tabs, filter sheet and the task list.
class TodoListScreen extends StatefulWidget {
  const TodoListScreen({super.key});

  @override
  State<TodoListScreen> createState() => _TodoListScreenState();
}

class _TodoListScreenState extends State<TodoListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<TodoBloc>().state.filter.query;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilters(TodoFilter current) async {
    final bloc = context.read<TodoBloc>();
    final updated = await showTodoFilterSheet(context, current);
    if (updated != null) bloc.add(FilterTodosRequested(updated));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All tasks')),
      body: BlocBuilder<TodoBloc, TodoState>(
        builder: (context, state) {
          final filter = state.filter;
          final extraFilters =
              (filter.category != null ? 1 : 0) +
              (filter.priority != null ? 1 : 0);

          return ResponsiveCenter(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: SearchBar(
                          controller: _searchController,
                          hintText: 'Search title or description',
                          leading: const Icon(Icons.search_rounded),
                          elevation: const WidgetStatePropertyAll(0),
                          padding: const WidgetStatePropertyAll(
                            EdgeInsets.symmetric(horizontal: 16),
                          ),
                          trailing: [
                            if (filter.hasQuery)
                              IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  context.read<TodoBloc>().add(
                                    const SearchTodosRequested(''),
                                  );
                                },
                              ),
                          ],
                          onChanged: (query) => context.read<TodoBloc>().add(
                            SearchTodosRequested(query),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Badge(
                        isLabelVisible: extraFilters > 0,
                        label: Text('$extraFilters'),
                        child: IconButton.filledTonal(
                          tooltip: 'Filter & sort',
                          icon: const Icon(Icons.tune_rounded),
                          onPressed: () => _openFilters(filter),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final status in TodoStatusFilter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(status.label),
                            selected: filter.status == status,
                            showCheckmark: false,
                            onSelected: (_) => context.read<TodoBloc>().add(
                              FilterTodosRequested(
                                filter.copyWith(status: status),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(child: _buildBody(context, state)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, TodoState state) {
    switch (state.status) {
      case TodoListStatus.initial || TodoListStatus.loading:
        return const LoadingView(message: 'Loading your tasks...');
      case TodoListStatus.failure:
        return ErrorView(
          message: state.errorMessage ?? 'Could not load tasks.',
          onRetry: () =>
              context.read<TodoBloc>().add(const LoadTodosRequested()),
        );
      case TodoListStatus.success:
        if (state.isEmpty) {
          return const EmptyStateView(
            icon: Icons.checklist_rounded,
            title: 'No tasks yet',
            message: 'Tap "New task" to create your first one.',
          );
        }
        if (state.visibleTodos.isEmpty) {
          return const EmptyStateView(
            icon: Icons.filter_alt_off_rounded,
            title: 'No matching tasks',
            message: 'Try a different search or filter.',
          );
        }
        return RefreshIndicator(
          onRefresh: () {
            final completer = Completer<void>();
            context.read<TodoBloc>().add(
              RefreshTodosRequested(completer: completer),
            );
            return completer.future;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [TodoTileList(todos: state.visibleTodos)],
          ),
        );
    }
  }
}
