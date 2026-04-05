import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../data/local/app_database.dart';
import '../data/local/settings_store.dart';
import '../data/repository/weather_repository_impl.dart';
import '../domain/models/alert_settings.dart';
import '../domain/models/forecast.dart';
import '../domain/models/monitored_location.dart';
import 'alert_engine.dart';
import 'notification_service.dart';

/// Orchestrates a single weather-check cycle:
///   1. Load all active locations
///   2. Fetch forecast for each
///   3. Run alert engine
///   4. Fire notifications for triggered alerts
///   5. Log results to DB
///
/// Called from the background fetch callback AND from manual "check now" in UI.
class WeatherCheckService {
  final AppDatabase _db;
  final SettingsStore _settings;
  final WeatherRepositoryImpl _repo;
  final AlertEngine _alertEngine;
  final NotificationService _notifications;

  WeatherCheckService({
    required AppDatabase db,
    required SettingsStore settings,
    required WeatherRepositoryImpl repo,
    required AlertEngine alertEngine,
    required NotificationService notifications,
  })  : _db = db,
        _settings = settings,
        _repo = repo,
        _alertEngine = alertEngine,
        _notifications = notifications;

  /// Run a full check cycle. Returns number of alerts fired.
  Future<int> runCheck() async {
    final appSettings = _settings.loadSettings();

    if (!appSettings.trackerEnabled) return 0;

    final locationRows = await _db.getAllLocations();
    final activeLocations = locationRows
        .where((r) => r.isActive)
        .map(_rowToModel)
        .toList();

    if (activeLocations.isEmpty) return 0;

    int alertsFired = 0;

    for (final location in activeLocations) {
      try {
        final summary = await _repo.fetchSummary(
          location: location,
          lookaheadHours: appSettings.lookaheadHours,
        );

        final decisions = await _alertEngine.evaluate(
          location: location,
          summary: summary,
          settings: appSettings,
        );

        for (final decision in decisions) {
          await _notifications.show(
            title: decision.title,
            body: decision.body,
            payload: 'location:${location.id}',
          );
          await _alertEngine.recordAlert(location.id!, decision);
          alertsFired++;
        }

        await _db.insertCheckLog(CheckLogsTableCompanion(
          locationId: Value(location.id!),
          checkedAt: Value(DateTime.now()),
          rawSummary: Value(_summaryToJson(summary, appSettings)),
          alertFired: Value(decisions.isNotEmpty),
        ));
      } catch (e) {
        // Log failure without crashing the full cycle
        await _db.insertCheckLog(CheckLogsTableCompanion(
          locationId: Value(location.id!),
          checkedAt: Value(DateTime.now()),
          rawSummary: Value('{"error": "${e.toString()}"}'),
          alertFired: const Value(false),
        ));
      }
    }

    await _settings.saveLastGlobalCheck(DateTime.now());
    await _settings.saveNextGlobalCheck(
        DateTime.now().add(const Duration(hours: 3)));

    return alertsFired;
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  MonitoredLocation _rowToModel(MonitoredLocationsTableData r) {
    return MonitoredLocation(
      id: r.id,
      name: r.name,
      latitude: r.latitude,
      longitude: r.longitude,
      resolvedName: r.resolvedName,
      isActive: r.isActive,
      createdAt: r.createdAt,
    );
  }

  String _summaryToJson(ForecastSummary s, AlertSettings settings) {
    return jsonEncode({
      'generated_at': s.generatedAt.toIso8601String(),
      'window_start': s.windowStart.toIso8601String(),
      'window_end': s.windowEnd.toIso8601String(),
      'lookahead_hours': settings.lookaheadHours,
      'total_rain_mm': s.totalRainMm,
      'max_rain_probability': s.maxRainProbability,
      'peak_rain_time': s.peakRainTime?.toIso8601String(),
      'hail_risk': s.hailRisk,
      'hail_risk_time': s.hailRiskTime?.toIso8601String(),
      'max_temperature_c': s.maxTemperature,
      'max_windspeed_kmh': s.maxWindspeed,
      'hourly_slots': s.slots.map((slot) => {
        'time': slot.time.toIso8601String(),
        'precip_mm': slot.precipitationMm,
        'precip_prob': slot.precipitationProbability,
        'cape': slot.cape,
        'weather_code': slot.weatherCode,
        'temp_c': slot.temperature2m,
        'wind_kmh': slot.windspeed10m,
      }).toList(),
    });
  }
}
