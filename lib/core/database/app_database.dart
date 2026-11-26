import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/cars/data/models/car.dart';
import '../../features/expenses/data/models/expense.dart';
import '../../features/maintenance/data/models/maintenance_record.dart';
import '../../features/reminders/data/models/reminder.dart';
import '../../features/settings/data/models/app_settings.dart';

const databaseSchemas = <CollectionSchema<dynamic>>[
  CarSchema,
  MaintenanceRecordSchema,
  ExpenseSchema,
  ReminderSchema,
  AppSettingsSchema,
];

/// Открывает локальную базу. Данные остаются в каталоге приложения.
Future<Isar> openDatabase({
  String? directory,
  String name = 'auto_accounting',
}) async {
  final resolvedDirectory =
      directory ?? (await getApplicationDocumentsDirectory()).path;
  final existing = Isar.getInstance(name);
  if (existing != null && existing.isOpen) return existing;

  return Isar.open(
    databaseSchemas,
    directory: resolvedDirectory,
    name: name,
    inspector: false,
  );
}

/// Открывает выбранный автомобиль, если он ещё есть в базе.
Future<String> resolveInitialLocation(Isar isar) async {
  final selectedId = isar.appSettings.getSync(0)?.selectedCarId;
  if (selectedId == null) return '/cars';
  final car = isar.cars.getSync(selectedId);
  if (car == null) return '/cars';
  return '/cars/${car.id}';
}
