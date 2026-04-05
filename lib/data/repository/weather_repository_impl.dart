import '../../domain/models/forecast.dart';
import '../../domain/models/geocoding_result.dart';
import '../../domain/models/monitored_location.dart';
import '../../domain/repository/weather_repository.dart';
import '../remote/open_meteo_client.dart';

/// Open-Meteo implementation of [WeatherRepository].
///
/// Data quality note: Open-Meteo uses GFS, ECMWF, and regional NWP models —
/// the same underlying data sources used by AccuWeather and stock weather apps.
/// Results should be comparable in accuracy.
class WeatherRepositoryImpl implements WeatherRepository {
  final OpenMeteoClient _client;

  WeatherRepositoryImpl({OpenMeteoClient? client})
      : _client = client ?? OpenMeteoClient();

  // ── Forecast ──────────────────────────────────────────────────────────────

  @override
  Future<List<HourlyForecast>> fetchHourlyForecast({
    required double lat,
    required double lon,
    required DateTime from,
    required int lookaheadHours,
  }) async {
    // Request enough days to cover the lookahead window
    final forecastDays = lookaheadHours <= 24 ? 2 : 3;

    final raw = await _client.fetchForecast(
      latitude: lat,
      longitude: lon,
      forecastDays: forecastDays,
    );

    return _parseHourlyForecast(raw, from, lookaheadHours);
  }

  List<HourlyForecast> _parseHourlyForecast(
    Map<String, dynamic> raw,
    DateTime from,
    int lookaheadHours,
  ) {
    final hourly = raw['hourly'] as Map<String, dynamic>;

    final times = (hourly['time'] as List).cast<int>();
    final precipProb =
        (hourly['precipitation_probability'] as List).cast<num?>();
    final precip = (hourly['precipitation'] as List).cast<num?>();
    final rain = (hourly['rain'] as List).cast<num?>();
    final showers = (hourly['showers'] as List).cast<num?>();
    final snowfall = (hourly['snowfall'] as List).cast<num?>();
    final cape = (hourly['cape'] as List).cast<num?>();
    final temp = (hourly['temperature_2m'] as List).cast<num?>();
    final wind = (hourly['windspeed_10m'] as List).cast<num?>();
    final wCode = (hourly['weathercode'] as List).cast<num?>();

    final windowEnd = from.add(Duration(hours: lookaheadHours));
    final slots = <HourlyForecast>[];

    for (var i = 0; i < times.length; i++) {
      final slotTime =
          DateTime.fromMillisecondsSinceEpoch(times[i] * 1000, isUtc: true)
              .toLocal();

      // Only include slots within [from, from + lookaheadHours]
      if (slotTime.isBefore(from) || slotTime.isAfter(windowEnd)) continue;

      slots.add(HourlyForecast(
        time: slotTime,
        precipitationMm: (precip[i] ?? 0).toDouble(),
        precipitationProbability: (precipProb[i] ?? 0).toInt(),
        precipitationHourly: (rain[i] ?? 0).toDouble(),
        showersHourly: (showers[i] ?? 0).toDouble(),
        snowfallHourly: (snowfall[i] ?? 0).toDouble(),
        cape: (cape[i] ?? 0).toDouble(),
        temperature2m: (temp[i] ?? 0).toDouble(),
        windspeed10m: (wind[i] ?? 0).toDouble(),
        weatherCode: (wCode[i] ?? 0).toInt(),
      ));
    }

    return slots;
  }

  // ── Summary builder ───────────────────────────────────────────────────────

  @override
  ForecastSummary buildSummary({
    required int locationId,
    required List<HourlyForecast> slots,
    required DateTime from,
    required int lookaheadHours,
  }) {
    double totalRain = 0;
    int maxRainProb = 0;
    DateTime? peakRainTime;
    double peakRainMm = 0;

    bool hailRisk = false;
    DateTime? hailRiskTime;

    double maxTemp = double.negativeInfinity;
    double maxWind = 0;

    for (final slot in slots) {
      totalRain += slot.precipitationMm;

      if (slot.precipitationProbability > maxRainProb) {
        maxRainProb = slot.precipitationProbability;
      }

      if (slot.precipitationMm > peakRainMm) {
        peakRainMm = slot.precipitationMm;
        peakRainTime = slot.time;
      }

      if (!hailRisk && slot.hasHailRisk) {
        hailRisk = true;
        hailRiskTime = slot.time;
      }

      if (slot.temperature2m > maxTemp) maxTemp = slot.temperature2m;
      if (slot.windspeed10m > maxWind) maxWind = slot.windspeed10m;
    }

    return ForecastSummary(
      locationId: locationId,
      generatedAt: DateTime.now(),
      windowStart: from,
      windowEnd: from.add(Duration(hours: lookaheadHours)),
      totalRainMm: totalRain,
      maxRainProbability: maxRainProb,
      peakRainTime: peakRainTime,
      hailRisk: hailRisk,
      hailRiskTime: hailRiskTime,
      maxTemperature: maxTemp == double.negativeInfinity ? 0 : maxTemp,
      maxWindspeed: maxWind,
      slots: slots,
    );
  }

  @override
  Future<ForecastSummary> fetchSummary({
    required MonitoredLocation location,
    required int lookaheadHours,
  }) async {
    final now = DateTime.now();
    final slots = await fetchHourlyForecast(
      lat: location.latitude,
      lon: location.longitude,
      from: now,
      lookaheadHours: lookaheadHours,
    );
    return buildSummary(
      locationId: location.id!,
      slots: slots,
      from: now,
      lookaheadHours: lookaheadHours,
    );
  }

  // ── Geocoding ─────────────────────────────────────────────────────────────

  @override
  Future<List<GeocodingResult>> geocode(String query) async {
    final raw = await _client.geocode(query);
    final results = raw['results'] as List? ?? [];

    return results.map((r) {
      final m = r as Map<String, dynamic>;
      return GeocodingResult(
        name: m['name'] as String,
        latitude: (m['latitude'] as num).toDouble(),
        longitude: (m['longitude'] as num).toDouble(),
        country: m['country'] as String?,
        admin1: m['admin1'] as String?,
        admin2: m['admin2'] as String?,
      );
    }).toList();
  }
}
