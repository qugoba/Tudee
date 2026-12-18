import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:todo/data/models/task.dart';
import 'package:todo/data/repositories/task_repository.dart';

void main() {
  late Directory dir;
  late HiveTaskRepository repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_hive_test');
    Hive.init(dir.path);
    repository = await HiveTaskRepository.open();
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  Future<HiveTaskRepository> reopen() async {
    await repository.close();
    return repository = await HiveTaskRepository.open();
  }

  test('add stores every field and survives reopening the box', () async {
    final at = DateTime(2030, 5, 1, 9, 30);
    final added = await repository.add(
      title: 'Buy milk',
      description: 'Two litres',
      reminderAt: at,
    );

    final stored = (await reopen()).getAll().single;
    expect(stored, added);
    expect(stored.title, 'Buy milk');
    expect(stored.description, 'Two litres');
    expect(stored.reminderAt, at);
    expect(stored.isDone, isFalse);
  });

  test('a task without a reminder reads back with a null reminder', () async {
    await repository.add(title: 'No alarm');

    final stored = (await reopen()).getAll().single;
    expect(stored.reminderAt, isNull);
    expect(stored.description, '');
  });

  test('save replaces the task under its id', () async {
    final task = await repository.add(title: 'Buy milk');

    await repository.save(task.copyWith(title: 'Buy bread', isDone: true));

    final stored = (await reopen()).getAll().single;
    expect(stored.id, task.id);
    expect(stored.title, 'Buy bread');
    expect(stored.isDone, isTrue);
  });

  test('delete removes only that task', () async {
    final a = await repository.add(title: 'A');
    await repository.add(title: 'B');

    await repository.delete(a.id);

    expect((await reopen()).getAll().map((t) => t.title), ['B']);
  });

  test('ids are never reused, even after deleting the newest task', () async {
    final first = await repository.add(title: 'First');
    await repository.delete(first.id);
    await reopen();

    final second = await repository.add(title: 'Second');

    expect(second.id, isNot(first.id));
    expect(second.id, greaterThan(0));
    expect(second.id, lessThanOrEqualTo(0x7FFFFFFF));
  });

  test('a restored task keeps its id and data', () async {
    final task = await repository.add(title: 'Keep me');
    await repository.delete(task.id);

    await repository.save(task);

    expect((await reopen()).getAll().single, task);
  });

  test('Task.copyWith can clear the reminder', () {
    final task = Task(
      id: 1,
      title: 'x',
      reminderAt: DateTime(2030),
      createdAt: DateTime(2026),
    );
    expect(task.copyWith(clearReminder: true).reminderAt, isNull);
    expect(task.copyWith(title: 'y').reminderAt, DateTime(2030));
  });
}
