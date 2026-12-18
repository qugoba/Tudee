import 'package:flutter/foundation.dart';
import 'package:todo/data/models/task.dart';
import 'package:todo/data/repositories/task_repository.dart';
import 'package:todo/data/services/reminder_scheduler.dart';

enum ReminderOutcome { none, scheduled, inPast, permissionDenied, unavailable }

enum TaskFilter { all, todo, done }

class TaskController extends ChangeNotifier {
  final TaskRepository _repository;
  final ReminderScheduler _reminders;
  final DateTime Function() _now;

  List<Task> _tasks;

  TaskController({
    required TaskRepository repository,
    required ReminderScheduler reminders,
    DateTime Function()? clock,
  }) : _repository = repository,
       _reminders = reminders,
       _now = clock ?? DateTime.now,
       _tasks = _sorted(repository.getAll());

  DateTime get now => _now();

  List<Task> get tasks => List.unmodifiable(_tasks);

  int get doneCount => _tasks.where((t) => t.isDone).length;

  int get todoCount => _tasks.length - doneCount;

  List<Task> filtered(TaskFilter filter) => switch (filter) {
    TaskFilter.all => tasks,
    TaskFilter.todo => _tasks.where((t) => !t.isDone).toList(),
    TaskFilter.done => _tasks.where((t) => t.isDone).toList(),
  };

  Task? byId(int id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  Stream<int> get tappedTaskIds => _reminders.tappedTaskIds;

  int? takeLaunchTaskId() => _reminders.takeLaunchTaskId();

  Future<ReminderOutcome> addTask({
    required String title,
    String description = '',
    DateTime? reminderAt,
  }) async {
    final task = await _repository.add(
      title: title.trim(),
      description: description.trim(),
      reminderAt: reminderAt,
    );
    _replace(task);
    return _syncReminder(task);
  }

  Future<ReminderOutcome> updateTask(Task task) async {
    final cleaned = task.copyWith(
      title: task.title.trim(),
      description: task.description.trim(),
    );
    await _repository.save(cleaned);
    _replace(cleaned);
    return _syncReminder(cleaned);
  }

  Future<ReminderOutcome> toggleDone(Task task) =>
      updateTask(task.copyWith(isDone: !task.isDone));

  Future<void> deleteTask(Task task) async {
    final before = _tasks;
    _tasks = _tasks.where((t) => t.id != task.id).toList();
    notifyListeners();

    try {
      await _repository.delete(task.id);
    } catch (_) {
      _tasks = before;
      notifyListeners();
      rethrow;
    }
    await _safeCancel(task.id);
  }

  Future<ReminderOutcome> restoreTask(Task task) async {
    await _repository.save(task);
    _replace(task);
    return _syncReminder(task);
  }

  void _replace(Task task) {
    _tasks = _sorted([..._tasks.where((t) => t.id != task.id), task]);
    notifyListeners();
  }

  Future<ReminderOutcome> _syncReminder(Task task) async {
    await _safeCancel(task.id);

    if (task.isDone || task.reminderAt == null) return ReminderOutcome.none;
    if (!task.needsReminder(_now())) return ReminderOutcome.inPast;

    final permission = await _reminders.ensurePermission();
    switch (permission) {
      case ReminderPermission.denied:
        return ReminderOutcome.permissionDenied;
      case ReminderPermission.unavailable:
        return ReminderOutcome.unavailable;
      case ReminderPermission.granted:
        break;
    }

    try {
      await _reminders.schedule(task);
      return ReminderOutcome.scheduled;
    } catch (error) {
      debugPrint('Could not schedule reminder for task ${task.id}: $error');
      return ReminderOutcome.unavailable;
    }
  }

  Future<void> _safeCancel(int id) async {
    try {
      await _reminders.cancel(id);
    } catch (error) {
      debugPrint('Could not cancel reminder for task $id: $error');
    }
  }

  static List<Task> _sorted(Iterable<Task> tasks) {
    int compare(Task a, Task b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;

      final ar = a.reminderAt;
      final br = b.reminderAt;
      if (ar != null && br != null) {
        final byTime = ar.compareTo(br);
        if (byTime != 0) return byTime;
      } else if (ar != null || br != null) {
        return ar != null ? -1 : 1;
      }
      return a.createdAt.compareTo(b.createdAt);
    }

    return tasks.toList()..sort(compare);
  }
}
