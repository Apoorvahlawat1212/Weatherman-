import 'package:drift/drift.dart' show Value;
import 'package:intl/intl.dart';

import '../data/local/app_database.dart';
import '../domain/models/alert_settings.dart';
import '../domain/models/forecast.dart';
import '../domain/models/monitored_location.dart';

/// Result of evaluating a forecast against user settings.
class AlertDecision {
  final bool shouldAlert;
  final String eventType; // 'rain' | 'hail' | 'heat' | 'wind' | 'frost'
  final String title;
  final String body;

  const AlertDecision({
    required this.shouldAlert,
    required this.eventType,
    required this.title,
    required this.body,
  });
}

/// Pure logic engine — no I/O, no state.
/// Evaluate a [ForecastSummary] against [AlertSettings] and
/// previously-seen [AlertState] to decide whether to fire a notification.
class AlertEngine {
  final AppDatabase _db;

  AlertEngine(this._db);

  /// Evaluate all enabled alert types for [location].
  /// Returns only the decisions that should trigger a new notification.
  Future<List<AlertDecision>> evaluate({
    required MonitoredLocation location,
    required ForecastSummary summary,
    required AlertSettings settings,
  }) async {
    final decisions = <AlertDecision>[];

    if (settings.rainAlertEnabled) {
      final d = await _evalRain(location, summary, settings);
      if (d != null) decisions.add(d);
    }

    if (settings.hailAlertEnabled) {
      final d = await _evalHail(location, summary, settings);
      if (d != null) decisions.add(d);
    }

    if (settings.extremeHeatAlertEnabled) {
      final d = await _evalHeat(location, summary, settings);
      if (d != null) decisions.add(d);
    }

    if (settings.strongWindAlertEnabled) {
      final d = await _evalWind(location, summary, settings);
      if (d != null) decisions.add(d);
    }

    if (settings.frostAlertEnabled) {
      final d = await _evalFrost(location, summary, settings);
      if (d != null) decisions.add(d);
    }

    return decisions;
  }

  /// Persist an alert decision so the cooldown suppression can reference it.
  Future<void> recordAlert(int locationId, AlertDecision decision) async {
    await _db.upsertAlertState(AlertStatesTableCompanion(
      locationId: Value(locationId),
      eventType: Value(decision.eventType),
      lastAlertedAt: Value(DateTime.now()),
      lastAlertMessage: Value(decision.body),
    ));
  }

  // ── Private evaluators ────────────────────────────────────────────────────

  Future<AlertDecision?> _evalRain(
    MonitoredLocation loc,
    ForecastSummary summary,
    AlertSettings settings,
  ) async {
    if (summary.maxRainProbability < settings.rainProbabilityThreshold) {
      return null;
    }
    if (summary.totalRainMm < settings.rainAmountThresholdMm) return null;

    if (await _isCoolingDown(loc.id!, 'rain', settings.alertCooldownHours)) {
      return null;
    }

    final timeHint = summary.peakRainTime != null
        ? _formatTimeWindow(summary.peakRainTime!, summary.windowEnd)
        : 'in the next ${_hours(summary)}';

    final amountHint = summary.totalRainMm >= 1
        ? '. Expected ${summary.totalRainMm.toStringAsFixed(1)} mm'
        : '';

    return AlertDecision(
      shouldAlert: true,
      eventType: 'rain',
      title: 'Rain alert — ${loc.name}',
      body:
          'Rain likely in ${loc.name} $timeHint (${summary.maxRainProbability}% chance)$amountHint.',
    );
  }

  Future<AlertDecision?> _evalHail(
    MonitoredLocation loc,
    ForecastSummary summary,
    AlertSettings settings,
  ) async {
    if (!summary.hailRisk) return null;

    if (await _isCoolingDown(loc.id!, 'hail', settings.alertCooldownHours)) {
      return null;
    }

    final timeHint = summary.hailRiskTime != null
        ? _formatTimeWindow(summary.hailRiskTime!, summary.windowEnd)
        : 'in the next ${_hours(summary)}';

    return AlertDecision(
      shouldAlert: true,
      eventType: 'hail',
      title: 'Hail risk — ${loc.name}',
      body: 'Possible hail risk in ${loc.name} $timeHint.',
    );
  }

  Future<AlertDecision?> _evalHeat(
    MonitoredLocation loc,
    ForecastSummary summary,
    AlertSettings settings,
  ) async {
    if (summary.maxTemperature < settings.extremeHeatThresholdC) return null;

    if (await _isCoolingDown(loc.id!, 'heat', settings.alertCooldownHours)) {
      return null;
    }

    return AlertDecision(
      shouldAlert: true,
      eventType: 'heat',
      title: 'Extreme heat — ${loc.name}',
      body:
          'Temperature in ${loc.name} may reach ${summary.maxTemperature.toStringAsFixed(0)}°C in the next ${_hours(summary)}.',
    );
  }

  Future<AlertDecision?> _evalWind(
    MonitoredLocation loc,
    ForecastSummary summary,
    AlertSettings settings,
  ) async {
    if (summary.maxWindspeed < settings.strongWindThresholdKmh) return null;

    if (await _isCoolingDown(loc.id!, 'wind', settings.alertCooldownHours)) {
      return null;
    }

    return AlertDecision(
      shouldAlert: true,
      eventType: 'wind',
      title: 'Strong wind — ${loc.name}',
      body:
          'Wind speeds up to ${summary.maxWindspeed.toStringAsFixed(0)} km/h expected in ${loc.name} in the next ${_hours(summary)}.',
    );
  }

  Future<AlertDecision?> _evalFrost(
    MonitoredLocation loc,
    ForecastSummary summary,
    AlertSettings settings,
  ) async {
    if (summary.maxTemperature > settings.frostThresholdC) return null;

    if (await _isCoolingDown(loc.id!, 'frost', settings.alertCooldownHours)) {
      return null;
    }

    return AlertDecision(
      shouldAlert: true,
      eventType: 'frost',
      title: 'Frost risk — ${loc.name}',
      body:
          'Frost risk in ${loc.name}: temperatures may drop to ${summary.maxTemperature.toStringAsFixed(0)}°C.',
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Future<bool> _isCoolingDown(
      int locationId, String eventType, int cooldownHours) async {
    final state = await _db.getAlertState(locationId, eventType);
    if (state == null) return false;

    final cooldownEnd =
        state.lastAlertedAt.add(Duration(hours: cooldownHours));
    return DateTime.now().isBefore(cooldownEnd);
  }

  String _formatTimeWindow(DateTime start, DateTime end) {
    final fmt = DateFormat('h:mm a');
    final dayFmt = DateFormat('EEEE');
    final now = DateTime.now();
    final isToday = start.day == now.day;
    final prefix = isToday ? 'today' : dayFmt.format(start);
    return '$prefix between ${fmt.format(start)} and ${fmt.format(end)}';
  }

  String _hours(ForecastSummary summary) {
    final diff = summary.windowEnd.difference(summary.windowStart);
    return '${diff.inHours}h';
  }
}
