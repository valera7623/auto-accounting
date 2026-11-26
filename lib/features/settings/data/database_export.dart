import 'package:isar_community/isar.dart';

import '../../cars/data/models/car.dart';
import '../../expenses/data/models/expense.dart';
import '../../maintenance/data/models/maintenance_record.dart';
import '../../reminders/data/models/reminder.dart';
import 'models/app_settings.dart';
import '../domain/data_export.dart';

class DatabaseExport {
  DatabaseExport(this._isar);

  final Isar _isar;

  ExportSnapshot snapshot({DateTime? exportedAt}) {
    return ExportSnapshot(
      exportedAt: exportedAt ?? DateTime.now(),
      cars: _isar.cars.where().findAllSync(),
      maintenance: _isar.maintenanceRecords.where().findAllSync(),
      expenses: _isar.expenses.where().findAllSync(),
      reminders: _isar.reminders.where().findAllSync(),
      settings: _isar.appSettings.getSync(0) ?? AppSettings(),
    );
  }

  String json({DateTime? exportedAt}) =>
      exportJson(snapshot(exportedAt: exportedAt));

  String csv({DateTime? exportedAt}) =>
      exportCsv(snapshot(exportedAt: exportedAt));
}
