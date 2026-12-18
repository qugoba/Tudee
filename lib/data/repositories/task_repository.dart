import 'dart:math';

import 'package:hive/hive.dart';
import 'package:todo/data/models/task.dart';
import 'package:todo/data/models/task_adapter.dart';

abstract interface class TaskRepository {
  List<Task> getAll();

  Future<Task> add({
    required String title,
    String description,
    DateTime? reminderAt,
  });

  Future<void> save(Task task);

  Future<void> delete(int id);
}

class HiveTaskRepository implements TaskRepository {
  static const tasksBoxName = 'tasks';
  static const metaBoxName = 'tasks_meta';
  static const _lastIdKey = 'lastId';

  static const _maxId = 0x7FFFFFFF;

  final Box<Task> _tasks;
  final Box<int> _meta;

  HiveTaskRepository._(this._tasks, this._meta);

  static Future<HiveTaskRepository> open() async {
    if (!Hive.isAdapterRegistered(TaskAdapter.typeIdValue)) {
      Hive.registerAdapter(TaskAdapter());
    }
    final tasks = await Hive.openBox<Task>(tasksBoxName);
    final meta = await Hive.openBox<int>(metaBoxName);
    return HiveTaskRepository._(tasks, meta);
  }

  @override
  List<Task> getAll() => _tasks.values.toList();

  @override
  Future<Task> add({
    required String title,
    String description = '',
    DateTime? reminderAt,
  }) async {
    final task = Task(
      id: await _nextId(),
      title: title,
      description: description,
      reminderAt: reminderAt,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _tasks.put(task.id, task);
    return task;
  }

  @override
  Future<void> save(Task task) => _tasks.put(task.id, task);

  @override
  Future<void> delete(int id) => _tasks.delete(id);

  Future<int> _nextId() async {
    final storedKeys = _tasks.keys.whereType<int>();
    final last =
        _meta.get(_lastIdKey) ??
        (storedKeys.isEmpty ? 0 : storedKeys.reduce(max));
    final next = last >= _maxId ? 1 : last + 1;
    await _meta.put(_lastIdKey, next);
    return next;
  }

  Future<void> close() async {
    await _tasks.close();
    await _meta.close();
  }
}
