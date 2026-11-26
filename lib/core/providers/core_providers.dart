import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/cars/data/car_repository.dart';
import '../../features/cars/data/car_summary_repository.dart';
import '../../features/cars/data/models/car.dart';
import '../../features/cars/domain/car_summary.dart';
import '../../features/expenses/data/expense_log.dart';
import '../../features/expenses/data/expense_repository.dart';
import '../../features/expenses/data/models/expense.dart';
import '../../features/maintenance/data/maintenance_repository.dart';
import '../../features/maintenance/data/maintenance_log.dart';
import '../../features/maintenance/data/models/maintenance_record.dart';
import '../../features/reminders/data/mileage_alerts.dart';
import '../../features/reminders/data/models/reminder.dart';
import '../../features/reminders/data/reminder_notifications.dart';
import '../../features/reminders/data/reminder_repository.dart';
import '../../features/settings/data/backup_store.dart';
import '../../features/settings/data/database_export.dart';
import '../../features/settings/data/models/app_settings.dart';
import '../../features/settings/data/settings_repository.dart';

final isarProvider = Provider<Isar>((ref) {
  throw StateError('База данных не инициализирована');
});

final carRepositoryProvider = Provider<CarRepository>((ref) {
  return CarRepository(ref.watch(isarProvider));
});

final maintenanceRepositoryProvider = Provider<MaintenanceRepository>((ref) {
  return MaintenanceRepository(ref.watch(isarProvider));
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(ref.watch(isarProvider));
});

final expenseLogProvider = Provider<ExpenseLog>((ref) {
  return ExpenseLog(ref.watch(isarProvider));
});

final expensesByCarProvider = StreamProvider.autoDispose
    .family<List<Expense>, int>((ref, carId) {
      return ref.watch(expenseRepositoryProvider).watchByCar(carId);
    });

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepository(ref.watch(isarProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(isarProvider));
});

final reminderNotificationsProvider = Provider<ReminderNotifications>((ref) {
  return PluginReminderNotifications();
});

final maintenanceLogProvider = Provider<MaintenanceLog>((ref) {
  return MaintenanceLog(
    ref.watch(isarProvider),
    ref.watch(reminderNotificationsProvider),
  );
});

final mileageAlertsProvider = Provider<MileageAlerts>((ref) {
  return MileageAlerts(
    ref.watch(isarProvider),
    ref.watch(reminderNotificationsProvider),
  );
});

final maintenanceByCarProvider = StreamProvider.autoDispose
    .family<List<MaintenanceRecord>, int>((ref, carId) {
      return ref.watch(maintenanceRepositoryProvider).watchByCar(carId);
    });

final remindersByCarProvider = StreamProvider.autoDispose
    .family<List<Reminder>, int>((ref, carId) {
      return ref.watch(reminderRepositoryProvider).watchByCar(carId);
    });

final carSummaryRepositoryProvider = Provider<CarSummaryRepository>((ref) {
  return CarSummaryRepository(
    cars: ref.watch(carRepositoryProvider),
    maintenance: ref.watch(maintenanceRepositoryProvider),
    expenses: ref.watch(expenseRepositoryProvider),
    reminders: ref.watch(reminderRepositoryProvider),
  );
});

final carsProvider = StreamProvider<List<Car>>((ref) {
  return ref.watch(carRepositoryProvider).watchAll();
});

final carProvider = StreamProvider.autoDispose.family<Car?, int>((ref, id) {
  return ref.watch(carRepositoryProvider).watchById(id);
});

final carSummaryProvider = StreamProvider.autoDispose.family<CarSummary?, int>((
  ref,
  id,
) {
  return ref.watch(carSummaryRepositoryProvider).watch(id);
});

final appSettingsProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watch();
});

final themeModeProvider = Provider<ThemeMode>((ref) {
  final settings = ref.watch(appSettingsProvider).value;
  return switch (settings?.theme) {
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

final distanceUnitProvider = Provider<DistanceUnit>((ref) {
  return ref.watch(appSettingsProvider).value?.distanceUnit ?? DistanceUnit.km;
});

final databaseExportProvider = Provider<DatabaseExport>((ref) {
  return DatabaseExport(ref.watch(isarProvider));
});

final backupStoreProvider = Provider<BackupStore>((ref) {
  return BackupStore(ref.watch(isarProvider));
});
