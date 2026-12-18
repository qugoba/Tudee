import 'package:flutter/material.dart';
import 'package:todo/core/theme/app_theme.dart';
import 'package:todo/core/utils/date_format.dart';

class ReminderField extends StatelessWidget {
  final DateTime? value;
  final DateTime now;
  final String? errorText;
  final String? helperText;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const ReminderField({
    super.key,
    required this.value,
    required this.now,
    required this.onTap,
    required this.onClear,
    this.errorText,
    this.helperText,
  });

  @override
  Widget build(BuildContext context) {
    final at = value;
    final hasError = errorText != null;
    final note = errorText ?? helperText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: hasError
                ? const BorderSide(color: AppColors.danger)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(
                children: [
                  Icon(
                    at == null ? Icons.alarm_add : Icons.alarm,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Reminder',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          at == null
                              ? 'Pick a date and time'
                              : formatReminder(at, now),
                          style: TextStyle(
                            fontSize: 16,
                            color: at == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (at != null)
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Remove reminder',
                      color: AppColors.textSecondary,
                      onPressed: onClear,
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(
                        Icons.chevron_right,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Text(
              note,
              style: TextStyle(
                fontSize: 12,
                color: hasError ? AppColors.danger : AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
