import 'package:auto_accounting/app.dart';
import 'package:auto_accounting/core/providers/core_providers.dart';
import 'package:auto_accounting/core/router/app_router.dart';
import 'package:auto_accounting/features/cars/data/models/car.dart';
import 'package:auto_accounting/features/maintenance/data/models/maintenance_record.dart';
import 'package:auto_accounting/features/reminders/data/models/reminder.dart';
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

  testWidgets('история показывает работу и напоминание по пробегу', (
    tester,
  ) async {
    late int carId;
    isar!.writeTxnSync(() {
      carId = isar!.cars.putSync(
        Car()
          ..brand = 'Kia'
          ..model = 'Rio'
          ..year = 2020
          ..mileageKm = 42000,
      );
      final recordId = isar!.maintenanceRecords.putSync(
        MaintenanceRecord()
          ..carId = carId
          ..type = MaintenanceType.oil
          ..date = DateTime(2026, 10, 2)
          ..mileageKm = 40000
          ..costMinor = 350000,
      );
      isar!.reminders.putSync(
        Reminder()
          ..carId = carId
          ..title = 'Замена масла'
          ..kind = ReminderKind.mileage
          ..source = ReminderSource.maintenance
          ..dueMileageKm = 50000
          ..maintenanceRecordId = recordId,
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isarProvider.overrideWithValue(isar!),
          initialLocationProvider.overrideWithValue('/cars/$carId/maintenance'),
        ],
        child: const AutoAccountingApp(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Обслуживание'), findsWidgets);
    expect(find.text('Замена масла'), findsWidgets);
    expect(find.text(formatMoney(350000)), findsOneWidget);
    expect(find.textContaining('через'), findsWidgets);
  });
}
