import 'package:auto_accounting/features/cars/data/models/car.dart';
import 'package:auto_accounting/features/cars/domain/car_summary.dart';
import 'package:auto_accounting/features/expenses/data/models/expense.dart';
import 'package:auto_accounting/features/maintenance/data/models/maintenance_record.dart';
import 'package:auto_accounting/features/reminders/data/models/reminder.dart';
import 'package:auto_accounting/features/statistics/domain/fuel_consumption.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23);

  Car car() {
    return Car()
      ..id = 1
      ..brand = 'Toyota'
      ..model = 'Camry'
      ..year = 2018
      ..mileageKm = 42000;
  }

  test('считает расходы месяца и года и находит последнее ТО', () {
    final summary = buildCarSummary(
      car: car(),
      now: now,
      maintenance: [
        MaintenanceRecord()
          ..carId = 1
          ..type = MaintenanceType.oil
          ..date = DateTime(2026, 3, 1)
          ..mileageKm = 30000,
        MaintenanceRecord()
          ..carId = 1
          ..type = MaintenanceType.service
          ..date = DateTime(2026, 10, 2)
          ..mileageKm = 40000,
      ],
      expenses: [
        Expense()
          ..carId = 1
          ..category = ExpenseCategory.wash
          ..date = DateTime(2026, 11, 2)
          ..amountMinor = 150000,
        Expense()
          ..carId = 1
          ..category = ExpenseCategory.parking
          ..date = DateTime(2026, 1, 15)
          ..amountMinor = 40000,
      ],
      reminders: [
        Reminder()
          ..carId = 1
          ..title = 'Страховка'
          ..kind = ReminderKind.date
          ..source = ReminderSource.insurance
          ..dueDate = DateTime(2026, 12, 1),
        Reminder()
          ..carId = 1
          ..title = 'Замена масла'
          ..kind = ReminderKind.mileage
          ..source = ReminderSource.maintenance
          ..dueMileageKm = 42500,
      ],
    );

    expect(summary, isNotNull);
    expect(summary!.monthExpenseMinor, 150000);
    expect(summary.yearExpenseMinor, 190000);
    expect(summary.lastMaintenance?.type, MaintenanceType.service);
    expect(summary.activeReminderCount, 2);
    expect(summary.nextReminder?.title, 'Замена масла');
  });

  test('средний расход считается по заправкам после первой', () {
    final expenses = [
      Expense()
        ..category = ExpenseCategory.fuel
        ..date = DateTime(2026, 10, 1)
        ..amountMinor = 200000
        ..mileageKm = 10000
        ..liters = 40,
      Expense()
        ..category = ExpenseCategory.fuel
        ..date = DateTime(2026, 11, 1)
        ..amountMinor = 250000
        ..mileageKm = 11000
        ..liters = 50,
      Expense()
        ..category = ExpenseCategory.wash
        ..date = DateTime(2026, 11, 2)
        ..amountMinor = 50000,
    ];

    expect(averageFuelConsumption(expenses), 5);
    expect(averageFuelConsumption(expenses.take(1).toList()), isNull);
  });

  test('пустой гараж не даёт сводку', () {
    final summary = buildCarSummary(
      car: null,
      maintenance: const [],
      expenses: const [],
      reminders: const [],
    );
    expect(summary, isNull);
  });
}
