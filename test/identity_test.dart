import 'package:core_triage/core_triage.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/triage/data/local/drift_clinical_store.dart';
import 'package:setu/features/triage/data/local/setu_database.dart';
import 'package:setu/features/triage/domain/records.dart';

import 'support/sqlite_test_setup.dart';

/// Priority 3 — identity: optional ABHA with consent, and local search.

PatientRecord _patient({
  required String id,
  required String localCode,
  String? name,
  String? village,
  String? abhaId,
  DateTime? abhaConsentAt,
  int ageMonths = 24,
}) => PatientRecord(
  id: id,
  localCode: localCode,
  name: name,
  ageMonths: ageMonths,
  sex: PatientSex.male,
  village: village,
  createdAt: DateTime(2026, 8, 20),
  updatedAt: DateTime(2026, 8, 20),
  abhaId: abhaId,
  abhaConsentAt: abhaConsentAt,
);

void main() {
  setUpAll(useSystemSqliteForTests);

  late SetuDatabase database;
  late DriftClinicalStore store;

  setUp(() {
    database = SetuDatabase(NativeDatabase.memory());
    store = DriftClinicalStore(database);
  });

  tearDown(() => database.close());

  group('#16 optional ABHA, gated on consent', () {
    test('an id with recorded consent round-trips and is usable', () async {
      final consentAt = DateTime(2026, 8, 21, 10);
      await store.patients.save(_patient(
        id: 'p-1',
        localCode: 'P-1001',
        abhaId: '12345678901234',
        abhaConsentAt: consentAt,
      ));

      final restored = (await store.patients.findById('p-1'))!;
      expect(restored.abhaId, '12345678901234');
      expect(restored.hasUsableAbha, isTrue);
      expect(restored.abhaConsentAt!.toUtc(), consentAt.toUtc());
    });

    test('an id without consent is never treated as usable', () async {
      await store.patients.save(_patient(
        id: 'p-2',
        localCode: 'P-1002',
        abhaId: '12345678901234',
      ));

      final restored = (await store.patients.findById('p-2'))!;
      expect(restored.hasUsableAbha, isFalse, reason: 'consent is the gate, not the number');
    });

    test('an unconsented id never leaves the device', () async {
      final json = _patient(id: 'p-3', localCode: 'P-1003', abhaId: '12345678901234').toJson();
      expect(json['abha_id'], isNull, reason: 'nothing to sync without consent');
    });

    test('a consented id is included when it syncs', () {
      final json = _patient(
        id: 'p-4',
        localCode: 'P-1004',
        abhaId: '12345678901234',
        abhaConsentAt: DateTime(2026, 8, 21),
      ).toJson();
      expect(json['abha_id'], '12345678901234');
    });

    test('a patient with no ABHA is entirely normal', () async {
      await store.patients.save(_patient(id: 'p-5', localCode: 'P-1005'));
      final restored = (await store.patients.findById('p-5'))!;

      expect(restored.abhaId, isNull);
      expect(restored.hasUsableAbha, isFalse);
      expect(restored.isInClinicalScope, isTrue, reason: 'identity is optional, care is not');
    });

    test('the display form masks all but the last four digits', () {
      expect(AbhaId.mask('12345678901234'), '**-****-****-1234');
    });
  });

  group('#18 local patient search', () {
    setUp(() async {
      await store.patients.save(_patient(id: 'p-1', localCode: 'P-1001', name: 'Aarav', village: 'Kondhwa'));
      await store.patients.save(_patient(id: 'p-2', localCode: 'P-1002', name: 'Meera', village: 'Wadgaon'));
      await store.patients.save(_patient(id: 'p-3', localCode: 'P-1003', village: 'Kondhwa'));
    });

    Future<List<String>> idsFor(String query) async =>
        (await store.patients.search(query).first).map((p) => p.id).toList();

    test('an empty query returns everyone', () async {
      expect(await idsFor(''), hasLength(3));
      expect(await idsFor('   '), hasLength(3));
    });

    test('finds by name, case-insensitively', () async {
      expect(await idsFor('aarav'), ['p-1']);
      expect(await idsFor('MEERA'), ['p-2']);
    });

    test('finds by local code — the thing written on paper', () async {
      expect(await idsFor('P-1003'), ['p-3']);
      expect(await idsFor('1002'), ['p-2']);
    });

    test('finds by village, including the unnamed patient', () async {
      final results = await idsFor('kondhwa');
      expect(results, containsAll(['p-1', 'p-3']));
      expect(results, isNot(contains('p-2')));
    });

    test('a query matching nothing returns nothing, not everything', () async {
      expect(await idsFor('zzzz'), isEmpty);
    });
  });

  group('schema migration to v3', () {
    test('the ABHA columns exist', () async {
      final columns = await database.customSelect('PRAGMA table_info(patients)').get();
      final names = columns.map((row) => row.read<String>('name')).toSet();

      expect(names, containsAll(['abha_id', 'abha_consent_at']));
    });

    test('the database reports schema version 3', () {
      expect(database.schemaVersion, 3);
    });
  });
}
