import 'package:flutter_background_fetch/flutter_background_fetch.dart';

import '../data/local/app_database.dart';
import '../data/local/settings_store.dart';
import '../data/remote/open_meteo_client.dart';
import '../data/repository/weather_repository_impl.dart';
import 'alert_engine.dart';
import 'notification_service.dart';
import 'weather_check_service.dart';

/// Manages registration of the background fetch task.
///
/// On iOS: wraps BGAppRefreshTask — iOS schedules this autonomously,
///   typically respecting a minimum interval. We request 3 hours but
///   iOS may delay or batch tasks based on battery, usage patterns,
///   and Low Power Mode. This is intentional iOS behavior.
///
/// On Android: uses AlarmManager for more precise scheduling.
class BackgroundFetchService {
  static const _taskId = 'com.weatherman.app.weather_check';
  static const _checkIntervalMinutes = 180; // 3 hours

  /// Register the background fetch task.
  /// Call once from main() after notification init.
  static Future<void> register() async {
    await BackgroundFetch.configure(
      BackgroundFetchConfig(
        minimumFetchInterval: _checkIntervalMinutes,
        stopOnTerminate: false,  // continue after app close
        enableHeadless: true,    // run even when app is not in memory
        requiresBatteryNotLow: false,
        requiresCharging: false,
        requiresStorageNotLow: false,
        requiresNetworkConnectivity: true,
        forceAlarmManager: false, // let the OS decide on Android
      ),
      _onFetch,
      _onTimeout,
    );
  }

  /// Enable or disable background fetching without un-registering.
  static Future<void> setEnabled(bool enabled) async {
    if (enabled) {
      await BackgroundFetch.start();
    } else {
      await BackgroundFetch.stop(_taskId);
    }
  }

  // Called by the OS in background
  static Future<void> _onFetch(String taskId) async {
    try {
      await _runCheckCycle();
    } finally {
      BackgroundFetch.finish(taskId);
    }
  }

  // Called when OS gives us a timeout warning
  static Future<void> _onTimeout(String taskId) async {
    BackgroundFetch.finish(taskId);
  }

  static Future<void> _runCheckCycle() async {
    final db = AppDatabase();
    final settings = await SettingsStore.create();
    final repo = WeatherRepositoryImpl(client: OpenMeteoClient());
    final alertEngine = AlertEngine(db);
    final notifications = NotificationService();
    await notifications.init();

    final service = WeatherCheckService(
      db: db,
      settings: settings,
      repo: repo,
      alertEngine: alertEngine,
      notifications: notifications,
    );

    await service.runCheck();
  }
}

/// Headless task handler — registered in main() as a top-level function.
/// Must be a top-level function (not a class method) for iOS background execution.
@pragma('vm:entry-point')
void backgroundFetchHeadlessTask(HeadlessTask task) async {
  final taskId = task.taskId;
  final isTimeout = task.timeout;

  if (isTimeout) {
    BackgroundFetch.finish(taskId);
    return;
  }

  try {
    await BackgroundFetchService._runCheckCycle();
  } finally {
    BackgroundFetch.finish(taskId);
  }
}
