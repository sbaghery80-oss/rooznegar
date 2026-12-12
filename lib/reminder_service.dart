import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  ReminderService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static Future<void>? _initializing;

  static Future<void> initialize() {
    if (kIsWeb) return Future.value();
    return _initializing ??= _initializeOnce();
  }

  static Future<void> _initializeOnce() async {
    tz_data.initializeTimeZones();
    final zoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zoneName));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  static int _notificationId(String id) {
    final parsed = int.tryParse(id);
    if (parsed != null) return parsed.abs() % 2147483647;
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  static Future<void> schedule({
    required String id,
    required String title,
    required String body,
    required DateTime dateTime,
    required bool repeatYearly,
  }) async {
    if (kIsWeb) return;
    try {
      await initialize();
      var scheduled = dateTime;
      if (repeatYearly) {
        final now = DateTime.now();
        while (!scheduled.isAfter(now)) {
          scheduled = DateTime(
            scheduled.year + 1,
            scheduled.month,
            scheduled.day,
            scheduled.hour,
            scheduled.minute,
          );
        }
      } else if (!scheduled.isAfter(DateTime.now())) {
        await cancel(id);
        return;
      }

      await _plugin.zonedSchedule(
        _notificationId(id),
        title,
        body.isEmpty ? 'زمان رویداد ثبت‌شده فرا رسیده است.' : body,
        tz.TZDateTime.from(scheduled, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'rooznegar_reminders',
            'یادآورهای روزنگار',
            channelDescription: 'یادآوری رویدادها و برنامه‌های شخصی',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents:
            repeatYearly ? DateTimeComponents.dateAndTime : null,
      );
    } catch (_) {
      // The event remains saved even if the operating system denies notifications.
    }
  }

  static Future<void> cancel(String id) async {
    if (kIsWeb) return;
    try {
      await initialize();
      await _plugin.cancel(_notificationId(id));
    } catch (_) {}
  }
}
