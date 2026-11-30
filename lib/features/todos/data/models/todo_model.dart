import '../../domain/entities/todo_entity.dart';
import '../../domain/entities/todo_enums.dart';
import '../../domain/entities/todo_input.dart';

/// Converts between a `todos` table row (JSON, snake_case, UTC) and the
/// domain [TodoEntity] (camelCase, local time).
class TodoModel extends TodoEntity {
  const TodoModel({
    required super.id,
    required super.userId,
    required super.title,
    required super.category,
    required super.priority,
    required super.isCompleted,
    required super.createdAt,
    required super.updatedAt,
    super.description,
    super.dueDate,
    super.hasDueTime,
  });

  /// Columns we read. Selecting explicit columns (not `*`) keeps payloads
  /// small and makes schema changes safer.
  static const String columns =
      'id, user_id, title, description, category, priority, is_completed, '
      'due_date, has_due_time, created_at, updated_at';

  factory TodoModel.fromJson(Map<String, dynamic> json) {
    return TodoModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      category: TodoCategory.fromValue(json['category'] as String?),
      priority: TodoPriority.fromValue(json['priority'] as String?),
      isCompleted: (json['is_completed'] as bool?) ?? false,
      dueDate: _parseDate(json['due_date']),
      hasDueTime: (json['has_due_time'] as bool?) ?? false,
      createdAt: _parseDate(json['created_at'])!,
      updatedAt: _parseDate(json['updated_at'])!,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    ...inputToJson(
      TodoInput(
        title: title,
        description: description,
        category: category,
        priority: priority,
        dueDate: dueDate,
        hasDueTime: hasDueTime,
      ),
    ),
    'is_completed': isCompleted,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  /// Payload for INSERT/UPDATE. Note: no user_id. The database fills it in
  /// from the JWT (default auth.uid()), and RLS checks it.
  static Map<String, dynamic> inputToJson(TodoInput input) => {
    'title': input.title,
    'description': input.description,
    'category': input.category.value,
    'priority': input.priority.value,
    'due_date': input.dueDate?.toUtc().toIso8601String(),
    'has_due_time': input.dueDate != null && input.hasDueTime,
  };

  static DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toLocal();
}
