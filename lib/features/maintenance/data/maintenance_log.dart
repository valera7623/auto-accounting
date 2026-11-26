import 'package:isar_community/isar.dart';

import '../../cars/data/models/car.dart';
import '../../settings/data/models/app_settings.dart';
import '../../reminders/data/models/reminder.dart';
import '../../reminders/data/reminder_notifications.dart';
import '../domain/service_entry.dart';
import 'models/maintenance_record.dart';

/// Сохраняет работу и связанное напоминание одной транзакцией.
class MaintenanceLog {
  MaintenanceLog(this._isar, this._notifications);

  final Isar _isar;
  final ReminderNotifications _notifications;

  Future<int> save(ServiceEntry entry) async {
    final previousNotificationIds = <int>[];
    late final int recordId;
    Reminder? savedReminder;

    _isar.writeTxnSync(() {
      final existing = entry.recordId == null
          ? null
          : _isar.maintenanceRecords.getSync(entry.recordId!);
      final record = MaintenanceRecord()
        ..carId = entry.carId
        ..type = entry.type
        ..customTitle = _blankToNull(entry.customTitle)
        ..date = _dateOnly(entry.date)
        ..mileageKm = entry.mileageKm
        ..costMinor = entry.costMinor
        ..comment = _blankToNull(entry.comment)
        ..receiptPhotoPath = entry.receiptPhotoPath
        ..createdAt = existing?.createdAt ?? DateTime.now();
      if (entry.recordId != null) record.id = entry.recordId!;
      recordId = _isar.maintenanceRecords.putSync(record);

      final car = _isar.cars.getSync(entry.carId);
      if (car != null && entry.mileageKm > car.mileageKm) {
        car.mileageKm = entry.mileageKm;
        car.updatedAt = DateTime.now();
        _isar.cars.putSync(car);
      }

      final linked = _isar.reminders
          .filter()
          .maintenanceRecordIdEqualTo(recordId)
          .findAllSync();
      final reminder = entry.reminder;
      if (reminder == null) {
        for (final item in linked) {
          if (item.notificationId != null) {
            previousNotificationIds.add(item.notificationId!);
          }
          _isar.reminders.deleteSync(item.id);
        }
        return;
      }

      final kept = linked.isEmpty ? Reminder() : linked.first;
      for (final extra in linked.skip(1)) {
        if (extra.notificationId != null) {
          previousNotificationIds.add(extra.notificationId!);
        }
        _isar.reminders.deleteSync(extra.id);
      }

      kept
        ..carId = entry.carId
        ..title = entry.title
        ..kind = reminder.kind
        ..source = ReminderSource.maintenance
        ..dueMileageKm = reminder.dueMileageKm
        ..dueDate = reminder.dueDate == null
            ? null
            : _dateOnly(reminder.dueDate!)
        ..maintenanceRecordId = recordId
        ..isCompleted = false
        ..notified = false;
      final reminderId = _isar.reminders.putSync(kept);
      kept.notificationId = reminderId;
      _isar.reminders.putSync(kept);
      savedReminder = _isar.reminders.getSync(reminderId);
    });

    for (final id in previousNotificationIds) {
      if (savedReminder?.notificationId != id) await _notifications.cancel(id);
    }
    final reminder = savedReminder;
    if (reminder != null) {
      final mileage =
          _isar.cars.getSync(entry.carId)?.mileageKm ?? entry.mileageKm;
      final unit =
          _isar.appSettings.getSync(0)?.distanceUnit ?? DistanceUnit.km;
      await _notifications.publish(
        reminder,
        currentMileage: mileage,
        unit: unit,
      );
      if (reminder.kind == ReminderKind.mileage &&
          reminder.dueMileageKm != null &&
          mileage >= reminder.dueMileageKm!) {
        _isar.writeTxnSync(() {
          final current = _isar.reminders.getSync(reminder.id);
          if (current == null) return;
          current.notified = true;
          _isar.reminders.putSync(current);
        });
      }
    }
    return recordId;
  }

  Future<String?> deleteRecord(int recordId) async {
    String? photoPath;
    final notificationIds = <int>[];
    _isar.writeTxnSync(() {
      final record = _isar.maintenanceRecords.getSync(recordId);
      photoPath = record?.receiptPhotoPath;
      final linked = _isar.reminders
          .filter()
          .maintenanceRecordIdEqualTo(recordId)
          .findAllSync();
      for (final reminder in linked) {
        if (reminder.notificationId != null) {
          notificationIds.add(reminder.notificationId!);
        }
        _isar.reminders.deleteSync(reminder.id);
      }
      if (record != null) _isar.maintenanceRecords.deleteSync(recordId);
    });
    for (final id in notificationIds) {
      await _notifications.cancel(id);
    }
    return photoPath;
  }

  Future<void> completeReminder(int reminderId) async {
    int? notificationId;
    _isar.writeTxnSync(() {
      final reminder = _isar.reminders.getSync(reminderId);
      if (reminder == null) return;
      reminder.isCompleted = true;
      notificationId = reminder.notificationId;
      _isar.reminders.putSync(reminder);
    });
    if (notificationId != null) await _notifications.cancel(notificationId!);
  }
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}

DateTime _dateOnly(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}
