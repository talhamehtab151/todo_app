/// Predefined task categories.
///
/// [value] is what is stored in the database. To add custom categories later,
/// this enum would become a `Category` entity loaded from a categories table.
enum TodoCategory {
  personal('personal', 'Personal'),
  work('work', 'Work'),
  shopping('shopping', 'Shopping'),
  study('study', 'Study'),
  health('health', 'Health'),
  other('other', 'Other');

  const TodoCategory(this.value, this.label);

  final String value;
  final String label;

  static TodoCategory fromValue(String? value) => TodoCategory.values
      .firstWhere((c) => c.value == value, orElse: () => TodoCategory.other);
}

enum TodoPriority {
  low('low', 'Low'),
  medium('medium', 'Medium'),
  high('high', 'High');

  const TodoPriority(this.value, this.label);

  final String value;
  final String label;

  static TodoPriority fromValue(String? value) => TodoPriority.values
      .firstWhere((p) => p.value == value, orElse: () => TodoPriority.medium);
}
