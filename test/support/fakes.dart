import 'dart:async';

import 'package:todo/data/models/task.dart';
import 'package:todo/data/repositories/task_repository.dart';
import 'package:todo/data/services/reminder_scheduler.dart';

class InMemoryTaskRepository implements TaskRepository {
  final Map<int, Task> tasks = {};
  int _lastId = 0;
  bool failWrites = false;

  InMemoryTaskRepository([Iterable<Task> initial = const []]) {
    for (final task in initial) {
      tasks[task.id] = task;
      if (task.id > _lastId) _lastId = task.id;
    }
  }

  @override
  List<Task> getAll() => tasks.values.toList();

  @override
  Future<Task> add({
    required String title,
    String description = '',
    DateTime? reminderAt,
  }) async {
    _check();
    final task = Task(
      id: ++_lastId,
      title: title,
      description: description,
      reminderAt: reminderAt,
      createdAt: DateTime(2026).add(Duration(seconds: _lastId)),
    );
    tasks[task.id] = task;
    return task;
  }

  @override
  Future<void> save(Task task) async {
    _check();
    tasks[task.id] = task;
  }

  @override
  Future<void> delete(int id) async {
    _check();
    tasks.remove(id);
  }

  void _check() {
    if (failWrites) throw StateError('storage failure');
  }
}

class FakeReminderScheduler implements ReminderScheduler {
  ReminderPermission permission = ReminderPermission.granted;
  bool failSchedule = false;
  int? launchTaskId;

  final Map<int, DateTime> pending = {};
  final List<int> cancelled = [];
  int permissionRequests = 0;

  final _taps = StreamController<int>.broadcast();

  void tap(int taskId) => _taps.add(taskId);

  @override
  Future<ReminderPermission> ensurePermission() async {
    permissionRequests++;
    return permission;
  }

  @override
  Future<void> schedule(Task task) async {
    if (failSchedule) throw StateError('plugin failure');
    pending[task.id] = task.reminderAt!;
  }

  @override
  Future<void> cancel(int taskId) async {
    cancelled.add(taskId);
    pending.remove(taskId);
  }

  @override
  Stream<int> get tappedTaskIds => _taps.stream;

  @override
  int? takeLaunchTaskId() {
    final id = launchTaskId;
    launchTaskId = null;
    return id;
  }
}
