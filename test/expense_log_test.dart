import 'package:auto_accounting/features/cars/data/models/car.dart';
import 'package:auto_accounting/features/expenses/data/expense_log.dart';
import 'package:auto_accounting/features/expenses/data/models/expense.dart';
import 'package:auto_accounting/features/expenses/domain/expense_entry.dart';
import 'package:auto_accounting/features/statistics/domain/fuel_consumption.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'support/test_database.dart';

void main() {
  test(
    'заправка сохраняется, поднимает пробег и даёт средний расход',
    () async {
      final isar = await openTestDatabase();
      final log = ExpenseLog(isar);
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

      log.save(
        ExpenseEntry(
          carId: carId,
          category: ExpenseCategory.fuel,
          date: DateTime(2026, 10, 1),
          amountMinor: 200000,
          mileageKm: 10000,
          liters: 40,
        ),
      );
      log.save(
        ExpenseEntry(
          carId: carId,
          category: ExpenseCategory.wash,
          date: DateTime(2026, 11, 2),
          amountMinor: 50000,
        ),
      );
      final second = log.save(
        ExpenseEntry(
          carId: carId,
          category: ExpenseCategory.fuel,
          date: DateTime(2026, 11, 1),
          amountMinor: 250000,
          mileageKm: 11000,
          liters: 50,
        ),
      );

      expect(isar.cars.getSync(carId)!.mileageKm, 11000);
      final expenses = isar.expenses.filter().carIdEqualTo(carId).findAllSync();
      expect(expenses, hasLength(3));
      expect(averageFuelConsumption(expenses), 5);

      log.delete(second);
      expect(isar.expenses.getSync(second), isNull);
      expect(
        averageFuelConsumption(isar.expenses.where().findAllSync()),
        isNull,
      );
    },
  );
}
