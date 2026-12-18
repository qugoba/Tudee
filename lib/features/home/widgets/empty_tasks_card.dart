import 'package:flutter/material.dart';
import 'package:todo/core/theme/app_theme.dart';
import 'package:todo/features/tasks/task_controller.dart';

class EmptyTasksCard extends StatelessWidget {
  final TaskFilter filter;

  const EmptyTasksCard({super.key, this.filter = TaskFilter.all});

  @override
  Widget build(BuildContext context) {
    final (icon, title, subtitle) = switch (filter) {
      TaskFilter.all => (
        Icons.checklist_rounded,
        'No tasks for today!',
        'Tap the + button to add your first one.',
      ),
      TaskFilter.todo => (
        Icons.celebration_outlined,
        'All caught up!',
        'There is nothing left to do.',
      ),
      TaskFilter.done => (
        Icons.hourglass_empty_rounded,
        'Nothing finished yet',
        'Tick a task when you complete it and it shows up here.',
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg * 1.5,
        ),
        child: Column(
          children: [
            Icon(icon, size: 56, color: AppColors.primary),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
