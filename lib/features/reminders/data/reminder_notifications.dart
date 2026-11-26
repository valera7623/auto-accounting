import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../shared/format/app_format.dart';
import '../../settings/data/models/app_settings.dart';
import '../data/models/reminder.dart';

/// Локальные уведомления. Ошибки платформы не мешают сохранить запись.
abstract class ReminderNotifications {
  Future<void> publish(
    Reminder reminder, {
    required int currentMileage,
    DistanceUnit unit = DistanceUnit.km,
  });

  Future<void> cancel(int id);

  Future<void> cancelAll();
}

class PluginReminderNotifications implements ReminderNotifications {
  PluginReminderNotifications({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  var _ready = false;

  Future<void> initialize() async {
    if (_ready) return;
    try {
      tz_data.initializeTimeZones();
      _useLocalOffset();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          macOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          linux: LinuxInitializationSettings(defaultActionName: 'Открыть'),
          windows: WindowsInitializationSettings(
            appName: 'Авто-учёт',
            appUserModelId: 'ru.autouchet.auto_accounting',
            guid: '5f0c1a7e-6b3d-4e1a-9c4b-2a8e7d0f6b21',
          ),
        ),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  @override
  Future<void> cancel(int id) async {
    if (id <= 0) return;
    try {
      await initialize();
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  @override
  Future<void> cancelAll() async {
    try {
      await initialize();
      await _plugin.cancelAll();
    } catch (_) {}
  }

  @override
  Future<void> publish(
    Reminder reminder, {
    required int currentMileage,
    DistanceUnit unit = DistanceUnit.km,
  }) async {
    final id = reminder.notificationId ?? reminder.id;
    if (id <= 0) return;
    await cancel(id);
    if (reminder.isCompleted) return;

    try {
      await initialize();
      await _requestPermission();
      final details = _details();
      if (reminder.kind == ReminderKind.date) {
        final due = reminder.dueDate?.toLocal();
        if (due == null) return;
        final when = DateTime(due.year, due.month, due.day, 9);
        final body = 'Срок: ${reminder.title}';
        if (!when.isAfter(DateTime.now())) {
          await _plugin.show(
            id: id,
            title: 'Авто-учёт',
            body: body,
            notificationDetails: details,
          );
          return;
        }
        await _plugin.zonedSchedule(
          id: id,
          title: 'Авто-учёт',
          body: body,
          scheduledDate: tz.TZDateTime(
            tz.local,
            when.year,
            when.month,
            when.day,
            when.hour,
          ),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        return;
      }

      final dueMileage = reminder.dueMileageKm;
      if (dueMileage == null || currentMileage < dueMileage) return;
      await _plugin.show(
        id: id,
        title: 'Авто-учёт',
        body:
            '${reminder.title}. Пробег достиг ${formatMileage(dueMileage, unit: unit)}',
        notificationDetails: details,
      );
    } catch (_) {}
  }

  Future<void> _requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    await _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  NotificationDetails _details() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        'reminders',
        'Напоминания',
        channelDescription: 'Напоминания по пробегу и дате',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
      linux: LinuxNotificationDetails(),
      windows: WindowsNotificationDetails(),
    );
  }

  void _useLocalOffset() {
    final offset = DateTime.now().timeZoneOffset;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == offset) {
        tz.setLocalLocation(location);
        return;
      }
    }
  }
}
