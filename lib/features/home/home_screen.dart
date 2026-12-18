import 'dart:async';

import 'package:flutter/material.dart';
import 'package:todo/core/theme/app_theme.dart';
import 'package:todo/core/widgets/todo_app_bar.dart';
import 'package:todo/data/models/task.dart';
import 'package:todo/data/services/local_storage_service.dart';
import 'package:todo/features/home/widgets/empty_tasks_card.dart';
import 'package:todo/features/home/widgets/summary_card.dart';
import 'package:todo/features/home/widgets/task_card.dart';
import 'package:todo/features/home/widgets/task_filter_bar.dart';
import 'package:todo/features/task_form/task_form_screen.dart';
import 'package:todo/features/tasks/reminder_messages.dart';
import 'package:todo/features/tasks/task_controller.dart';
import 'package:todo/features/tasks/task_scope.dart';
import 'package:todo/features/welcome/welcome_screen.dart';

class HomeScreen extends StatefulWidget {
  final String userName;

  const HomeScreen({super.key, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  TaskFilter _filter = TaskFilter.all;
  StreamSubscription<int>? _tapSubscription;

  Timer? _clockTimer;

  TaskController get _controller => TaskScope.read(context);

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tapSubscription = _controller.tappedTaskIds.listen(_openTaskById);
      final launchId = _controller.takeLaunchTaskId();
      if (launchId != null) _openTaskById(launchId);
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _tapSubscription?.cancel();
    super.dispose();
  }

  void _openTaskById(int id) {
    final task = _controller.byId(id);
    if (task == null) {
      showAppSnackBar(context, 'That task no longer exists.');
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    _openForm(task: task);
  }

  Future<void> _openForm({Task? task}) async {
    final result = await Navigator.push<TaskFormResult>(
      context,
      MaterialPageRoute<TaskFormResult>(
        builder: (_) => TaskFormScreen(task: task),
      ),
    );
    if (result == null || !mounted) return;

    showAppSnackBar(
      context,
      reminderMessage(
        result.outcome,
        reminderAt: result.reminderAt,
        now: _controller.now,
        fallback: task == null ? 'Task added' : 'Task updated',
      ),
    );
  }

  Future<void> _toggleTask(Task task) async {
    try {
      final outcome = await _controller.toggleDone(task);
      if (!mounted) return;
      final reminderFailed =
          outcome == ReminderOutcome.permissionDenied ||
          outcome == ReminderOutcome.unavailable;
      if (reminderFailed) {
        showAppSnackBar(
          context,
          reminderMessage(
            outcome,
            reminderAt: task.reminderAt,
            now: _controller.now,
            fallback: '',
          ),
        );
      }
    } catch (_) {
      if (mounted) showAppSnackBar(context, "Couldn't update the task.");
    }
  }

  Future<bool> _confirmDelete(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text(
          task.reminderAt != null && !task.isDone
              ? '"${task.title}" and its reminder will be removed.'
              : '"${task.title}" will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _deleteTask(Task task) async {
    try {
      await _controller.deleteTask(task);
    } catch (_) {
      if (mounted) showAppSnackBar(context, "Couldn't delete the task.");
      return;
    }
    if (!mounted) return;

    final controller = _controller;
    showAppSnackBar(
      context,
      'Task deleted',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => unawaited(controller.restoreTask(task)),
      ),
    );
  }

  Future<void> _deleteWithConfirmation(Task task) async {
    if (await _confirmDelete(task)) await _deleteTask(task);
  }

  Future<void> _logout() async {
    await LocalStorageService.removeUserName();
    if (!mounted) return;

    unawaited(
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = TaskScope.of(context);
    final tasks = controller.filtered(_filter);
    final now = controller.now;

    return Scaffold(
      appBar: TodoAppBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: _logout,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
          children: [
            SummaryCard(
              userName: widget.userName,
              doneCount: controller.doneCount,
              todoCount: controller.todoCount,
            ),
            const SizedBox(height: AppSpacing.lg),
            TaskFilterBar(
              selected: _filter,
              allCount: controller.tasks.length,
              todoCount: controller.todoCount,
              doneCount: controller.doneCount,
              onChanged: (filter) => setState(() => _filter = filter),
            ),
            const SizedBox(height: AppSpacing.md),
            if (tasks.isEmpty)
              EmptyTasksCard(filter: _filter)
            else
              for (final task in tasks)
                Padding(
                  key: ValueKey(task.id),
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Dismissible(
                    key: ValueKey('dismiss-${task.id}'),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (_) => _confirmDelete(task),
                    onDismissed: (_) => _deleteTask(task),
                    background: const _DeleteBackground(),
                    child: TaskCard(
                      task: task,
                      now: now,
                      onToggle: () => _toggleTask(task),
                      onEdit: () => _openForm(task: task),
                      onDelete: () => _deleteWithConfirmation(task),
                    ),
                  ),
                ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        tooltip: 'Add task',
        child: const Icon(Icons.add_task),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.delete_outline, color: Colors.white),
    );
  }
}
