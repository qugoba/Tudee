import 'package:flutter/material.dart';
import 'package:todo/core/theme/app_theme.dart';
import 'package:todo/features/tasks/task_controller.dart';

class TaskFilterBar extends StatelessWidget {
  final TaskFilter selected;
  final int allCount;
  final int todoCount;
  final int doneCount;
  final ValueChanged<TaskFilter> onChanged;

  const TaskFilterBar({
    super.key,
    required this.selected,
    required this.allCount,
    required this.todoCount,
    required this.doneCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Widget chip(TaskFilter filter, String label, int count) {
      final isSelected = filter == selected;
      return ChoiceChip(
        label: Text('$label ($count)'),
        selected: isSelected,
        onSelected: (_) => onChanged(filter),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        chip(TaskFilter.all, 'All', allCount),
        chip(TaskFilter.todo, 'To-do', todoCount),
        chip(TaskFilter.done, 'Completed', doneCount),
      ],
    );
  }
}
