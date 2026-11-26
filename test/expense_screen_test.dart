import 'package:auto_accounting/app.dart';
import 'package:auto_accounting/core/providers/core_providers.dart';
import 'package:auto_accounting/core/router/app_router.dart';
import 'package:auto_accounting/features/cars/data/models/car.dart';
import 'package:auto_accounting/features/expenses/data/models/expense.dart';
import 'package:auto_accounting/shared/format/app_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:isar_community/isar.dart';

import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('ru');
  });

  Isar? isar;

  setUp(() async {
    isar = await openTestDatabase();
  });

  tearDown(() async {
    await isar?.close(deleteFromDisk: true);
  });

  int seedCar() {
    late int carId;
    final today = DateTime.now();
    isar!.writeTxnSync(() {
      carId = isar!.cars.putSync(
        Car()
          ..brand = 'Kia'
          ..model = 'Rio'
          ..year = 2020
          ..mileageKm = 11000,
      );
      isar!.expenses.putSync(
        Expense()
          ..carId = carId
          ..category = ExpenseCategory.fuel
          ..date = DateTime(today.year, today.month, 1)
          ..amountMinor = 200000
          ..mileageKm = 10000
          ..liters = 40,
      );
      isar!.expenses.putSync(
        Expense()
          ..carId = carId
          ..category = ExpenseCategory.fuel
          ..date = today
          ..amountMinor = 250000
          ..mileageKm = 11000
          ..liters = 50,
      );
      isar!.expenses.putSync(
        Expense()
          ..carId = carId
          ..category = ExpenseCategory.wash
          ..date = today
          ..amountMinor = 50000,
      );
    });
    return carId;
  }

  Future<void> pumpAt(WidgetTester tester, String location) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isarProvider.overrideWithValue(isar!),
          initialLocationProvider.overrideWithValue(location),
        ],
        child: const AutoAccountingApp(),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('сводка показывает сумму месяца и средний расход', (
    tester,
  ) async {
    final carId = seedCar();
    await pumpAt(tester, '/cars/$carId');
    await tester.scrollUntilVisible(find.text('Средний расход'), 400);

    expect(find.text(formatMoney(500000)), findsWidgets);
    expect(find.text(formatFuelConsumption(5)), findsOneWidget);
  });

  testWidgets('журнал показывает категории и сумму заправки', (tester) async {
    final carId = seedCar();
    await pumpAt(tester, '/cars/$carId/expenses');

    expect(find.text('Топливо'), findsWidgets);
    expect(find.text('Мойка'), findsWidgets);
    expect(find.text(formatMoney(200000)), findsOneWidget);
    expect(find.textContaining(formatLiters(40)), findsOneWidget);
  });
}
