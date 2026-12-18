import 'package:flutter/material.dart';
import 'package:todo/core/theme/app_theme.dart';
import 'package:todo/core/utils/date_format.dart';
import 'package:todo/data/models/task.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final DateTime now;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TaskCard({
    super.key,
    required this.task,
    required this.now,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final muted = task.isDone;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: task.isDone,
                onChanged: (_) => onToggle(),
                semanticLabel: task.isDone
                    ? 'Mark "${task.title}" as not done'
                    : 'Mark "${task.title}" as done',
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: muted
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                          decoration: muted ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (task.hasDescription) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          task.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm + 2),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _StatusChip(isDone: task.isDone),
                          if (task.reminderAt case final at?)
                            _ReminderChip(
                              label: formatReminder(at, now),
                              isOverdue: task.isOverdue(now),
                              isMuted: muted,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                iconSize: 20,
                color: AppColors.primary,
                tooltip: 'Edit task',
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                iconSize: 20,
                color: AppColors.danger,
                tooltip: 'Delete task',
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool isDone;

  const _StatusChip({required this.isDone});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDone ? AppColors.done : AppColors.todo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isDone ? 'Done' : 'TODO',
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
}

class _ReminderChip extends StatelessWidget {
  final String label;
  final bool isOverdue;
  final bool isMuted;

  const _ReminderChip({
    required this.label,
    required this.isOverdue,
    required this.isMuted,
  });

  @override
  Widget build(BuildContext context) {
    final color = isOverdue
        ? AppColors.danger
        : (isMuted ? AppColors.textSecondary : AppColors.textPrimary);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isOverdue
            ? AppColors.danger.withValues(alpha: 0.1)
            : AppColors.chipBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOverdue ? Icons.alarm_off : Icons.alarm,
            size: 14,
            color: color,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              isOverdue ? 'Overdue · $label' : label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
