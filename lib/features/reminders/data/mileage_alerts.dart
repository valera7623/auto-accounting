import 'package:isar_community/isar.dart';

import '../../cars/data/models/car.dart';
import '../../settings/data/models/app_settings.dart';
import 'models/reminder.dart';
import 'reminder_notifications.dart';

/// Показывает напоминания по пробегу, когда одометр дошёл до срока.
class MileageAlerts {
  MileageAlerts(this._isar, this._notifications);

  final Isar _isar;
  final ReminderNotifications _notifications;

  Future<void> publishAll() async {
    for (final car in _isar.cars.where().findAllSync()) {
      await publishForCar(car.id);
    }
  }

  Future<void> publishForCar(int carId) async {
    final car = _isar.cars.getSync(carId);
    if (car == null) return;
    final unit = _isar.appSettings.getSync(0)?.distanceUnit ?? DistanceUnit.km;

    final reminders = _isar.reminders
        .filter()
        .carIdEqualTo(carId)
        .findAllSync();
    for (final reminder in reminders) {
      if (reminder.isCompleted || reminder.notified) continue;
      if (reminder.kind != ReminderKind.mileage) continue;
      final due = reminder.dueMileageKm;
      if (due == null || car.mileageKm < due) continue;

      await _notifications.publish(
        reminder,
        currentMileage: car.mileageKm,
        unit: unit,
      );
      _isar.writeTxnSync(() {
        final current = _isar.reminders.getSync(reminder.id);
        if (current == null) return;
        current.notified = true;
        _isar.reminders.putSync(current);
      });
    }
  }
}
