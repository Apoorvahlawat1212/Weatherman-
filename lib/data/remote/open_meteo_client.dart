import 'package:dio/dio.dart';

/// Low-level HTTP client for Open-Meteo APIs.
/// No API key required. Completely free for non-commercial use.
///
/// API docs: https://open-meteo.com/en/docs
class OpenMeteoClient {
  static const _forecastBaseUrl = 'https://api.open-meteo.com/v1';
  static const _geocodingBaseUrl = 'https://geocoding-api.open-meteo.com/v1';

  final Dio _dio;

  OpenMeteoClient({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
            ));

  /// Fetch hourly forecast from Open-Meteo.
  ///
  /// Returns raw JSON map. Caller is responsible for parsing.
  Future<Map<String, dynamic>> fetchForecast({
    required double latitude,
    required double longitude,
    required int forecastDays, // 1 or 2 (covers 24h lookahead)
  }) async {
    final response = await _dio.get(
      '$_forecastBaseUrl/forecast',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'hourly': [
          'precipitation_probability',
          'precipitation',
          'rain',
          'showers',
          'snowfall',
          'cape',
          'temperature_2m',
          'windspeed_10m',
          'weathercode',
        ].join(','),
        'forecast_days': forecastDays,
        'timezone': 'auto',
        'timeformat': 'unixtime',
      },
    );
    return response.data as Map<String, dynamic>;
  }

  /// Geocode a place name using Open-Meteo's geocoding API.
  /// Returns raw JSON map with 'results' list.
  Future<Map<String, dynamic>> geocode(String query) async {
    final response = await _dio.get(
      '$_geocodingBaseUrl/search',
      queryParameters: {
        'name': query,
        'count': 5,
        'language': 'en',
        'format': 'json',
      },
    );
    return response.data as Map<String, dynamic>;
  }
}
