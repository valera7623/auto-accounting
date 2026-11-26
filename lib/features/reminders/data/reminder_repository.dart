import 'package:isar_community/isar.dart';

import 'models/reminder.dart';

class ReminderRepository {
  ReminderRepository(this._isar);

  final Isar _isar;

  Stream<List<Reminder>> watchByCar(int carId) {
    return _isar.reminders
        .filter()
        .carIdEqualTo(carId)
        .watchLazy(fireImmediately: true)
        .map((_) => readByCar(carId));
  }

  List<Reminder> readByCar(int carId) {
    return _isar.reminders.filter().carIdEqualTo(carId).findAllSync();
  }

  Future<List<Reminder>> byCar(int carId) async => readByCar(carId);

  Reminder? readForRecord(int recordId) {
    return _isar.reminders
        .filter()
        .maintenanceRecordIdEqualTo(recordId)
        .findFirstSync();
  }
}
