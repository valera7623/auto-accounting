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

  testWidgets('статистика показывает сумму года и категории', (tester) async {
    late int carId;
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
          ..date = DateTime(2026, 10, 1)
          ..amountMinor = 200000
          ..mileageKm = 10000
          ..liters = 40,
      );
      isar!.expenses.putSync(
        Expense()
          ..carId = carId
          ..category = ExpenseCategory.fuel
          ..date = DateTime(2026, 11, 1)
          ..amountMinor = 250000
          ..mileageKm = 11000
          ..liters = 50,
      );
      isar!.expenses.putSync(
        Expense()
          ..carId = carId
          ..category = ExpenseCategory.wash
          ..date = DateTime(2026, 11, 2)
          ..amountMinor = 50000,
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isarProvider.overrideWithValue(isar!),
          initialLocationProvider.overrideWithValue('/cars/$carId/statistics'),
        ],
        child: const AutoAccountingApp(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Статистика'), findsWidgets);
    expect(find.text('2026'), findsOneWidget);
    expect(find.text(formatMoney(500000)), findsOneWidget);
    expect(find.text('По месяцам'), findsOneWidget);
    expect(find.text('Топливо'), findsOneWidget);
    await tester.drag(find.text('По месяцам'), const Offset(0, -500));
    await tester.pump();
    expect(find.text('Мойка'), findsOneWidget);
    expect(find.text(formatMoney(450000)), findsOneWidget);
    expect(find.textContaining('90%'), findsOneWidget);
  });
}
