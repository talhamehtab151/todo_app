import 'package:flutter/material.dart';

import '../../../../core/extensions/context_x.dart';
import '../../domain/entities/todo_enums.dart';
import '../../domain/entities/todo_filter.dart';
import 'todo_styles.dart';

/// Bottom sheet to pick category, priority and sort order.
/// Returns the new filter, or null if dismissed.
Future<TodoFilter?> showTodoFilterSheet(
  BuildContext context,
  TodoFilter current,
) {
  return showModalBottomSheet<TodoFilter>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _FilterSheet(initial: current),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final TodoFilter initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late TodoFilter _filter = widget.initial;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filter & sort', style: context.textTheme.titleLarge),
            const SizedBox(height: 20),
            _label(context, 'Category'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _filter.category == null,
                  onSelected: (_) => setState(
                    () => _filter = _filter.copyWith(clearCategory: true),
                  ),
                ),
                for (final category in TodoCategory.values)
                  ChoiceChip(
                    avatar: Icon(
                      category.icon,
                      size: 18,
                      color: category.color,
                    ),
                    label: Text(category.label),
                    selected: _filter.category == category,
                    onSelected: (_) => setState(
                      () => _filter = _filter.copyWith(category: category),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _label(context, 'Priority'),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _filter.priority == null,
                  onSelected: (_) => setState(
                    () => _filter = _filter.copyWith(clearPriority: true),
                  ),
                ),
                for (final priority in TodoPriority.values)
                  ChoiceChip(
                    avatar: Icon(
                      priority.icon,
                      size: 18,
                      color: priority.color,
                    ),
                    label: Text(priority.label),
                    selected: _filter.priority == priority,
                    onSelected: (_) => setState(
                      () => _filter = _filter.copyWith(priority: priority),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _label(context, 'Sort by'),
            SegmentedButton<TodoSort>(
              segments: [
                for (final sort in TodoSort.values)
                  ButtonSegment(value: sort, label: Text(sort.label)),
              ],
              selected: {_filter.sort},
              onSelectionChanged: (s) =>
                  setState(() => _filter = _filter.copyWith(sort: s.first)),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => Navigator.of(context).pop(
                      TodoFilter(query: _filter.query, status: _filter.status),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(_filter),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: context.textTheme.labelLarge?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
    ),
  );
}
