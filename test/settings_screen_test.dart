import 'package:auto_accounting/app.dart';
import 'package:auto_accounting/core/providers/core_providers.dart';
import 'package:auto_accounting/core/router/app_router.dart';
import 'package:auto_accounting/features/settings/data/models/app_settings.dart';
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

  testWidgets('тема и единицы сохраняются', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isarProvider.overrideWithValue(isar!),
          initialLocationProvider.overrideWithValue('/settings'),
        ],
        child: const AutoAccountingApp(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('Экспорт JSON'), findsOneWidget);
    expect(find.text('Экспорт CSV'), findsOneWidget);

    await tester.tap(find.text('Тёмная'));
    await tester.pump();
    await tester.tap(find.text('Мили'));
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Политика данных'), 400);
    expect(find.text('Политика данных'), findsOneWidget);

    final settings = isar!.appSettings.getSync(0);
    expect(settings?.theme, ThemePreference.dark);
    expect(settings?.distanceUnit, DistanceUnit.mi);
  });
}
