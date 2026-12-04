import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'core/database/app_database.dart';
import 'core/providers/core_providers.dart';
import 'core/router/app_router.dart';
import 'features/reminders/data/mileage_alerts.dart';
import 'features/reminders/data/reminder_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru');
  await _startAnalytics();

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

Future<void> _startAnalytics() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
    await FirebaseAnalytics.instance.logAppOpen();
  } catch (error, stackTrace) {
    debugPrint('Firebase Analytics не запущен: $error\n$stackTrace');
  }
}
