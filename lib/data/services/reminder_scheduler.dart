import 'package:todo/data/models/task.dart';

enum ReminderPermission { granted, denied, unavailable }

abstract interface class ReminderScheduler {
  Future<ReminderPermission> ensurePermission();

  Future<void> schedule(Task task);

  Future<void> cancel(int taskId);

  Stream<int> get tappedTaskIds;

  int? takeLaunchTaskId();
}
