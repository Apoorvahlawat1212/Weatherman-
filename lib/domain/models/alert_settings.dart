/// User-configurable thresholds and toggles for weather alerts.
class AlertSettings {
  /// Master switch: enables/disables all background checks and notifications.
  final bool trackerEnabled;

  /// How far ahead to look when scanning for weather events (12 or 24 hours).
  final int lookaheadHours; // 12 or 24

  // ── Rain ─────────────────────────────────────────────────────────────────
  final bool rainAlertEnabled;

  /// Minimum rain probability (%) to trigger an alert.
  final int rainProbabilityThreshold; // default 40

  /// Minimum expected rainfall (mm) over the lookahead window to trigger alert.
  final double rainAmountThresholdMm; // default 2.0

  // ── Hail ─────────────────────────────────────────────────────────────────
  final bool hailAlertEnabled;

  // ── Extreme heat ─────────────────────────────────────────────────────────
  final bool extremeHeatAlertEnabled;
  final double extremeHeatThresholdC; // default 42°C

  // ── Wind ─────────────────────────────────────────────────────────────────
  final bool strongWindAlertEnabled;
  final double strongWindThresholdKmh; // default 60 km/h

  // ── Frost ────────────────────────────────────────────────────────────────
  final bool frostAlertEnabled;
  final double frostThresholdC; // default 2°C

  // ── Notification cooldown ────────────────────────────────────────────────
  /// Hours to suppress repeated alerts for the same location + event type.
  final int alertCooldownHours; // default 6

  const AlertSettings({
    this.trackerEnabled = false,
    this.lookaheadHours = 24,
    this.rainAlertEnabled = true,
    this.rainProbabilityThreshold = 40,
    this.rainAmountThresholdMm = 2.0,
    this.hailAlertEnabled = true,
    this.extremeHeatAlertEnabled = false,
    this.extremeHeatThresholdC = 42.0,
    this.strongWindAlertEnabled = false,
    this.strongWindThresholdKmh = 60.0,
    this.frostAlertEnabled = false,
    this.frostThresholdC = 2.0,
    this.alertCooldownHours = 6,
  });

  AlertSettings copyWith({
    bool? trackerEnabled,
    int? lookaheadHours,
    bool? rainAlertEnabled,
    int? rainProbabilityThreshold,
    double? rainAmountThresholdMm,
    bool? hailAlertEnabled,
    bool? extremeHeatAlertEnabled,
    double? extremeHeatThresholdC,
    bool? strongWindAlertEnabled,
    double? strongWindThresholdKmh,
    bool? frostAlertEnabled,
    double? frostThresholdC,
    int? alertCooldownHours,
  }) {
    return AlertSettings(
      trackerEnabled: trackerEnabled ?? this.trackerEnabled,
      lookaheadHours: lookaheadHours ?? this.lookaheadHours,
      rainAlertEnabled: rainAlertEnabled ?? this.rainAlertEnabled,
      rainProbabilityThreshold:
          rainProbabilityThreshold ?? this.rainProbabilityThreshold,
      rainAmountThresholdMm:
          rainAmountThresholdMm ?? this.rainAmountThresholdMm,
      hailAlertEnabled: hailAlertEnabled ?? this.hailAlertEnabled,
      extremeHeatAlertEnabled:
          extremeHeatAlertEnabled ?? this.extremeHeatAlertEnabled,
      extremeHeatThresholdC:
          extremeHeatThresholdC ?? this.extremeHeatThresholdC,
      strongWindAlertEnabled:
          strongWindAlertEnabled ?? this.strongWindAlertEnabled,
      strongWindThresholdKmh:
          strongWindThresholdKmh ?? this.strongWindThresholdKmh,
      frostAlertEnabled: frostAlertEnabled ?? this.frostAlertEnabled,
      frostThresholdC: frostThresholdC ?? this.frostThresholdC,
      alertCooldownHours: alertCooldownHours ?? this.alertCooldownHours,
    );
  }
}
