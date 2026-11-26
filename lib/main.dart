import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/providers/core_providers.dart';
import 'core/router/app_router.dart';
import 'features/reminders/data/mileage_alerts.dart';
import 'features/reminders/data/reminder_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru');

  final isar = await openDatabase();
  final initialLocation = await resolveInitialLocation(isar);
  final notifications = PluginReminderNotifications();
  await notifications.initialize();
  await MileageAlerts(isar, notifications).publishAll();

  runApp(
    ProviderScope(
      overrides: [
        isarProvider.overrideWithValue(isar),
        initialLocationProvider.overrideWithValue(initialLocation),
        reminderNotificationsProvider.overrideWithValue(notifications),
      ],
      child: const AutoAccountingApp(),
    ),
  );
}
