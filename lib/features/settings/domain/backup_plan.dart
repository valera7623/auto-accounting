import '../../cars/data/models/car.dart';
import '../../expenses/data/models/expense.dart';
import '../../maintenance/data/models/maintenance_record.dart';
import '../../reminders/data/models/reminder.dart';
import '../data/models/app_settings.dart';
import 'backup_format.dart';
import 'data_export.dart';

enum ImportMode { replace, merge }

class ImportResult {
  const ImportResult({
    required this.cars,
    required this.maintenance,
    required this.expenses,
    required this.reminders,
    required this.skipped,
    this.photosIncomplete = false,
  });

  final int cars;
  final int maintenance;
  final int expenses;
  final int reminders;
  final int skipped;
  final bool photosIncomplete;

  ImportResult withPhotoWarning() {
    return ImportResult(
      cars: cars,
      maintenance: maintenance,
      expenses: expenses,
      reminders: reminders,
      skipped: skipped,
      photosIncomplete: true,
    );
  }
}

class ImportPlan {
  const ImportPlan({
    required this.cars,
    required this.maintenance,
    required this.expenses,
    required this.reminders,
    required this.settings,
    required this.replaceExisting,
    required this.skipped,
    required this.photoPaths,
  });

  final List<Car> cars;
  final List<MaintenanceRecord> maintenance;
  final List<Expense> expenses;
  final List<Reminder> reminders;
  final AppSettings? settings;
  final bool replaceExisting;
  final int skipped;
  final Set<String> photoPaths;

  ImportResult get result => ImportResult(
    cars: cars.length,
    maintenance: maintenance.length,
    expenses: expenses.length,
    reminders: reminders.length,
    skipped: skipped,
  );
}

ImportPlan planImport({
  required ExportSnapshot current,
  required ExportSnapshot incoming,
  required ImportMode mode,
}) {
  if (mode == ImportMode.replace) return planReplace(incoming);
  return planMerge(current: current, incoming: incoming);
}

ImportPlan planReplace(ExportSnapshot incoming) {
  final carIds = incoming.cars.map((car) => car.id).toSet();
  final settings = _copySettings(incoming.settings);
  if (settings.selectedCarId != null &&
      !carIds.contains(settings.selectedCarId)) {
    settings.selectedCarId = null;
  }
  return ImportPlan(
    cars: [for (final car in incoming.cars) _copyCar(car)],
    maintenance: [
      for (final record in incoming.maintenance) _copyMaintenance(record),
    ],
    expenses: [for (final expense in incoming.expenses) _copyExpense(expense)],
    reminders: [
      for (final reminder in incoming.reminders) _copyReminder(reminder),
    ],
    settings: settings,
    replaceExisting: true,
    skipped: 0,
    photoPaths: photoPathsOf(incoming),
  );
}

ImportPlan planMerge({
  required ExportSnapshot current,
  required ExportSnapshot incoming,
}) {
  final cars = <Car>[];
  final maintenance = <MaintenanceRecord>[];
  final expenses = <Expense>[];
  final reminders = <Reminder>[];
  var skipped = 0;

  final carIdMap = <int, int>{};
  final knownCars = [...current.cars];
  for (final incomingCar in incoming.cars) {
    final sameId = knownCars.where((car) => car.id == incomingCar.id);
    if (sameId.isNotEmpty) {
      carIdMap[incomingCar.id] = sameId.first.id;
      skipped++;
      continue;
    }
    final sameKey = knownCars.where((car) => _sameCar(car, incomingCar));
    if (sameKey.isNotEmpty) {
      carIdMap[incomingCar.id] = sameKey.first.id;
      skipped++;
      continue;
    }
    final copy = _copyCar(incomingCar);
    cars.add(copy);
    knownCars.add(copy);
    carIdMap[incomingCar.id] = copy.id;
  }

  final recordIdMap = <int, int>{};
  final knownMaintenance = [...current.maintenance];
  for (final incomingRecord in incoming.maintenance) {
    final mappedCar = carIdMap[incomingRecord.carId];
    if (mappedCar == null) {
      skipped++;
      continue;
    }
    final copy = _copyMaintenance(incomingRecord)..carId = mappedCar;
    final sameId = knownMaintenance.where((record) => record.id == copy.id);
    if (sameId.isNotEmpty) {
      recordIdMap[incomingRecord.id] = sameId.first.id;
      skipped++;
      continue;
    }
    final sameKey = knownMaintenance.where(
      (record) => _sameMaintenance(record, copy),
    );
    if (sameKey.isNotEmpty) {
      recordIdMap[incomingRecord.id] = sameKey.first.id;
      skipped++;
      continue;
    }
    maintenance.add(copy);
    knownMaintenance.add(copy);
    recordIdMap[incomingRecord.id] = copy.id;
  }

  final knownExpenses = [...current.expenses];
  for (final incomingExpense in incoming.expenses) {
    final mappedCar = carIdMap[incomingExpense.carId];
    if (mappedCar == null) {
      skipped++;
      continue;
    }
    final copy = _copyExpense(incomingExpense)..carId = mappedCar;
    if (knownExpenses.any(
      (expense) => expense.id == copy.id || _sameExpense(expense, copy),
    )) {
      skipped++;
      continue;
    }
    expenses.add(copy);
    knownExpenses.add(copy);
  }

  final knownReminders = [...current.reminders];
  for (final incomingReminder in incoming.reminders) {
    final mappedCar = carIdMap[incomingReminder.carId];
    if (mappedCar == null) {
      skipped++;
      continue;
    }
    final copy = _copyReminder(incomingReminder)..carId = mappedCar;
    final linked = copy.maintenanceRecordId;
    if (linked != null) {
      copy.maintenanceRecordId = recordIdMap[linked];
    }
    if (knownReminders.any(
      (reminder) => reminder.id == copy.id || _sameReminder(reminder, copy),
    )) {
      skipped++;
      continue;
    }
    reminders.add(copy);
    knownReminders.add(copy);
  }

  final inserted = ExportSnapshot(
    exportedAt: incoming.exportedAt,
    cars: cars,
    maintenance: maintenance,
    expenses: expenses,
    reminders: reminders,
    settings: incoming.settings,
  );

  return ImportPlan(
    cars: cars,
    maintenance: maintenance,
    expenses: expenses,
    reminders: reminders,
    settings: null,
    replaceExisting: false,
    skipped: skipped,
    photoPaths: photoPathsOf(inserted),
  );
}

