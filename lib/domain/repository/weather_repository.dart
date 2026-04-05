import '../models/forecast.dart';
import '../models/geocoding_result.dart';
import '../models/monitored_location.dart';

/// Abstract weather repository. Swap the implementation to change data source.
abstract class WeatherRepository {
  /// Fetch hourly forecast for [lat]/[lon] covering at least [lookaheadHours]
  /// ahead of [from].
  Future<List<HourlyForecast>> fetchHourlyForecast({
    required double lat,
    required double lon,
    required DateTime from,
    required int lookaheadHours,
  });

  /// Geocode a free-text place name to coordinates.
  Future<List<GeocodingResult>> geocode(String query);

  /// Build a [ForecastSummary] from already-fetched hourly data.
  ForecastSummary buildSummary({
    required int locationId,
    required List<HourlyForecast> slots,
    required DateTime from,
    required int lookaheadHours,
  });

  /// Convenience: fetch + build summary in one call.
  Future<ForecastSummary> fetchSummary({
    required MonitoredLocation location,
    required int lookaheadHours,
  });
}
