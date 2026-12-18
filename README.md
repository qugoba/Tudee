# Todo

A to-do app built with Flutter. Tasks are stored on the device with
[Hive](https://pub.dev/packages/hive), and each task can have a reminder that
arrives as a local notification, even when the app is closed.

## Features

- **Task list**: every task shows its title, a short description, the reminder
  time and whether it is done. Done tasks are struck through, and open tasks
  whose time has passed are marked **Overdue**. You can filter by All, To-do
  or Completed, and there is a message when the list is empty.
- **Add / edit**: title (required), description (optional), and a date and
  time picker for the reminder. Empty titles and reminder times in the past
  are rejected, with a message next to the field.
- **Complete**: tick the checkbox to complete a task, and tick it again to
  reopen it.
- **Delete**: with the delete button or by swiping a card left. The app asks
  first, then offers **Undo**.
- **Reminders**: a notification is scheduled at the reminder time. It is moved
  when the task is edited, cancelled when the task is deleted or completed,
  and scheduled again when the task is reopened. Tapping a notification opens
  its task.
- **Permissions**: the app asks for notification permission the first time a
  reminder is set. If permission is refused, the task is still saved and the
  user is told that no alert will come. The app never crashes because of it.

## Architecture

The UI, the app logic and the data layer are kept separate:

```
lib/
  main.dart                            Starts storage and notifications, runs the app
  core/
    theme/app_theme.dart               Colors, spacing and the Material theme
    utils/date_format.dart             "Today, 5:30 PM"-style dates
    widgets/todo_app_bar.dart          App bar shared by every screen
  data/                                Storage and platform services (no UI)
    models/task.dart                   Task model
    models/task_adapter.dart           Hive adapter for Task
    repositories/task_repository.dart  TaskRepository interface + Hive implementation
    services/reminder_scheduler.dart   Interface for scheduling reminders
    services/notification_service.dart flutter_local_notifications implementation
    services/local_storage_service.dart  User name (shared_preferences)
  features/
    tasks/                             App logic shared by the screens
      task_controller.dart             Saves changes and keeps notifications in sync
      task_scope.dart                  Makes the controller available to the screens
      reminder_messages.dart           Messages shown after a save
    welcome/welcome_screen.dart        Asks for the user's name on first launch
    home/home_screen.dart              Task list
    home/widgets/                      Summary, filter bar, task card, empty state
    task_form/task_form_screen.dart    Add / edit task
    task_form/widgets/reminder_field.dart
```

- `TaskController` is the only place that combines storage and notifications.
  Every change is saved first, then the task's notification is cancelled and,
  if still needed, scheduled again. If a notification fails, the saved change
  is kept.
- `TaskRepository` and `ReminderScheduler` are interfaces, so the logic and the
  screens can be tested with in-memory fakes. No real database or plugin is
  needed in tests.
- Task ids are never reused, so each id is also the id of the task's
  notification.

## Handling problems and edge cases

| Situation | Behaviour |
| --- | --- |
| Empty title | The task can't be saved and the form shows a message |
| Reminder time in the past | Rejected when picked; an old reminder can stay when only other fields are edited |
| Notification permission refused | Task saved; the user sees a message saying alerts are off |
| Exact alarms not allowed (Android 14+) | The settings page opens once; if refused, reminders still come but may be a few minutes late |
| Platform without notifications | Tasks work normally; reminders are reported as unavailable |
| Storage fails to open | An error screen is shown instead of a crash |
| Tapped notification for a deleted task | A message says the task no longer exists |

## Platform setup (already done)

- **Android**: notification, boot and exact-alarm permissions, plus the
  receivers that reschedule reminders after a reboot, are declared in
  `AndroidManifest.xml`. Core library desugaring is enabled in
  `android/app/build.gradle.kts`.
- **iOS**: `AppDelegate.swift` sets the notification delegate, so reminders
  also show while the app is open.

## Run

```bash
flutter pub get
flutter run
```

## Test

```bash
flutter analyze
flutter test
```

Tests cover the Hive repository (data survives reopening the box), the
controller's reminder rules (schedule, reschedule, cancel, permission denied,
past times, plugin failures), and the screens (add, validation, edit, complete,
filter, delete with undo, notification taps, small screens with the keyboard
open).
