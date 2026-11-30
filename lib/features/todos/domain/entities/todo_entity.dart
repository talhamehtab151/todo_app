import 'package:equatable/equatable.dart';

import '../../../../core/extensions/date_time_x.dart';
import 'todo_enums.dart';

/// A task, as the business logic sees it. Pure Dart: no JSON, no Supabase.
class TodoEntity extends Equatable {
  const TodoEntity({
    required this.id,
    required this.userId,
    required this.title,
    required this.category,
    required this.priority,
    required this.isCompleted,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.dueDate,
    this.hasDueTime = false,
  });

  final String id;
  final String userId;
  final String title;
  final String? description;
  final TodoCategory category;
  final TodoPriority priority;
  final bool isCompleted;

  /// Local date/time the task is due. When [hasDueTime] is false only the
  /// date part matters.
  final DateTime? dueDate;
  final bool hasDueTime;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The moment after which the task counts as late: the exact time if one
  /// was set, otherwise the end of the due day.
  DateTime? get deadline {
    final due = dueDate;
    if (due == null) return null;
    return hasDueTime ? due : due.startOfDay.add(const Duration(days: 1));
  }

  bool isOverdue(DateTime now) {
    final limit = deadline;
    return !isCompleted && limit != null && now.isAfter(limit);
  }

  bool isDueToday(DateTime now) {
    final due = dueDate;
    return due != null && due.isSameDay(now);
  }

  /// Not completed and due after today, within [days] days.
  bool isUpcoming(DateTime now, {int days = 7}) {
    final due = dueDate;
    if (due == null || isCompleted) return false;
    final tomorrow = now.startOfDay.add(const Duration(days: 1));
    final end = tomorrow.add(Duration(days: days));
    return !due.isBefore(tomorrow) && due.isBefore(end);
  }

  TodoEntity copyWith({
    String? title,
    String? description,
    TodoCategory? category,
    TodoPriority? priority,
    bool? isCompleted,
    DateTime? dueDate,
    bool? hasDueTime,
    DateTime? updatedAt,
    bool clearDescription = false,
    bool clearDueDate = false,
  }) {
    return TodoEntity(
      id: id,
      userId: userId,
      title: title ?? this.title,
      description: clearDescription ? null : description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      dueDate: clearDueDate ? null : dueDate ?? this.dueDate,
      hasDueTime: clearDueDate ? false : hasDueTime ?? this.hasDueTime,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    title,
    description,
    category,
    priority,
    isCompleted,
    dueDate,
    hasDueTime,
    createdAt,
    updatedAt,
  ];
}
