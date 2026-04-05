import 'package:flutter_test/flutter_test.dart';
import 'package:weatherman/domain/models/alert_settings.dart';
import 'package:weatherman/domain/models/forecast.dart';

void main() {
  group('AlertSettings defaults', () {
    test('rain probability threshold is 40%', () {
      const s = AlertSettings();
      expect(s.rainProbabilityThreshold, 40);
    });

    test('rain amount threshold is 2.0 mm', () {
      const s = AlertSettings();
      expect(s.rainAmountThresholdMm, 2.0);
    });

    test('tracker is disabled by default', () {
      const s = AlertSettings();
      expect(s.trackerEnabled, false);
    });

    test('lookahead is 24h by default', () {
      const s = AlertSettings();
      expect(s.lookaheadHours, 24);
    });
  });

  group('HourlyForecast hail detection', () {
    test('WMO code 96 triggers hail', () {
      final slot = HourlyForecast(
        time: DateTime.now(),
        precipitationMm: 0,
        precipitationProbability: 0,
        precipitationHourly: 0,
        showersHourly: 0,
        snowfallHourly: 0,
        cape: 0,
        temperature2m: 25,
        windspeed10m: 20,
        weatherCode: 96,
      );
      expect(slot.hasHailCode, true);
      expect(slot.hasHailRisk, true);
    });

    test('CAPE > 1500 triggers hail risk', () {
      final slot = HourlyForecast(
        time: DateTime.now(),
        precipitationMm: 0,
        precipitationProbability: 0,
        precipitationHourly: 0,
        showersHourly: 0,
        snowfallHourly: 0,
        cape: 1800,
        temperature2m: 30,
        windspeed10m: 10,
        weatherCode: 0,
      );
      expect(slot.hasHighCape, true);
      expect(slot.hasHailRisk, true);
    });

    test('Normal conditions produce no hail risk', () {
      final slot = HourlyForecast(
        time: DateTime.now(),
        precipitationMm: 1.5,
        precipitationProbability: 60,
        precipitationHourly: 1.5,
        showersHourly: 0,
        snowfallHourly: 0,
        cape: 200,
        temperature2m: 22,
        windspeed10m: 15,
        weatherCode: 61,
      );
      expect(slot.hasHailRisk, false);
    });
  });

  group('AlertSettings copyWith', () {
    test('copies only changed fields', () {
      const s = AlertSettings(rainProbabilityThreshold: 40);
      final s2 = s.copyWith(rainProbabilityThreshold: 60);
      expect(s2.rainProbabilityThreshold, 60);
      expect(s2.rainAmountThresholdMm, s.rainAmountThresholdMm);
    });
  });
}
