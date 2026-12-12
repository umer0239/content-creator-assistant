import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../core/app_strings.dart';
import '../data/repositories.dart';

class Notifs {
  Notifs._();
  static final instance = Notifs._();
  final _p = FlutterLocalNotificationsPlugin();
  bool _ok = false;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
      } catch (_) {}
      await _p.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ));
      _ok = true;
    } catch (_) {
      _ok = false;
    }
  }

  Future<void> requestPermission() async {
    if (!_ok) return;
    try {
      await _p
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _p
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {}
  }

  /// Re-creates every pending reminder from the database (cheap, idempotent).
  Future<void> sync() async {
    if (!_ok) return;
    try {
      await _p.cancelAll();
      final st = await Repo.settings.all();
      if ((st['reminders'] ?? '1') != '1') return;
      final lead = int.tryParse(st['lead_min'] ?? '') ?? 60;
      final lang = st['lang'] ?? 'en';
      final now = DateTime.now();
      for (final p in await Repo.projects.all()) {
        if (p.published || p.publishAt == null) continue;
        final when = DateTime.fromMillisecondsSinceEpoch(p.publishAt!).subtract(Duration(minutes: lead));
        if (when.isBefore(now)) continue;
        await _p.zonedSchedule(
          p.id!,
          S.get(lang, 'notif_title'),
          '${p.title} — ${S.get(lang, 'notif_body')}',
          tz.TZDateTime.from(when, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails('publish', 'Publish reminders',
                importance: Importance.high, priority: Priority.high),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (_) {}
  }
}
