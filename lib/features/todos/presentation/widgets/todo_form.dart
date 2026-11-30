import 'package:flutter/material.dart';

import '../../../../core/extensions/context_x.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/entities/todo_enums.dart';
import '../../domain/entities/todo_input.dart';
import 'todo_styles.dart';

/// The create/edit form. Shared by CreateTodoScreen and EditTodoScreen, so
/// the UI is written once.
class TodoForm extends StatefulWidget {
  const TodoForm({
    super.key,
    required this.submitLabel,
    required this.onSubmit,
    this.initial,
    this.isSubmitting = false,
  });

  final TodoEntity? initial;
  final String submitLabel;
  final bool isSubmitting;
  final ValueChanged<TodoInput> onSubmit;

  @override
  State<TodoForm> createState() => _TodoFormState();
}

class _TodoFormState extends State<TodoForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late TodoCategory _category;
  late TodoPriority _priority;
  DateTime? _dueDate; // date part only
  TimeOfDay? _dueTime;

  @override
  void initState() {
    super.initState();
    final todo = widget.initial;
    _title = TextEditingController(text: todo?.title);
    _description = TextEditingController(text: todo?.description);
    _category = todo?.category ?? TodoCategory.personal;
    _priority = todo?.priority ?? TodoPriority.medium;
    final due = todo?.dueDate;
    if (due != null) {
      _dueDate = DateTime(due.year, due.month, due.day);
      if (todo!.hasDueTime) _dueTime = TimeOfDay.fromDateTime(due);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) setState(() => _dueTime = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    DateTime? due = _dueDate;
    if (due != null && _dueTime != null) {
      due = DateTime(
        due.year,
        due.month,
        due.day,
        _dueTime!.hour,
        _dueTime!.minute,
      );
    }

    widget.onSubmit(
      TodoInput(
        title: _title.text,
        description: _description.text,
        category: _category,
        priority: _priority,
        dueDate: due,
        hasDueTime: due != null && _dueTime != null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.isSubmitting;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _title,
            label: 'Title',
            hint: 'What needs to be done?',
            prefixIcon: Icons.title_rounded,
            validator: Validators.todoTitle,
            maxLength: TodoInput.maxTitleLength,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            enabled: !busy,
          ),
          const SizedBox(height: 8),
          AppTextField(
            controller: _description,
            label: 'Description (optional)',
            prefixIcon: Icons.notes_rounded,
            validator: Validators.todoDescription,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            enabled: !busy,
          ),
          const SizedBox(height: 20),
          _SectionLabel('Category'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in TodoCategory.values)
                ChoiceChip(
                  avatar: Icon(category.icon, size: 18, color: category.color),
                  label: Text(category.label),
                  selected: _category == category,
                  onSelected: busy
                      ? null
                      : (_) => setState(() => _category = category),
                ),
            ],
          ),
          const SizedBox(height: 20),
          _SectionLabel('Priority'),
          SegmentedButton<TodoPriority>(
            segments: [
              for (final priority in TodoPriority.values)
                ButtonSegment(
                  value: priority,
                  label: Text(priority.label),
                  icon: Icon(priority.icon, color: priority.color),
                ),
            ],
            selected: {_priority},
            onSelectionChanged: busy
                ? null
                : (selection) => setState(() => _priority = selection.first),
          ),
          const SizedBox(height: 20),
          _SectionLabel('Due'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.event_rounded),
                  title: Text(
                    _dueDate == null
                        ? 'Add due date'
                        : context.formatDate(_dueDate!),
                  ),
                  trailing: _dueDate == null
                      ? null
                      : IconButton(
                          tooltip: 'Remove due date',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  _dueDate = null;
                                  _dueTime = null;
                                }),
                        ),
                  onTap: busy ? null : _pickDate,
                ),
                const Divider(height: 1),
                ListTile(
                  enabled: _dueDate != null && !busy,
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text(
                    _dueTime == null
                        ? 'Add time (optional)'
                        : _dueTime!.format(context),
                  ),
                  trailing: _dueTime == null
                      ? null
                      : IconButton(
                          tooltip: 'Remove time',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: busy
                              ? null
                              : () => setState(() => _dueTime = null),
                        ),
                  onTap: _pickTime,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          LoadingButton(
            label: widget.submitLabel,
            icon: Icons.check_rounded,
            isLoading: busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: context.textTheme.labelLarge?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
