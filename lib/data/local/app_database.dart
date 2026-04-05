import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

// ─── Table definitions ────────────────────────────────────────────────────────

class MonitoredLocationsTable extends Table {
  @override
  String get tableName => 'monitored_locations';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get resolvedName => text().withLength(min: 1, max: 200)();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
}

class AlertStatesTable extends Table {
  @override
  String get tableName => 'alert_states';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get locationId => integer().references(MonitoredLocationsTable, #id)();
  TextColumn get eventType => text()(); // 'rain' | 'hail' | 'heat' | 'wind' | 'frost'
  DateTimeColumn get lastAlertedAt => dateTime()();
  TextColumn get lastAlertMessage => text()();
}

class CheckLogsTable extends Table {
  @override
  String get tableName => 'check_logs';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get locationId => integer().references(MonitoredLocationsTable, #id)();
  DateTimeColumn get checkedAt => dateTime()();
  TextColumn get rawSummary => text()(); // JSON string of forecast summary
  BoolColumn get alertFired => boolean().withDefault(const Constant(false))();
}

// ─── Database ─────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [MonitoredLocationsTable, AlertStatesTable, CheckLogsTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  // ── Location queries ──────────────────────────────────────────────────────

  Future<List<MonitoredLocationsTableData>> getAllLocations() =>
      select(monitoredLocationsTable).get();

  Stream<List<MonitoredLocationsTableData>> watchAllLocations() =>
      select(monitoredLocationsTable).watch();

  Future<int> insertLocation(MonitoredLocationsTableCompanion entry) =>
      into(monitoredLocationsTable).insert(entry);

  Future<bool> updateLocation(MonitoredLocationsTableData entry) =>
      update(monitoredLocationsTable).replace(entry);

  Future<int> deleteLocation(int id) =>
      (delete(monitoredLocationsTable)..where((t) => t.id.equals(id))).go();

  // ── Alert state queries ───────────────────────────────────────────────────

  Future<AlertStatesTableData?> getAlertState(int locationId, String eventType) =>
      (select(alertStatesTable)
            ..where((t) =>
                t.locationId.equals(locationId) & t.eventType.equals(eventType)))
          .getSingleOrNull();

  Future<void> upsertAlertState(AlertStatesTableCompanion entry) =>
      into(alertStatesTable).insertOnConflictUpdate(entry);

  Future<List<AlertStatesTableData>> getAlertStatesForLocation(int locationId) =>
      (select(alertStatesTable)
            ..where((t) => t.locationId.equals(locationId)))
          .get();

  // ── Check log queries ─────────────────────────────────────────────────────

  Future<void> insertCheckLog(CheckLogsTableCompanion entry) =>
      into(checkLogsTable).insert(entry);

  Future<List<CheckLogsTableData>> getRecentLogs(int locationId, {int limit = 10}) =>
      (select(checkLogsTable)
            ..where((t) => t.locationId.equals(locationId))
            ..orderBy([(t) => OrderingTerm.desc(t.checkedAt)])
            ..limit(limit))
          .get();

  Future<CheckLogsTableData?> getLatestLog(int locationId) =>
      (select(checkLogsTable)
            ..where((t) => t.locationId.equals(locationId))
            ..orderBy([(t) => OrderingTerm.desc(t.checkedAt)])
            ..limit(1))
          .getSingleOrNull();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'weatherman.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
