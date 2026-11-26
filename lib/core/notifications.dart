import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> initialize() async {
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android, iOS: DarwinInitializationSettings());
    await _plugin.initialize(settings);
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }
  Future<void> schedule({required int id, required String title, required String body, required DateTime when}) async {
    if (when.isBefore(DateTime.now())) return;
    await _plugin.zonedSchedule(id, title, body, tz.TZDateTime.from(when, tz.local),
      const NotificationDetails(android: AndroidNotificationDetails('deadlines', 'Hackathon deadlines', channelDescription: 'Personal deadline reminders', importance: Importance.high, priority: Priority.high), iOS: DarwinNotificationDetails()),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
  }
  Future<void> cancel(int id) => _plugin.cancel(id);
}
