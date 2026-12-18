import 'package:flutter_test/flutter_test.dart';
import 'package:todo/data/models/task.dart';
import 'package:todo/data/services/reminder_scheduler.dart';
import 'package:todo/features/tasks/task_controller.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime(2026, 12, 18, 10);
  final inAnHour = now.add(const Duration(hours: 1));
  final anHourAgo = now.subtract(const Duration(hours: 1));

  late InMemoryTaskRepository repository;
  late FakeReminderScheduler reminders;
  late TaskController controller;

  TaskController build([Iterable<Task> initial = const []]) {
    repository = InMemoryTaskRepository(initial);
    return controller = TaskController(
      repository: repository,
      reminders: reminders,
      clock: () => now,
    );
  }

  setUp(() {
    reminders = FakeReminderScheduler();
    build();
  });

  group('addTask', () {
    test('saves the task trimmed and shows it in the list', () async {
      final outcome = await controller.addTask(
        title: '  Buy milk ',
        description: ' 2L  ',
      );

      expect(outcome, ReminderOutcome.none);
      expect(controller.tasks.single.title, 'Buy milk');
      expect(controller.tasks.single.description, '2L');
      expect(repository.tasks, hasLength(1));
      expect(reminders.permissionRequests, 0);
    });

    test('schedules a notification for a future reminder', () async {
      final outcome = await controller.addTask(
        title: 'Call mum',
        reminderAt: inAnHour,
      );

      expect(outcome, ReminderOutcome.scheduled);
      expect(reminders.pending, {controller.tasks.single.id: inAnHour});
    });

    test('does not schedule a reminder in the past', () async {
      final outcome = await controller.addTask(
        title: 'Late',
        reminderAt: anHourAgo,
      );

      expect(outcome, ReminderOutcome.inPast);
      expect(reminders.pending, isEmpty);
      expect(controller.tasks, hasLength(1));
    });

    test('still saves the task when permission is denied', () async {
      reminders.permission = ReminderPermission.denied;

      final outcome = await controller.addTask(
        title: 'Call mum',
        reminderAt: inAnHour,
      );

      expect(outcome, ReminderOutcome.permissionDenied);
      expect(reminders.pending, isEmpty);
      expect(repository.tasks, hasLength(1));
    });

    test('reports unavailable when notifications are not supported', () async {
      reminders.permission = ReminderPermission.unavailable;

      final outcome = await controller.addTask(
        title: 'x',
        reminderAt: inAnHour,
      );

      expect(outcome, ReminderOutcome.unavailable);
    });

    test('still saves the task when scheduling throws', () async {
      reminders.failSchedule = true;

      final outcome = await controller.addTask(
        title: 'x',
        reminderAt: inAnHour,
      );

      expect(outcome, ReminderOutcome.unavailable);
      expect(repository.tasks, hasLength(1));
    });
  });

  group('updateTask', () {
    test('moves the notification to the new time', () async {
      await controller.addTask(title: 'x', reminderAt: inAnHour);
      final task = controller.tasks.single;
      final later = inAnHour.add(const Duration(days: 1));

      final outcome = await controller.updateTask(
        task.copyWith(reminderAt: later),
      );

      expect(outcome, ReminderOutcome.scheduled);
      expect(reminders.pending, {task.id: later});
      expect(repository.tasks[task.id]!.reminderAt, later);
    });

    test('removing the reminder cancels the notification', () async {
      await controller.addTask(title: 'x', reminderAt: inAnHour);
      final task = controller.tasks.single;

      final outcome = await controller.updateTask(
        task.copyWith(clearReminder: true),
      );

      expect(outcome, ReminderOutcome.none);
      expect(reminders.pending, isEmpty);
      expect(reminders.cancelled, contains(task.id));
    });

    test('changing only the title keeps the notification', () async {
      await controller.addTask(title: 'x', reminderAt: inAnHour);
      final task = controller.tasks.single;

      await controller.updateTask(task.copyWith(title: 'y'));

      expect(reminders.pending, {task.id: inAnHour});
      expect(controller.tasks.single.title, 'y');
    });
  });

  group('toggleDone', () {
    test(
      'completing cancels the notification, reopening reschedules it',
      () async {
        await controller.addTask(title: 'x', reminderAt: inAnHour);
        var task = controller.tasks.single;

        expect(await controller.toggleDone(task), ReminderOutcome.none);
        task = controller.tasks.single;
        expect(task.isDone, isTrue);
        expect(reminders.pending, isEmpty);

        expect(await controller.toggleDone(task), ReminderOutcome.scheduled);
        expect(controller.tasks.single.isDone, isFalse);
        expect(reminders.pending, {task.id: inAnHour});
      },
    );
  });

  group('deleteTask and restoreTask', () {
    test('delete removes the task and cancels its notification', () async {
      await controller.addTask(title: 'x', reminderAt: inAnHour);
      final task = controller.tasks.single;

      await controller.deleteTask(task);

      expect(controller.tasks, isEmpty);
      expect(repository.tasks, isEmpty);
      expect(reminders.pending, isEmpty);
    });

    test('restore brings the task and its notification back', () async {
      await controller.addTask(title: 'x', reminderAt: inAnHour);
      final task = controller.tasks.single;
      await controller.deleteTask(task);

      final outcome = await controller.restoreTask(task);

      expect(outcome, ReminderOutcome.scheduled);
      expect(controller.tasks.single, task);
      expect(reminders.pending, {task.id: inAnHour});
    });

    test('a failed delete keeps the task in the list', () async {
      await controller.addTask(title: 'x');
      repository.failWrites = true;

      await expectLater(
        controller.deleteTask(controller.tasks.single),
        throwsStateError,
      );
      expect(controller.tasks, hasLength(1));
    });
  });

  test('loads stored tasks sorted: open by reminder, then done', () {
    Task task(int id, {DateTime? at, bool done = false}) => Task(
      id: id,
      title: 'T$id',
      reminderAt: at,
      isDone: done,
      createdAt: DateTime(2026, 1, id),
    );

    build([
      task(1, done: true),
      task(2),
      task(3, at: inAnHour.add(const Duration(days: 2))),
      task(4, at: inAnHour),
    ]);

    expect(controller.tasks.map((t) => t.id), [4, 3, 2, 1]);
    expect(controller.todoCount, 3);
    expect(controller.doneCount, 1);
    expect(controller.filtered(TaskFilter.done).single.id, 1);
    expect(controller.filtered(TaskFilter.todo), hasLength(3));
  });

  test('Task.isOverdue only for open tasks whose reminder passed', () {
    final t = Task(id: 1, title: 'x', reminderAt: anHourAgo, createdAt: now);
    expect(t.isOverdue(now), isTrue);
    expect(t.copyWith(isDone: true).isOverdue(now), isFalse);
    expect(t.copyWith(reminderAt: inAnHour).isOverdue(now), isFalse);
  });
}
