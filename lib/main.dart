import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:todo/core/theme/app_theme.dart';
import 'package:todo/data/repositories/task_repository.dart';
import 'package:todo/data/services/local_storage_service.dart';
import 'package:todo/data/services/notification_service.dart';
import 'package:todo/features/home/home_screen.dart';
import 'package:todo/features/tasks/task_controller.dart';
import 'package:todo/features/tasks/task_scope.dart';
import 'package:todo/features/welcome/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final TaskController controller;
  try {
    await LocalStorageService.init();
    await Hive.initFlutter();
    final repository = await HiveTaskRepository.open();

    final notifications = LocalNotificationService();
    await notifications.init();

    controller = TaskController(
      repository: repository,
      reminders: notifications,
    );
  } catch (error, stack) {
    debugPrint('Startup failed: $error\n$stack');
    runApp(const StartupErrorApp());
    return;
  }

  runApp(
    MyApp(controller: controller, userName: LocalStorageService.getUserName()),
  );
}

class MyApp extends StatelessWidget {
  final TaskController controller;
  final String? userName;

  const MyApp({super.key, required this.controller, this.userName});

  @override
  Widget build(BuildContext context) {
    final name = userName;

    return TaskScope(
      controller: controller,
      child: MaterialApp(
        title: 'Todo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: name == null ? const WelcomeScreen() : HomeScreen(userName: name),
      ),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: AppSpacing.screen,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 56, color: AppColors.danger),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    "Todo couldn't open your tasks",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  Text(
                    'Please close the app and open it again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
