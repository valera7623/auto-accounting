import 'package:auto_accounting/features/cars/data/models/car.dart';
import 'package:auto_accounting/features/maintenance/data/maintenance_log.dart';
import 'package:auto_accounting/features/maintenance/data/models/maintenance_record.dart';
import 'package:auto_accounting/features/maintenance/domain/service_entry.dart';
import 'package:auto_accounting/features/reminders/data/models/reminder.dart';
import 'package:auto_accounting/features/settings/data/models/app_settings.dart';
import 'package:auto_accounting/features/reminders/data/reminder_notifications.dart';
import 'package:auto_accounting/shared/format/money_input.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'support/test_database.dart';

void main() {
  test('пустая сумма считается нулём, запятая — копейками', () {
    expect(parseMoneyToMinor(''), 0);
    expect(parseMoneyToMinor('1 250'), 125000);
    expect(parseMoneyToMinor('12,5'), 1250);
    expect(parseMoneyToMinor('-1'), isNull);
    expect(formatMoneyInput(1250), '12,50');
    expect(formatMoneyInput(0), '');
  });

  test('запись сохраняет работу, напоминание и поднимает пробег', () async {
    final isar = await openTestDatabase();
    final notifications = _RecordingNotifications();
    final log = MaintenanceLog(isar, notifications);
    addTearDown(() => isar.close(deleteFromDisk: true));

    final carId = isar.writeTxnSync(
      () => isar.cars.putSync(
        Car()
          ..brand = 'Kia'
          ..model = 'Rio'
          ..year = 2020
          ..mileageKm = 10000,
      ),
    );

    final recordId = await log.save(
      ServiceEntry(
        carId: carId,
        type: MaintenanceType.oil,
        date: DateTime(2026, 10, 2),
        mileageKm: 42000,
        costMinor: 350000,
        reminder: const NextServiceReminder.mileage(52000),
      ),
    );

    expect(isar.cars.getSync(carId)!.mileageKm, 42000);
    final record = isar.maintenanceRecords.getSync(recordId)!;
    expect(record.type, MaintenanceType.oil);
    expect(record.costMinor, 350000);
    final reminder = isar.reminders
        .filter()
        .maintenanceRecordIdEqualTo(recordId)
        .findFirstSync()!;
    expect(reminder.dueMileageKm, 52000);
    expect(reminder.title, 'Замена масла');
    expect(notifications.shown, isEmpty);

    await log.save(
      ServiceEntry(
        recordId: recordId,
        carId: carId,
        type: MaintenanceType.oil,
        date: DateTime(2026, 10, 2),
        mileageKm: 42000,
        costMinor: 350000,
        reminder: NextServiceReminder.date(DateTime(2027, 10, 2)),
      ),
    );
    final updated = isar.reminders
        .filter()
        .maintenanceRecordIdEqualTo(recordId)
        .findAllSync();
    expect(updated, hasLength(1));
    expect(updated.single.kind, ReminderKind.date);
    expect(notifications.scheduled, isNotEmpty);

    final photo = await log.deleteRecord(recordId);
    expect(photo, isNull);
    expect(isar.maintenanceRecords.getSync(recordId), isNull);
    expect(
      isar.reminders
          .filter()
          .maintenanceRecordIdEqualTo(recordId)
          .findAllSync(),
      isEmpty,
    );
    expect(notifications.cancelled, isNotEmpty);
  });
}

class _RecordingNotifications implements ReminderNotifications {
  final shown = <int>[];
  final scheduled = <int>[];
  final cancelled = <int>[];

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
  }

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> publish(
    Reminder reminder, {
    required int currentMileage,
    DistanceUnit unit = DistanceUnit.km,
  }) async {
    final id = reminder.notificationId ?? reminder.id;
    if (reminder.kind == ReminderKind.date) {
      scheduled.add(id);
      return;
    }
    final due = reminder.dueMileageKm;
    if (due != null && currentMileage >= due) shown.add(id);
  }
}
