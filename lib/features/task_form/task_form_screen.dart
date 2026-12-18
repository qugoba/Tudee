import 'package:flutter/material.dart';
import 'package:todo/core/theme/app_theme.dart';
import 'package:todo/core/widgets/todo_app_bar.dart';
import 'package:todo/data/models/task.dart';
import 'package:todo/features/task_form/widgets/reminder_field.dart';
import 'package:todo/features/tasks/reminder_messages.dart';
import 'package:todo/features/tasks/task_controller.dart';
import 'package:todo/features/tasks/task_scope.dart';

typedef TaskFormResult = ({ReminderOutcome outcome, DateTime? reminderAt});

class TaskFormScreen extends StatefulWidget {
  final Task? task;

  const TaskFormScreen({super.key, this.task});

  static const titleMaxLength = 80;
  static const descriptionMaxLength = 300;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(text: widget.task?.title);
  late final _descriptionController = TextEditingController(
    text: widget.task?.description,
  );
  late DateTime? _reminderAt = widget.task?.reminderAt;
  String? _reminderError;
  bool _saving = false;

  bool get _isEditing => widget.task != null;

  TaskController get _controller => TaskScope.read(context);

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a title.';
    }
    return null;
  }

  String? _validateReminder(DateTime? at) {
    if (at == null || at == widget.task?.reminderAt) return null;
    if (!at.isAfter(_controller.now)) return 'Pick a time in the future.';
    return null;
  }

  Future<void> _pickReminder() async {
    FocusScope.of(context).unfocus();
    final now = _controller.now;
    final current = _reminderAt;
    final today = DateTime(now.year, now.month, now.day);

    final date = await showDatePicker(
      context: context,
      initialDate: (current != null && !current.isBefore(today))
          ? current
          : today,
      firstDate: today,
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Reminder date',
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        current ?? now.add(const Duration(hours: 1)),
      ),
      helpText: 'Reminder time',
    );
    if (time == null || !mounted) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      _reminderAt = picked;
      _reminderError = _validateReminder(picked);
    });
  }

  void _clearReminder() {
    setState(() {
      _reminderAt = null;
      _reminderError = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;

    final titleOk = _formKey.currentState!.validate();
    final reminderError = _validateReminder(_reminderAt);
    setState(() => _reminderError = reminderError);
    if (!titleOk || reminderError != null) return;

    setState(() => _saving = true);
    try {
      final title = _titleController.text;
      final description = _descriptionController.text;
      final existing = widget.task;

      final outcome = existing == null
          ? await _controller.addTask(
              title: title,
              description: description,
              reminderAt: _reminderAt,
            )
          : await _controller.updateTask(
              existing.copyWith(
                title: title,
                description: description,
                reminderAt: _reminderAt,
                clearReminder: _reminderAt == null,
              ),
            );

      if (!mounted) return;
      Navigator.pop<TaskFormResult>(context, (
        outcome: outcome,
        reminderAt: _reminderAt,
      ));
    } catch (error) {
      debugPrint('Saving task failed: $error');
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(context, "Couldn't save the task. Please try again.");
    }
  }

  String? get _reminderHelper {
    final at = _reminderAt;
    if (at != null && !at.isAfter(_controller.now)) {
      return 'This reminder has already passed.';
    }
    return "You'll get a notification at this time.";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TodoAppBar(),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: AppSpacing.screen,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              const SizedBox(height: AppSpacing.md),
              Text(
                _isEditing ? 'Edit Task' : 'Add Task',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _FieldLabel('Title'),
              TextFormField(
                key: const Key('titleField'),
                controller: _titleController,
                autofocus: !_isEditing,
                maxLength: TaskFormScreen.titleMaxLength,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                validator: _validateTitle,
                decoration: const InputDecoration(
                  hintText: 'What needs to be done?',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const _FieldLabel('Description (optional)'),
              TextFormField(
                key: const Key('descriptionField'),
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                maxLength: TaskFormScreen.descriptionMaxLength,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(hintText: 'Add some details'),
              ),
              const SizedBox(height: AppSpacing.sm),
              ReminderField(
                value: _reminderAt,
                now: _controller.now,
                errorText: _reminderError,
                helperText: _reminderHelper,
                onTap: _saving ? () {} : _pickReminder,
                onClear: _clearReminder,
              ),
              const SizedBox(height: AppSpacing.lg * 1.5),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox.square(
                              dimension: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
