import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();
  final _plugin = FlutterLocalNotificationsPlugin();
  bool enabled = true;
  int defaultMinutesBefore = 60;
  Future<void> initialize() async {
    tz.initializeTimeZones();
    final prefs = await SharedPreferences.getInstance();
    enabled = prefs.getBool('local_reminders_enabled') ?? true;
    defaultMinutesBefore = prefs.getInt('default_reminder_minutes') ?? 60;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(
      android: android,
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    if (when.isBefore(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'deadlines',
          'Hackathon deadlines',
          channelDescription: 'Personal deadline reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  int taskNotificationId(String taskId) {
    final compact = taskId.replaceAll('-', '');
    return int.tryParse(
          compact.substring(0, compact.length < 8 ? compact.length : 8),
          radix: 16,
        ) ??
        taskId.hashCode.abs();
  }

  Future<void> setEnabled(bool value) async {
    enabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('local_reminders_enabled', value);
    if (!value) await _plugin.cancelAll();
  }

  Future<void> setDefaultMinutesBefore(int value) async {
    defaultMinutesBefore = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('default_reminder_minutes', value);
  }

  Future<void> scheduleTask({
    required String taskId,
    required String title,
    required DateTime dueAt,
    required int minutesBefore,
  }) async {
    final id = taskNotificationId(taskId);
    final overdueId = id ^ 0x40000000;
    if (!enabled) {
      await _plugin.cancel(id);
      await _plugin.cancel(overdueId);
      return;
    }
    if (minutesBefore <= 0) {
      await _plugin.cancel(id);
    } else {
      await schedule(
        id: id,
        title: 'HackMate deadline',
        body: title,
        when: dueAt.subtract(Duration(minutes: minutesBefore)),
      );
    }
    await schedule(
      id: overdueId,
      title: 'Task overdue',
      body: 'Still pending: $title',
      when: dueAt.add(const Duration(hours: 1)),
    );
  }

  Future<void> cancelTask(String taskId) async {
    final id = taskNotificationId(taskId);
    await _plugin.cancel(id);
    await _plugin.cancel(id ^ 0x40000000);
  }

  Future<void> cancel(int id) => _plugin.cancel(id);
}
