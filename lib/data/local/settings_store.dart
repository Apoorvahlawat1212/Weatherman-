import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/alert_settings.dart';

/// Persists [AlertSettings] using SharedPreferences.
/// All keys are prefixed with 'wm_' to avoid collisions.
class SettingsStore {
  static const _kTrackerEnabled = 'wm_tracker_enabled';
  static const _kLookaheadHours = 'wm_lookahead_hours';
  static const _kRainAlertEnabled = 'wm_rain_alert_enabled';
  static const _kRainProbThreshold = 'wm_rain_prob_threshold';
  static const _kRainAmountThresholdMm = 'wm_rain_amount_mm';
  static const _kHailAlertEnabled = 'wm_hail_alert_enabled';
  static const _kExtremeHeatEnabled = 'wm_extreme_heat_enabled';
  static const _kExtremeHeatThresholdC = 'wm_extreme_heat_c';
  static const _kStrongWindEnabled = 'wm_strong_wind_enabled';
  static const _kStrongWindThresholdKmh = 'wm_strong_wind_kmh';
  static const _kFrostEnabled = 'wm_frost_enabled';
  static const _kFrostThresholdC = 'wm_frost_c';
  static const _kAlertCooldownHours = 'wm_alert_cooldown_hours';
  static const _kLastGlobalCheck = 'wm_last_global_check';
  static const _kNextGlobalCheck = 'wm_next_global_check';

  final SharedPreferences _prefs;

  SettingsStore(this._prefs);

  static Future<SettingsStore> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsStore(prefs);
  }

  // ── Read ──────────────────────────────────────────────────────────────────

  AlertSettings loadSettings() {
    return AlertSettings(
      trackerEnabled: _prefs.getBool(_kTrackerEnabled) ?? false,
      lookaheadHours: _prefs.getInt(_kLookaheadHours) ?? 24,
      rainAlertEnabled: _prefs.getBool(_kRainAlertEnabled) ?? true,
      rainProbabilityThreshold: _prefs.getInt(_kRainProbThreshold) ?? 40,
      rainAmountThresholdMm:
          _prefs.getDouble(_kRainAmountThresholdMm) ?? 2.0,
      hailAlertEnabled: _prefs.getBool(_kHailAlertEnabled) ?? true,
      extremeHeatAlertEnabled: _prefs.getBool(_kExtremeHeatEnabled) ?? false,
      extremeHeatThresholdC:
          _prefs.getDouble(_kExtremeHeatThresholdC) ?? 42.0,
      strongWindAlertEnabled: _prefs.getBool(_kStrongWindEnabled) ?? false,
      strongWindThresholdKmh:
          _prefs.getDouble(_kStrongWindThresholdKmh) ?? 60.0,
      frostAlertEnabled: _prefs.getBool(_kFrostEnabled) ?? false,
      frostThresholdC: _prefs.getDouble(_kFrostThresholdC) ?? 2.0,
      alertCooldownHours: _prefs.getInt(_kAlertCooldownHours) ?? 6,
    );
  }

  DateTime? loadLastGlobalCheck() {
    final ms = _prefs.getInt(_kLastGlobalCheck);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  DateTime? loadNextGlobalCheck() {
    final ms = _prefs.getInt(_kNextGlobalCheck);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  // ── Write ─────────────────────────────────────────────────────────────────

  Future<void> saveSettings(AlertSettings s) async {
    await Future.wait([
      _prefs.setBool(_kTrackerEnabled, s.trackerEnabled),
      _prefs.setInt(_kLookaheadHours, s.lookaheadHours),
      _prefs.setBool(_kRainAlertEnabled, s.rainAlertEnabled),
      _prefs.setInt(_kRainProbThreshold, s.rainProbabilityThreshold),
      _prefs.setDouble(_kRainAmountThresholdMm, s.rainAmountThresholdMm),
      _prefs.setBool(_kHailAlertEnabled, s.hailAlertEnabled),
      _prefs.setBool(_kExtremeHeatEnabled, s.extremeHeatAlertEnabled),
      _prefs.setDouble(_kExtremeHeatThresholdC, s.extremeHeatThresholdC),
      _prefs.setBool(_kStrongWindEnabled, s.strongWindAlertEnabled),
      _prefs.setDouble(_kStrongWindThresholdKmh, s.strongWindThresholdKmh),
      _prefs.setBool(_kFrostEnabled, s.frostAlertEnabled),
      _prefs.setDouble(_kFrostThresholdC, s.frostThresholdC),
      _prefs.setInt(_kAlertCooldownHours, s.alertCooldownHours),
    ]);
  }

  Future<void> saveTrackerEnabled(bool enabled) =>
      _prefs.setBool(_kTrackerEnabled, enabled);

  Future<void> saveLastGlobalCheck(DateTime time) =>
      _prefs.setInt(_kLastGlobalCheck, time.millisecondsSinceEpoch);

  Future<void> saveNextGlobalCheck(DateTime time) =>
      _prefs.setInt(_kNextGlobalCheck, time.millisecondsSinceEpoch);
}
