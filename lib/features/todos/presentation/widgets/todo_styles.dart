import 'package:flutter/material.dart';

import '../../domain/entities/todo_enums.dart';

/// Icons and colours for categories. Lives in presentation so the domain
/// enum stays free of Flutter.
extension TodoCategoryStyle on TodoCategory {
  IconData get icon => switch (this) {
    TodoCategory.personal => Icons.person_rounded,
    TodoCategory.work => Icons.work_rounded,
    TodoCategory.shopping => Icons.shopping_cart_rounded,
    TodoCategory.study => Icons.school_rounded,
    TodoCategory.health => Icons.favorite_rounded,
    TodoCategory.other => Icons.category_rounded,
  };

  Color get color => switch (this) {
    TodoCategory.personal => const Color(0xFF6366F1),
    TodoCategory.work => const Color(0xFF0EA5E9),
    TodoCategory.shopping => const Color(0xFFF59E0B),
    TodoCategory.study => const Color(0xFF8B5CF6),
    TodoCategory.health => const Color(0xFFEF4444),
    TodoCategory.other => const Color(0xFF64748B),
  };
}

extension TodoPriorityStyle on TodoPriority {
  Color get color => switch (this) {
    TodoPriority.low => const Color(0xFF10B981),
    TodoPriority.medium => const Color(0xFFF59E0B),
    TodoPriority.high => const Color(0xFFEF4444),
  };

  IconData get icon => switch (this) {
    TodoPriority.low => Icons.keyboard_arrow_down_rounded,
    TodoPriority.medium => Icons.drag_handle_rounded,
    TodoPriority.high => Icons.keyboard_double_arrow_up_rounded,
  };
}

/// Small rounded label, e.g. a category or priority.
class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
