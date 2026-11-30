import 'package:equatable/equatable.dart';

import 'todo_enums.dart';

/// The user-editable fields of a todo, used to create or update one.
/// (id, owner and timestamps are set by the database.)
class TodoInput extends Equatable {
  const TodoInput({
    required this.title,
    this.description,
    this.category = TodoCategory.personal,
    this.priority = TodoPriority.medium,
    this.dueDate,
    this.hasDueTime = false,
  });

  static const int maxTitleLength = 200;
  static const int maxDescriptionLength = 2000;

  final String title;
  final String? description;
  final TodoCategory category;
  final TodoPriority priority;
  final DateTime? dueDate;
  final bool hasDueTime;

  /// Trims text and turns an empty description into null.
  TodoInput normalized() {
    final trimmedDescription = description?.trim();
    return TodoInput(
      title: title.trim(),
      description: (trimmedDescription == null || trimmedDescription.isEmpty)
          ? null
          : trimmedDescription,
      category: category,
      priority: priority,
      dueDate: dueDate,
      hasDueTime: dueDate != null && hasDueTime,
    );
  }

  /// Business rules. Returns an error message, or null when valid.
  /// These mirror the database CHECK constraints, so users get a friendly
  /// message before the request is even sent.
  String? validate() {
    final value = normalized();
    if (value.title.isEmpty) return 'Title is required.';
    if (value.title.length > maxTitleLength) {
      return 'Title must be $maxTitleLength characters or fewer.';
    }
    if ((value.description?.length ?? 0) > maxDescriptionLength) {
      return 'Description must be $maxDescriptionLength characters or fewer.';
    }
    return null;
  }

  @override
  List<Object?> get props => [
    title,
    description,
    category,
    priority,
    dueDate,
    hasDueTime,
  ];
}
