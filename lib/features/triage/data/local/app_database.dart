import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class Patients extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get ageMonths => integer()();
  TextColumn get sex => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Visits extends Table {
  TextColumn get id => text()();
  TextColumn get patientId => text()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get clinicalJson => text()();
  TextColumn get resultJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Outbox extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Patients, Visits, Outbox])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'setu_offline')); // SQLCipher can wrap this connection later.

  @override
  int get schemaVersion => 1;

  Future<void> savePatient(PatientsCompanion patient) => into(patients).insertOnConflictUpdate(patient);

  Future<void> saveVisit({required VisitsCompanion visit, required OutboxCompanion outboxEntry}) async {
    await transaction(() async {
      await into(visits).insert(visit);
      await into(outbox).insert(outboxEntry);
    });
  }

  Stream<List<VisitRow>> watchVisitRows() {
    final query = select(visits).join([innerJoin(patients, patients.id.equalsExp(visits.patientId))])..orderBy([OrderingTerm.desc(visits.createdAt)]);
    return query.watch().map((rows) => rows.map((row) => VisitRow(row.readTable(visits), row.readTable(patients))).toList());
  }

  Stream<List<Patient>> watchPatientRows() => (select(patients)..orderBy([(table) => OrderingTerm.desc(table.createdAt)])).watch();

  Future<List<OutboxData>> pendingOutbox() => (select(outbox)..where((table) => table.synced.equals(false))).get();

  Future<void> markOutboxSynced(String id) => (update(outbox)..where((table) => table.id.equals(id))).write(const OutboxCompanion(synced: Value(true)));
}

class VisitRow {
  const VisitRow(this.visit, this.patient);

  final Visit visit;
  final Patient patient;

  Map<String, dynamic> get clinical => jsonDecode(visit.clinicalJson) as Map<String, dynamic>;
  Map<String, dynamic> get result => jsonDecode(visit.resultJson) as Map<String, dynamic>;
}
