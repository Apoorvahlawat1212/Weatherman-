import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/app_database.dart';
import '../data/local/settings_store.dart';
import '../data/remote/open_meteo_client.dart';
import '../data/repository/weather_repository_impl.dart';
import '../domain/models/alert_settings.dart';
import '../domain/models/geocoding_result.dart';
import '../domain/models/monitored_location.dart';
import '../services/alert_engine.dart';
import '../services/background_fetch_service.dart';
import '../services/notification_service.dart';
import '../services/weather_check_service.dart';

// ─── Infrastructure providers ─────────────────────────────────────────────────

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final settingsStoreProvider = FutureProvider<SettingsStore>((ref) async {
  return SettingsStore.create();
});

final weatherRepoProvider = Provider<WeatherRepositoryImpl>((ref) {
  return WeatherRepositoryImpl(client: OpenMeteoClient());
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final alertEngineProvider = Provider<AlertEngine>((ref) {
  return AlertEngine(ref.watch(databaseProvider));
});

final weatherCheckServiceProvider = Provider<WeatherCheckService?>((ref) {
  final settingsAsync = ref.watch(settingsStoreProvider);
  return settingsAsync.whenOrNull(
    data: (settings) => WeatherCheckService(
      db: ref.watch(databaseProvider),
      settings: settings,
      repo: ref.watch(weatherRepoProvider),
      alertEngine: ref.watch(alertEngineProvider),
      notifications: ref.watch(notificationServiceProvider),
    ),
  );
});

// ─── Location providers ───────────────────────────────────────────────────────

/// Live stream of all saved locations.
final locationsStreamProvider =
    StreamProvider<List<MonitoredLocationsTableData>>((ref) {
  return ref.watch(databaseProvider).watchAllLocations();
});

/// Converts stream data to domain models.
final monitoredLocationsProvider =
    Provider<AsyncValue<List<MonitoredLocation>>>((ref) {
  return ref.watch(locationsStreamProvider).whenData(
        (rows) => rows
            .map((r) => MonitoredLocation(
                  id: r.id,
                  name: r.name,
                  latitude: r.latitude,
                  longitude: r.longitude,
                  resolvedName: r.resolvedName,
                  isActive: r.isActive,
                  createdAt: r.createdAt,
                ))
            .toList(),
      );
});

// ─── Settings provider ────────────────────────────────────────────────────────

class AlertSettingsNotifier extends StateNotifier<AlertSettings> {
  final SettingsStore _store;

  AlertSettingsNotifier(this._store) : super(_store.loadSettings());

  Future<void> update(AlertSettings updated) async {
    await _store.saveSettings(updated);
    state = updated;
  }

  Future<void> setTrackerEnabled(bool enabled) async {
    await _store.saveTrackerEnabled(enabled);
    state = state.copyWith(trackerEnabled: enabled);
    await BackgroundFetchService.setEnabled(enabled);
  }
}

final alertSettingsProvider =
    StateNotifierProvider<AlertSettingsNotifier, AlertSettings>((ref) {
  final storeAsync = ref.watch(settingsStoreProvider);
  return storeAsync.when(
    data: (store) => AlertSettingsNotifier(store),
    loading: () => AlertSettingsNotifier(
        SettingsStore(throw UnimplementedError())), // placeholder
    error: (_, __) => AlertSettingsNotifier(
        SettingsStore(throw UnimplementedError())), // placeholder
  );
});

// ─── Geocoding provider ───────────────────────────────────────────────────────

class GeocodingNotifier extends StateNotifier<AsyncValue<List<GeocodingResult>>> {
  final WeatherRepositoryImpl _repo;

  GeocodingNotifier(this._repo) : super(const AsyncValue.data([]));

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      state = const AsyncValue.data([]);
      return;
    }
    state = const AsyncValue.loading();
    try {
      final results = await _repo.geocode(query.trim());
      state = AsyncValue.data(results);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void clear() => state = const AsyncValue.data([]);
}

final geocodingProvider =
    StateNotifierProvider<GeocodingNotifier, AsyncValue<List<GeocodingResult>>>(
        (ref) {
  return GeocodingNotifier(ref.watch(weatherRepoProvider));
});

// ─── Manual check provider ────────────────────────────────────────────────────

class ManualCheckNotifier extends StateNotifier<AsyncValue<int>> {
  final WeatherCheckService? _service;

  ManualCheckNotifier(this._service) : super(const AsyncValue.data(0));

  Future<void> runNow() async {
    if (_service == null) return;
    state = const AsyncValue.loading();
    try {
      final count = await _service!.runCheck();
      state = AsyncValue.data(count);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final manualCheckProvider =
    StateNotifierProvider<ManualCheckNotifier, AsyncValue<int>>((ref) {
  return ManualCheckNotifier(ref.watch(weatherCheckServiceProvider));
});

// ─── Last/next check times provider ──────────────────────────────────────────

class CheckTimesNotifier extends StateNotifier<({DateTime? last, DateTime? next})> {
  final SettingsStore? _store;

  CheckTimesNotifier(this._store)
      : super(_store == null
            ? (last: null, next: null)
            : (
                last: _store.loadLastGlobalCheck(),
                next: _store.loadNextGlobalCheck(),
              ));

  void refresh() {
    if (_store == null) return;
    state = (
      last: _store!.loadLastGlobalCheck(),
      next: _store!.loadNextGlobalCheck(),
    );
  }
}

final checkTimesProvider =
    StateNotifierProvider<CheckTimesNotifier, ({DateTime? last, DateTime? next})>(
        (ref) {
  final storeAsync = ref.watch(settingsStoreProvider);
  return storeAsync.whenOrNull(data: (s) => CheckTimesNotifier(s)) ??
      CheckTimesNotifier(null);
});
