import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:todo/data/models/task.dart';
import 'package:todo/data/services/local_storage_service.dart';
import 'package:todo/data/services/reminder_scheduler.dart';

class LocalNotificationService implements ReminderScheduler {
  static const _channelId = 'task_reminders';
  static const _channelName = 'Task reminders';
  static const _channelDescription = 'Alerts for tasks at their reminder time';
  static const _askedExactAlarmsKey = 'askedExactAlarms';

  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<int>.broadcast();

  bool _ready = false;
  int? _launchTaskId;

  static bool get _isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<void> init() async {
    if (!_isSupportedPlatform) return;

    try {
      tz_data.initializeTimeZones();
      await _setLocalTimeZone();

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: _onNotificationResponse,
      );
      _ready = true;

      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _launchTaskId = _taskIdFrom(launch?.notificationResponse?.payload);
      }
    } catch (error, stack) {
      _ready = false;
      debugPrint('Notifications unavailable: $error\n$stack');
    }
  }

  Future<void> _setLocalTimeZone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (error) {
      debugPrint('Could not read the device time zone, using UTC: $error');
    }
  }

  void _onNotificationResponse(NotificationResponse response) {
    final id = _taskIdFrom(response.payload);
    if (id != null) _taps.add(id);
  }

  static int? _taskIdFrom(String? payload) =>
      payload == null ? null : int.tryParse(payload);

  @override
  Stream<int> get tappedTaskIds => _taps.stream;

  @override
  int? takeLaunchTaskId() {
    final id = _launchTaskId;
    _launchTaskId = null;
    return id;
  }

  @override
  Future<ReminderPermission> ensurePermission() async {
    if (!_ready) return ReminderPermission.unavailable;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _android;
        if (android == null) return ReminderPermission.unavailable;

        var enabled = await android.areNotificationsEnabled() ?? false;
        if (!enabled) {
          enabled = await android.requestNotificationsPermission() ?? false;
        }
        if (!enabled) return ReminderPermission.denied;

        await _askForExactAlarmsOnce(android);
        return ReminderPermission.granted;
      }

      final granted = await _ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted == true
          ? ReminderPermission.granted
          : ReminderPermission.denied;
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
      return ReminderPermission.unavailable;
    }
  }

  Future<void> _askForExactAlarmsOnce(
    AndroidFlutterLocalNotificationsPlugin android,
  ) async {
    if (await android.canScheduleExactNotifications() ?? true) return;
    if (LocalStorageService.getBool(_askedExactAlarmsKey)) return;

    await LocalStorageService.setBool(_askedExactAlarmsKey, true);
    await android.requestExactAlarmsPermission();
  }

  @override
  Future<void> schedule(Task task) async {
    final at = task.reminderAt;
    if (!_ready || at == null) return;

    final canBeExact =
        defaultTargetPlatform != TargetPlatform.android ||
        (await _android?.canScheduleExactNotifications() ?? false);

    await _plugin.zonedSchedule(
      id: task.id,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      title: task.title,
      body: task.hasDescription ? task.description : 'Time for your task',
      payload: '${task.id}',
      androidScheduleMode: canBeExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
        ),
      ),
    );
  }

  @override
  Future<void> cancel(int taskId) async {
    if (!_ready) return;
    await _plugin.cancel(id: taskId);
  }
}
