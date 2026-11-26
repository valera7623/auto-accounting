import '../../expenses/data/models/expense.dart';
import '../../maintenance/data/models/maintenance_record.dart';
import '../../reminders/data/models/reminder.dart';
import '../../reminders/domain/reminder_schedule.dart';
import '../../statistics/domain/fuel_consumption.dart';
import '../data/models/car.dart';

/// Краткая сводка выбранного автомобиля для главного экрана.
class CarSummary {
  const CarSummary({
    required this.car,
    required this.monthExpenseMinor,
    required this.yearExpenseMinor,
    required this.lastMaintenance,
    required this.activeReminderCount,
    required this.nextReminder,
    required this.averageFuelLPer100Km,
    required this.asOf,
  });

  final Car car;
  final int monthExpenseMinor;
  final int yearExpenseMinor;
  final MaintenanceRecord? lastMaintenance;
  final int activeReminderCount;
  final Reminder? nextReminder;
  final double? averageFuelLPer100Km;
  final DateTime asOf;
}

CarSummary? buildCarSummary({
  required Car? car,
  required List<MaintenanceRecord> maintenance,
  required List<Expense> expenses,
  required List<Reminder> reminders,
  DateTime? now,
}) {
  if (car == null) return null;

  final asOf = now ?? DateTime.now();
  final monthExpenses = expenses.where(
    (expense) => _sameMonth(expense.date, asOf),
  );
  final yearExpenses = expenses.where(
    (expense) => expense.date.toLocal().year == asOf.year,
  );

  final history = [...maintenance]..sort(_latestMaintenanceFirst);
  final activeReminders = reminders.where((reminder) => !reminder.isCompleted);

  return CarSummary(
    car: car,
    monthExpenseMinor: monthExpenses.fold(
      0,
      (sum, expense) => sum + expense.amountMinor,
    ),
    yearExpenseMinor: yearExpenses.fold(
      0,
      (sum, expense) => sum + expense.amountMinor,
    ),
    lastMaintenance: history.isEmpty ? null : history.first,
    activeReminderCount: activeReminders.length,
    nextReminder: mostUrgentReminder(
      reminders,
      mileageKm: car.mileageKm,
      now: asOf,
    ),
    averageFuelLPer100Km: averageFuelConsumption(expenses),
    asOf: asOf,
  );
}

bool _sameMonth(DateTime value, DateTime now) {
  final local = value.toLocal();
  return local.year == now.year && local.month == now.month;
}

int _latestMaintenanceFirst(MaintenanceRecord a, MaintenanceRecord b) {
  final byDate = b.date.compareTo(a.date);
  if (byDate != 0) return byDate;
  return b.mileageKm.compareTo(a.mileageKm);
}
