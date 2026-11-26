import 'package:isar_community/isar.dart';

import 'models/maintenance_record.dart';

class MaintenanceRepository {
  MaintenanceRepository(this._isar);

  final Isar _isar;

  Stream<List<MaintenanceRecord>> watchByCar(int carId) {
    return _isar.maintenanceRecords
        .filter()
        .carIdEqualTo(carId)
        .watchLazy(fireImmediately: true)
        .map((_) => readByCar(carId));
  }

  List<MaintenanceRecord> readByCar(int carId) {
    final records = _isar.maintenanceRecords
        .filter()
        .carIdEqualTo(carId)
        .findAllSync();
    return _latestFirst(records);
  }

  Future<List<MaintenanceRecord>> byCar(int carId) async => readByCar(carId);

  MaintenanceRecord? readById(int id) => _isar.maintenanceRecords.getSync(id);

  List<MaintenanceRecord> _latestFirst(List<MaintenanceRecord> records) {
    final copy = [...records]
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        if (byDate != 0) return byDate;
        return b.mileageKm.compareTo(a.mileageKm);
      });
    return copy;
  }
}
