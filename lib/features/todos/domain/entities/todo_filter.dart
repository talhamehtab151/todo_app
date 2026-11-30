import 'package:equatable/equatable.dart';

import 'todo_enums.dart';

enum TodoStatusFilter {
  all('All'),
  pending('Pending'),
  completed('Completed'),
  overdue('Overdue');

  const TodoStatusFilter(this.label);

  final String label;
}

enum TodoSort {
  newest('Newest first'),
  oldest('Oldest first'),
  dueDate('Due date');

  const TodoSort(this.label);

  final String label;
}

/// Everything that decides which todos are visible and in what order.
class TodoFilter extends Equatable {
  const TodoFilter({
    this.query = '',
    this.category,
    this.priority,
    this.status = TodoStatusFilter.all,
    this.sort = TodoSort.newest,
  });

  final String query;

  /// null = all categories.
  final TodoCategory? category;

  /// null = all priorities.
  final TodoPriority? priority;
  final TodoStatusFilter status;
  final TodoSort sort;

  /// Number of filters applied besides search and sort (for a badge).
  int get activeFilterCount =>
      (category != null ? 1 : 0) +
      (priority != null ? 1 : 0) +
      (status != TodoStatusFilter.all ? 1 : 0);

  bool get hasQuery => query.trim().isNotEmpty;

  TodoFilter copyWith({
    String? query,
    TodoCategory? category,
    TodoPriority? priority,
    TodoStatusFilter? status,
    TodoSort? sort,
    bool clearCategory = false,
    bool clearPriority = false,
  }) {
    return TodoFilter(
      query: query ?? this.query,
      category: clearCategory ? null : category ?? this.category,
      priority: clearPriority ? null : priority ?? this.priority,
      status: status ?? this.status,
      sort: sort ?? this.sort,
    );
  }

  @override
  List<Object?> get props => [query, category, priority, status, sort];
}
