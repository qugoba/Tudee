import 'package:flutter/widgets.dart';
import 'package:todo/features/tasks/task_controller.dart';

class TaskScope extends InheritedNotifier<TaskController> {
  const TaskScope({
    super.key,
    required TaskController controller,
    required super.child,
  }) : super(notifier: controller);

  static TaskController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TaskScope>()!.notifier!;

  static TaskController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TaskScope>()!.notifier!;
}
