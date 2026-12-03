import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'models.dart';

/// Local task reminders (Android). They are scheduled on the phone, so they
/// fire with the app closed and with no internet. On web they do nothing.
class Notifier {
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails('task_due', 'Task reminders',
        channelDescription: 'Reminders for task due dates',
        importance: Importance.high,
        priority: Priority.high),
  );

  static Future<void> init() async {
    if (!supported || _ready) return;
    try {
      tzdata.initializeTimeZones();
      final name = (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(name));
      await _p.initialize(
          settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      _ready = true;
    } catch (e) {
      debugPrint('Notifier init failed: $e');
    }
  }

  /// Asks for the Android 13+ notification permission. Returns true if allowed.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    await init();
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return (await a?.requestNotificationsPermission()) ?? false;
  }

  static Future<bool> enabled() async {
    if (!supported) return false;
    await init();
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return (await a?.areNotificationsEnabled()) ?? false;
  }

  static int _id(String taskId, int kind) => (taskId.hashCode & 0x3fffffff) * 2 + kind;

  /// Rebuilds all reminders: 9:00 the day before and 9:00 on the due day
  /// for every unfinished task with a future due date.
  static Future<int> sync(List<Idea> ideas) async {
    if (!supported) return 0;
    await init();
    if (!_ready) return 0;
    var n = 0;
    try {
      await _p.cancelAllPendingNotifications();
      final now = tz.TZDateTime.now(tz.local);
      for (final i in ideas) {
        for (final t in i.tasks) {
          if (t.done || t.dueAt == null) continue;
          final d = DateTime.fromMillisecondsSinceEpoch(t.dueAt!);
          final due = tz.TZDateTime(tz.local, d.year, d.month, d.day, 9);
          final before = due.subtract(const Duration(days: 1));
          for (final (at, kind, label) in [(before, 0, 'Due tomorrow'), (due, 1, 'Due today')]) {
            if (!at.isAfter(now)) continue;
            await _p.zonedSchedule(
              id: _id(t.id, kind),
              title: '$label: ${t.title}',
              body: i.name,
              scheduledDate: at,
              notificationDetails: _details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            );
            n++;
          }
        }
      }
    } catch (e) {
      debugPrint('Notifier sync failed: $e');
    }
    return n;
  }

  static Future<void> test() async {
    if (!supported) return;
    await init();
    await _p.show(id: 1, title: 'SeedRoad reminders work', body: 'You will get a nudge before each task is due.', notificationDetails: _details);
  }
}
