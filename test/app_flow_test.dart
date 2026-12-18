import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:todo/data/models/task.dart';
import 'package:todo/data/services/local_storage_service.dart';
import 'package:todo/data/services/reminder_scheduler.dart';
import 'package:todo/features/tasks/task_controller.dart';
import 'package:todo/main.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime(2026, 12, 18, 10);

  late InMemoryTaskRepository repository;
  late FakeReminderScheduler reminders;
  late TaskController controller;

  void seed(List<Task> tasks) {
    repository = InMemoryTaskRepository(tasks);
    controller = TaskController(
      repository: repository,
      reminders: reminders,
      clock: () => now,
    );
  }

  Task task(
    int id,
    String title, {
    String description = '',
    DateTime? reminderAt,
    bool isDone = false,
  }) => Task(
    id: id,
    title: title,
    description: description,
    reminderAt: reminderAt,
    isDone: isDone,
    createdAt: DateTime(2026, 12, 1, 0, id),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorageService.init();
    reminders = FakeReminderScheduler();
    seed(const []);
  });

  Future<void> pumpApp(WidgetTester tester, {String? userName = 'Sara'}) async {
    await tester.pumpWidget(MyApp(controller: controller, userName: userName));
    await tester.pumpAndSettle();
  }

  Finder field(String key) => find.byKey(Key(key));

  group('welcome', () {
    testWidgets('shows the welcome screen when no name is saved', (
      tester,
    ) async {
      await pumpApp(tester, userName: null);

      expect(find.text("Let's get started"), findsOneWidget);
    });

    testWidgets('saves the entered name and opens the home screen', (
      tester,
    ) async {
      await pumpApp(tester, userName: null);

      await tester.enterText(find.byType(TextField), '  Sara ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Sara'), findsOneWidget);
      expect(LocalStorageService.getUserName(), 'Sara');
    });

    testWidgets('does not continue when the name is empty', (tester) async {
      await pumpApp(tester, userName: null);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text("Let's get started"), findsOneWidget);
      expect(find.text('Please enter your name.'), findsOneWidget);
      expect(LocalStorageService.getUserName(), isNull);
    });

    testWidgets('logging out clears the name and returns to welcome', (
      tester,
    ) async {
      await LocalStorageService.saveUserName('Sara');
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();

      expect(find.text("Let's get started"), findsOneWidget);
      expect(LocalStorageService.getUserName(), isNull);
    });
  });

  group('tasks list', () {
    testWidgets('shows the empty state when there are no tasks', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(find.text('Welcome Sara'), findsOneWidget);
      expect(find.text('No tasks for today!'), findsOneWidget);
    });

    testWidgets('shows title, description, reminder and overdue state', (
      tester,
    ) async {
      seed([
        task(
          1,
          'Call mum',
          description: 'About the trip',
          reminderAt: DateTime(2026, 12, 19, 9),
        ),
        task(2, 'Pay rent', reminderAt: DateTime(2026, 12, 18, 9)),
      ]);
      await pumpApp(tester);

      expect(find.text('Call mum'), findsOneWidget);
      expect(find.text('About the trip'), findsOneWidget);
      expect(find.text('Tomorrow, 9:00 AM'), findsOneWidget);
      expect(find.text('Overdue · Today, 9:00 AM'), findsOneWidget);
      expect(find.text('TODO'), findsNWidgets(2));
    });

    testWidgets('filters by to-do and completed', (tester) async {
      seed([task(1, 'Open task'), task(2, 'Finished task', isDone: true)]);
      await pumpApp(tester);

      await tester.tap(find.text('To-do (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Open task'), findsOneWidget);
      expect(find.text('Finished task'), findsNothing);

      await tester.tap(find.text('Completed (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Open task'), findsNothing);
      expect(find.text('Finished task'), findsOneWidget);
    });

    testWidgets('ticking the checkbox completes and reopens a task', (
      tester,
    ) async {
      seed([task(1, 'Buy milk', reminderAt: DateTime(2026, 12, 18, 12))]);
      await pumpApp(tester);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('TODO'), findsNothing);
      expect(repository.tasks[1]!.isDone, isTrue);
      expect(reminders.pending, isEmpty);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('TODO'), findsOneWidget);
      expect(reminders.pending, {1: DateTime(2026, 12, 18, 12)});
    });
  });

  group('add and edit', () {
    testWidgets('an empty title is rejected', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Add Task'), findsOneWidget);

      await tester.enterText(field('titleField'), '   ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a title.'), findsOneWidget);
      expect(find.text('Add Task'), findsOneWidget);
      expect(repository.tasks, isEmpty);
    });

    testWidgets('adds a task with a description', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(field('titleField'), 'Buy milk');
      await tester.enterText(field('descriptionField'), 'Two litres');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Add Task'), findsNothing);
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Two litres'), findsOneWidget);
      expect(find.text('Task added'), findsOneWidget);
      expect(repository.tasks.values.single.title, 'Buy milk');
    });

    testWidgets('adds a task with a reminder from the pickers', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(field('titleField'), 'Call mum');

      await tester.tap(find.text('Pick a date and time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Today, 11:00 AM'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final saved = repository.tasks.values.single;
      expect(saved.reminderAt, DateTime(2026, 12, 18, 11));
      expect(reminders.pending, {saved.id: DateTime(2026, 12, 18, 11)});
      expect(find.text('Reminder set for Today, 11:00 AM'), findsOneWidget);
    });

    testWidgets('tells the user when notification permission is denied', (
      tester,
    ) async {
      reminders.permission = ReminderPermission.denied;
      await pumpApp(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(field('titleField'), 'Call mum');
      await tester.tap(find.text('Pick a date and time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repository.tasks, hasLength(1));
      expect(reminders.pending, isEmpty);
      expect(find.textContaining('notifications are off'), findsOneWidget);
    });

    testWidgets('edits the title and removes the reminder', (tester) async {
      seed([task(1, 'Buy milk', reminderAt: DateTime(2026, 12, 18, 12))]);
      await controller.restoreTask(repository.tasks[1]!);
      expect(reminders.pending, isNotEmpty);
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.edit));
      await tester.pumpAndSettle();
      expect(find.text('Edit Task'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Buy milk'), findsOneWidget);
      expect(find.text('Today, 12:00 PM'), findsOneWidget);

      await tester.enterText(field('titleField'), 'Buy bread');
      await tester.tap(find.byTooltip('Remove reminder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsNothing);
      expect(find.text('Buy bread'), findsOneWidget);
      expect(find.text('Task updated'), findsOneWidget);
      expect(repository.tasks[1]!.reminderAt, isNull);
      expect(reminders.pending, isEmpty);
    });

    testWidgets('cancel leaves the task unchanged', (tester) async {
      seed([task(1, 'Buy milk')]);
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.edit));
      await tester.pumpAndSettle();
      await tester.enterText(field('titleField'), 'Something else');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsOneWidget);
      expect(repository.tasks[1]!.title, 'Buy milk');
    });

    testWidgets('the form does not overflow on a small screen with keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      seed([
        task(
          1,
          'A rather long task title that has to wrap on a small phone',
          description: 'And a description that is also long enough to wrap',
          reminderAt: DateTime(2026, 12, 18, 12),
        ),
      ]);
      await pumpApp(tester);
      await tester.scrollUntilVisible(find.byIcon(Icons.edit), 200);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.edit));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Edit Task'), findsOneWidget);
    });
  });

  group('delete', () {
    testWidgets('asks first, then deletes and cancels the reminder', (
      tester,
    ) async {
      seed([task(1, 'Buy milk', reminderAt: DateTime(2026, 12, 18, 12))]);
      await controller.restoreTask(repository.tasks[1]!);
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Buy milk'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsNothing);
      expect(find.text('No tasks for today!'), findsOneWidget);
      expect(repository.tasks, isEmpty);
      expect(reminders.pending, isEmpty);
    });

    testWidgets('undo brings the task and its reminder back', (tester) async {
      seed([task(1, 'Buy milk', reminderAt: DateTime(2026, 12, 18, 12))]);
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Task deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsOneWidget);
      expect(repository.tasks, hasLength(1));
      expect(reminders.pending, {1: DateTime(2026, 12, 18, 12)});
    });

    testWidgets('swiping a card deletes it after confirming', (tester) async {
      seed([task(1, 'Buy milk')]);
      await pumpApp(tester);

      await tester.drag(find.text('Buy milk'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Delete task?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Buy milk'), findsNothing);
      expect(repository.tasks, isEmpty);
    });
  });

  group('notifications', () {
    testWidgets('tapping a notification opens that task', (tester) async {
      seed([task(1, 'Buy milk'), task(2, 'Call mum')]);
      await pumpApp(tester);

      reminders.tap(2);
      await tester.pumpAndSettle();

      expect(find.text('Edit Task'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Call mum'), findsOneWidget);
    });

    testWidgets('a notification that launched the app opens its task', (
      tester,
    ) async {
      reminders.launchTaskId = 1;
      seed([task(1, 'Buy milk')]);
      await pumpApp(tester);

      expect(find.text('Edit Task'), findsOneWidget);
    });

    testWidgets('a notification for a deleted task does not crash', (
      tester,
    ) async {
      await pumpApp(tester);

      reminders.tap(42);
      await tester.pumpAndSettle();

      expect(find.text('That task no longer exists.'), findsOneWidget);
    });
  });
}