bool _sameCar(Car left, Car right) {
  return left.brand.trim().toLowerCase() == right.brand.trim().toLowerCase() &&
      left.model.trim().toLowerCase() == right.model.trim().toLowerCase() &&
      left.year == right.year &&
      (left.licensePlate ?? '').trim().toUpperCase() ==
          (right.licensePlate ?? '').trim().toUpperCase();
}

bool _sameMaintenance(MaintenanceRecord left, MaintenanceRecord right) {
  return left.carId == right.carId &&
      left.type == right.type &&
      _sameDay(left.date, right.date) &&
      left.mileageKm == right.mileageKm &&
      (left.customTitle ?? '').trim().toLowerCase() ==
          (right.customTitle ?? '').trim().toLowerCase();
}

bool _sameExpense(Expense left, Expense right) {
  return left.carId == right.carId &&
      left.category == right.category &&
      _sameDay(left.date, right.date) &&
      left.amountMinor == right.amountMinor &&
      left.mileageKm == right.mileageKm &&
      left.liters == right.liters;
}

bool _sameReminder(Reminder left, Reminder right) {
  return left.carId == right.carId &&
      left.title.trim().toLowerCase() == right.title.trim().toLowerCase() &&
      left.kind == right.kind &&
      left.dueMileageKm == right.dueMileageKm &&
      _sameOptionalDay(left.dueDate, right.dueDate) &&
      left.maintenanceRecordId == right.maintenanceRecordId;
}

bool _sameDay(DateTime left, DateTime right) {
  final a = left.toLocal();
  final b = right.toLocal();
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

bool _sameOptionalDay(DateTime? left, DateTime? right) {
  if (left == null || right == null) return left == null && right == null;
  return _sameDay(left, right);
}

Car _copyCar(Car car) {
  return Car()
    ..id = car.id
    ..brand = car.brand
    ..model = car.model
    ..year = car.year
    ..licensePlate = car.licensePlate
    ..mileageKm = car.mileageKm
    ..photoPath = car.photoPath
    ..createdAt = car.createdAt
    ..updatedAt = car.updatedAt;
}

MaintenanceRecord _copyMaintenance(MaintenanceRecord record) {
  return MaintenanceRecord()
    ..id = record.id
    ..carId = record.carId
    ..type = record.type
    ..customTitle = record.customTitle
    ..date = record.date
    ..mileageKm = record.mileageKm
    ..costMinor = record.costMinor
    ..comment = record.comment
    ..receiptPhotoPath = record.receiptPhotoPath
    ..createdAt = record.createdAt;
}

Expense _copyExpense(Expense expense) {
  return Expense()
    ..id = expense.id
    ..carId = expense.carId
    ..category = expense.category
    ..date = expense.date
    ..amountMinor = expense.amountMinor
    ..mileageKm = expense.mileageKm
    ..liters = expense.liters
    ..comment = expense.comment
    ..receiptPhotoPath = expense.receiptPhotoPath
    ..createdAt = expense.createdAt;
}

Reminder _copyReminder(Reminder reminder) {
  return Reminder()
    ..id = reminder.id
    ..carId = reminder.carId
    ..title = reminder.title
    ..kind = reminder.kind
    ..source = reminder.source
    ..dueMileageKm = reminder.dueMileageKm
    ..dueDate = reminder.dueDate
    ..maintenanceRecordId = reminder.maintenanceRecordId
    ..isCompleted = reminder.isCompleted
    ..notified = reminder.notified
    ..notificationId = reminder.notificationId ?? reminder.id
    ..createdAt = reminder.createdAt;
}

AppSettings _copySettings(AppSettings settings) {
  return AppSettings()
    ..theme = settings.theme
    ..distanceUnit = settings.distanceUnit
    ..selectedCarId = settings.selectedCarId;
}
