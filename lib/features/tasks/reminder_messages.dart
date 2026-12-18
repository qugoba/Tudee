import 'package:flutter/material.dart';
import 'package:todo/core/utils/date_format.dart';
import 'package:todo/features/tasks/task_controller.dart';

String reminderMessage(
  ReminderOutcome outcome, {
  required DateTime? reminderAt,
  required DateTime now,
  required String fallback,
}) {
  return switch (outcome) {
    ReminderOutcome.scheduled when reminderAt != null =>
      'Reminder set for ${formatReminder(reminderAt, now)}',
    ReminderOutcome.permissionDenied =>
      "Saved, but notifications are off, so you won't be alerted. "
          'Turn them on in system settings.',
    ReminderOutcome.unavailable =>
      "Saved, but reminders can't be scheduled on this device.",
    ReminderOutcome.inPast => 'Saved. The reminder time has already passed.',
    _ => fallback,
  };
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), action: action));
}
