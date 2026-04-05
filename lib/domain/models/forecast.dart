/// A single hourly forecast slot returned from the weather API.
class HourlyForecast {
  final DateTime time;
  final double precipitationMm;         // Total precipitation mm
  final int precipitationProbability;   // 0–100 %
  final double precipitationHourly;     // Rain mm/h
  final double showersHourly;           // Showers mm/h
  final double snowfallHourly;          // Snowfall cm/h
  final double cape;                    // Convective available potential energy (J/kg) — hail proxy
  final double temperature2m;           // °C at 2m
  final double windspeed10m;            // km/h
  final int weatherCode;                // WMO weather code

  const HourlyForecast({
    required this.time,
    required this.precipitationMm,
    required this.precipitationProbability,
    required this.precipitationHourly,
    required this.showersHourly,
    required this.snowfallHourly,
    required this.cape,
    required this.temperature2m,
    required this.windspeed10m,
    required this.weatherCode,
  });

  /// WMO codes 96 and 99 indicate thunderstorm with hail.
  bool get hasHailCode => weatherCode == 96 || weatherCode == 99;

  /// CAPE > 1500 J/kg is a strong convective signal associated with hail potential.
  bool get hasHighCape => cape > 1500;

  bool get hasHailRisk => hasHailCode || hasHighCape;

  @override
  String toString() =>
      'HourlyForecast(time: $time, precip: ${precipitationMm}mm, prob: $precipitationProbability%, cape: $cape)';
}

/// Aggregated forecast analysis for a lookahead window (12 or 24 hours).
class ForecastSummary {
  final int locationId;
  final DateTime generatedAt;
  final DateTime windowStart;
  final DateTime windowEnd;

  // Rain
  final double totalRainMm;
  final int maxRainProbability;
  final DateTime? peakRainTime;

  // Hail
  final bool hailRisk;
  final DateTime? hailRiskTime;

  // Extreme heat
  final double maxTemperature;

  // Wind
  final double maxWindspeed;

  // Raw slots in window
  final List<HourlyForecast> slots;

  const ForecastSummary({
    required this.locationId,
    required this.generatedAt,
    required this.windowStart,
    required this.windowEnd,
    required this.totalRainMm,
    required this.maxRainProbability,
    this.peakRainTime,
    required this.hailRisk,
    this.hailRiskTime,
    required this.maxTemperature,
    required this.maxWindspeed,
    required this.slots,
  });
}
