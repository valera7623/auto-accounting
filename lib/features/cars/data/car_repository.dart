import 'package:isar_community/isar.dart';

import '../../expenses/data/models/expense.dart';
import '../../maintenance/data/models/maintenance_record.dart';
import '../../reminders/data/models/reminder.dart';
import '../../settings/data/models/app_settings.dart';
import 'models/car.dart';

class CarRepository {
  CarRepository(this._isar);

  final Isar _isar;

  Stream<List<Car>> watchAll() {
    return _isar.cars.watchLazy(fireImmediately: true).map((_) => readAll());
  }

  Stream<Car?> watchById(int id) {
    return _isar.cars
        .watchObjectLazy(id, fireImmediately: true)
        .map((_) => readById(id));
  }

  List<Car> readAll() {
    final cars = _isar.cars.where().findAllSync();
    cars.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return cars;
  }

  Car? readById(int id) => _isar.cars.getSync(id);

  Future<Car?> getById(int id) async => readById(id);

  Future<int> save(Car car) {
    car.updatedAt = DateTime.now();
    return _isar.writeTxn(() => _isar.cars.put(car));
  }

  Future<void> updateMileage(int id, int mileageKm) {
    return _isar.writeTxn(() async {
      final car = await _isar.cars.get(id);
      if (car == null) return;
      car.mileageKm = mileageKm;
      car.updatedAt = DateTime.now();
      await _isar.cars.put(car);
    });
  }

  /// Удаляет автомобиль вместе с его работами, расходами и напоминаниями.
  /// Возвращает относительный путь фото, чтобы интерфейс мог удалить файл.
  Future<String?> delete(int id) {
    return _isar.writeTxn(() async {
      final car = await _isar.cars.get(id);
      await _isar.maintenanceRecords.filter().carIdEqualTo(id).deleteAll();
      await _isar.expenses.filter().carIdEqualTo(id).deleteAll();
      await _isar.reminders.filter().carIdEqualTo(id).deleteAll();
      await _isar.cars.delete(id);
      final settings = await _isar.appSettings.get(0);
      if (settings?.selectedCarId == id) {
        settings!.selectedCarId = null;
        await _isar.appSettings.put(settings);
      }
      return car?.photoPath;
    });
  }
}
