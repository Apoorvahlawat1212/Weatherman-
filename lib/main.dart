import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'services/background_fetch_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise local notifications
  final notifications = NotificationService();
  await notifications.init();

  // Register background fetch (iOS BGAppRefreshTask / Android AlarmManager)
  // This is a no-op if the tracker is disabled — the OS will not wake the app.
  await BackgroundFetchService.register();

  // Register the headless task handler for iOS background execution
  // (must be called before runApp)
  // ignore: avoid_function_literals_in_foreach_calls
  // BackgroundFetch.registerHeadlessTask is called in BackgroundFetchService
  // via the top-level backgroundFetchHeadlessTask function.

  runApp(
    const ProviderScope(
      child: WeathermanApp(),
    ),
  );
}
