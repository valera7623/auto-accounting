import 'package:auto_accounting/app.dart';
import 'package:auto_accounting/core/providers/core_providers.dart';
import 'package:auto_accounting/core/router/app_router.dart';
import 'package:auto_accounting/features/cars/data/models/car.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Isar? isar;

  setUp(() async {
    isar = await openTestDatabase();
  });

  tearDown(() async {
    await isar?.close(deleteFromDisk: true);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isarProvider.overrideWithValue(isar!),
          initialLocationProvider.overrideWithValue('/cars'),
        ],
        child: const AutoAccountingApp(),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('пустой список предлагает добавить автомобиль', (tester) async {
    await pumpApp(tester);

    expect(find.text('Пока нет автомобилей'), findsOneWidget);
    expect(find.text('Добавить автомобиль'), findsOneWidget);
  });

  testWidgets('сохранённый автомобиль появляется в списке', (tester) async {
    isar!.writeTxnSync(() {
      isar!.cars.putSync(
        Car()
          ..brand = 'Kia'
          ..model = 'Rio'
          ..year = 2020
          ..mileageKm = 18500,
      );
    });

    await pumpApp(tester);

    expect(find.text('Kia Rio'), findsOneWidget);
    expect(find.textContaining('18'), findsWidgets);
    expect(find.textContaining('км'), findsWidgets);
  });
}
