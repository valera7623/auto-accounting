import 'dart:async';

import '../domain/car_summary.dart';
import 'car_repository.dart';
import '../../expenses/data/expense_repository.dart';
import '../../maintenance/data/maintenance_repository.dart';
import '../../reminders/data/reminder_repository.dart';

class CarSummaryRepository {
  CarSummaryRepository({
    required this.cars,
    required this.maintenance,
    required this.expenses,
    required this.reminders,
  });

  final CarRepository cars;
  final MaintenanceRepository maintenance;
  final ExpenseRepository expenses;
  final ReminderRepository reminders;

  Stream<CarSummary?> watch(int carId) {
    return Stream<void>.multi((listener) {
      void notify() => listener.add(null);
      final subscriptions = <StreamSubscription<dynamic>>[
        cars.watchById(carId).listen((_) => notify()),
        maintenance.watchByCar(carId).listen((_) => notify()),
        expenses.watchByCar(carId).listen((_) => notify()),
        reminders.watchByCar(carId).listen((_) => notify()),
      ];
      listener.onCancel = () {
        for (final subscription in subscriptions) {
          subscription.cancel();
        }
      };
    }).map((_) {
      return buildCarSummary(
        car: cars.readById(carId),
        maintenance: maintenance.readByCar(carId),
        expenses: expenses.readByCar(carId),
        reminders: reminders.readByCar(carId),
      );
    });
  }
}
