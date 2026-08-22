import 'dart:convert';
import 'dart:io';

import 'package:core_referral/core_referral.dart';
import 'package:core_triage/core_triage.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/features/triage/application/assessment_controller.dart';
import 'package:setu/features/triage/data/local/drift_clinical_store.dart';
import 'package:setu/features/triage/data/local/setu_database.dart';
import 'package:setu/features/triage/domain/assessment_flow.dart';
import 'package:setu/features/triage/domain/records.dart';

import 'support/sqlite_test_setup.dart';

/// Priority 2 — the referral ticket, issued offline.
///
/// The ticket is the handoff to the PHC. It must exist the moment the band is
/// final, survive with no network, and never be issued twice for one child.

Future<RuleSet> _loadRuleSet() async {
  final file = File('${Directory.current.path}/rules/imci-mvp-1.0.0.json');
  return RuleSet.fromJson((jsonDecode(await file.readAsString()) as Map).cast<String, dynamic>());
}

PatientRecord _patient({int ageMonths = 24}) => PatientRecord(
  id: 'p-1',
  localCode: 'P-1023',
  name: 'Aarav',
  ageMonths: ageMonths,
  sex: PatientSex.male,
  village: 'Kondhwa Khurd',
  createdAt: DateTime(2026, 8, 20),
  updatedAt: DateTime(2026, 8, 20),
);

void main() {
  setUpAll(useSystemSqliteForTests);

  late RuleSet ruleset;
  late SetuDatabase database;
  late DriftClinicalStore store;
  late AssessmentController controller;

  setUp(() async {
    ruleset = await _loadRuleSet();
    database = SetuDatabase(NativeDatabase.memory());
    store = DriftClinicalStore(database);
    await store.patients.save(_patient());

    controller = AssessmentController(
      store: store,
      ruleset: ruleset,
      identity: const WorkerIdentity(
        workerId: 'w-1',
        workerName: 'Sunita D.',
        workerCode: 'W-114',
        deviceId: 'device-1',
      ),
      appVersion: '0.4.1',
      locale: 'en',
      clock: () => DateTime(2026, 8, 21, 10, 14),
    );
  });

  tearDown(() => database.close());

  SourcedValue wellChild(String path) => switch (path) {
    FieldPaths.drinkingPattern => const SourcedValue.confirmed('NORMAL'),
    FieldPaths.skinPinch => const SourcedValue.confirmed('NORMAL'),
    FieldPaths.respiratoryRate => const SourcedValue.measured(30),
    FieldPaths.temperatureC => const SourcedValue.measured(36.8),
    FieldPaths.muacMm => const SourcedValue.measured(140),
    _ => const SourcedValue.guided('NO'),
  };

  /// Drives a complete RED assessment through to PERSISTED_QUEUED.
  Future<void> completeRedCase() async {
    await controller.selectPatient(_patient());
    controller.dispatch(const BeginAssessment());
    controller.dispatch(const ChooseManual());
    controller.dispatch(const QuestionsComplete());

    for (final path in ruleset.redRequiredFields) {
      final value = switch (path) {
        FieldPaths.cough => const SourcedValue.guided('YES'),
        FieldPaths.respiratoryRate => const SourcedValue.measured(58),
        _ => wellChild(path),
      };
      controller.dispatch(AnswerQuestion(path: path, value: value));
    }
    controller.dispatch(const QuestionsComplete());

    await controller.evaluate();
    await controller.generateReferral();
    await controller.confirmSaved();
  }

  group('issuing', () {
    test('a completed assessment produces a ticket linked to it', () async {
      await completeRedCase();

      final ticket = controller.ticket;
      expect(ticket, isNotNull);
      expect(ticket!.band, TriageBand.red);
      expect(ticket.patientId, 'p-1');
      expect(ticket.patientLocalCode, 'P-1023');
      expect(ticket.primaryRuleId, 'RESP-02');
      expect(TicketShortCode.isValid(ticket.shortCode), isTrue);

      final stored = await store.tickets.findByAssessment(ticket.assessmentId);
      expect(stored!.ticketId, ticket.ticketId);
    });

    test('no ticket exists before the assessment is finalised', () async {
      await controller.selectPatient(_patient());
      controller.dispatch(const BeginAssessment());
      controller.dispatch(const ChooseManual());
      controller.dispatch(const QuestionsComplete());
      for (final path in ruleset.redRequiredFields) {
        controller.dispatch(AnswerQuestion(path: path, value: wellChild(path)));
      }
      controller.dispatch(const QuestionsComplete());
      await controller.evaluate();

      // A band is shown, but the family has not been handed anything yet.
      expect(controller.state, isA<ResultShown>());
      expect(controller.ticket, isNull);
      expect(await store.tickets.watchRecent().first, isEmpty);
    });

    test('issuing twice for one assessment returns the same code', () async {
      await completeRedCase();
      final first = controller.ticket!;

      final record = await store.assessments.findById(first.assessmentId);
      final second = await store.tickets.issueFor(
        assessment: record!,
        patient: _patient(),
      );

      expect(second.shortCode, first.shortCode);
      expect(second.ticketId, first.ticketId);
      expect(await store.tickets.watchRecent().first, hasLength(1));
    });

    test('a ticket is retrievable by the code read off paper', () async {
      await completeRedCase();
      final code = controller.ticket!.shortCode;

      for (final typed in [code, code.toLowerCase(), code.replaceAll('-', ' ')]) {
        final found = await store.tickets.findByShortCode(typed);
        expect(found, isNotNull, reason: typed);
        expect(found!.assessmentId, controller.ticket!.assessmentId);
      }
    });

    test('an unknown code returns nothing rather than the nearest match', () async {
      await completeRedCase();
      expect(await store.tickets.findByShortCode('ZZZ-ZZZZ'), isNull);
    });

    test('two assessments get two distinct codes', () async {
      await completeRedCase();
      final first = controller.ticket!.shortCode;

      controller.reset();
      await completeRedCase();

      expect(controller.ticket!.shortCode, isNot(first));
      expect(await store.tickets.watchRecent().first, hasLength(2));
    });
  });

  group('the QR a PHC scans', () {
    test('decodes offline into what a clerk needs to act', () async {
      await completeRedCase();
      final scanned = TicketQrPayload.decode(TicketQrPayload.encode(controller.ticket!))!;

      expect(scanned.shortCode, controller.ticket!.shortCode);
      expect(scanned.band, TriageBand.red);
      expect(scanned.patientLocalCode, 'P-1023');
      expect(scanned.ageMonths, 24);
      expect(scanned.assessmentId, controller.ticket!.assessmentId);
    });

    test('carries no name, so a photographed ticket leaks no identity', () async {
      await completeRedCase();
      final encoded = TicketQrPayload.encode(controller.ticket!);

      expect(encoded.toLowerCase(), isNot(contains('aarav')));
      expect(encoded.toLowerCase(), isNot(contains('kondhwa')));
    });
  });

  group('status', () {
    test('advances without touching the clinical record', () async {
      await completeRedCase();
      final ticket = controller.ticket!;

      await store.tickets.updateStatus(ticketId: ticket.ticketId, status: TicketStatus.seen);

      final updated = await store.tickets.findByAssessment(ticket.assessmentId);
      expect(updated!.status, TicketStatus.seen);
      expect(updated.band, TriageBand.red, reason: 'the band is immutable (SI-7)');

      final assessment = await store.assessments.findById(ticket.assessmentId);
      expect(assessment!.band, TriageBand.red);
    });
  });

  group('schema migration', () {
    test('the tickets table and its unique code index exist', () async {
      final tables = await database
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      expect(
        tables.map((row) => row.read<String>('name')),
        contains('referral_tickets'),
      );

      final indices = await database
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .get();
      expect(
        indices.map((row) => row.read<String>('name')),
        containsAll(['idx_tickets_short_code', 'idx_tickets_assessment']),
      );
    });

    test('the tickets table arrived via a migration, not a rebuild', () {
      // Bumped again by the v3 identity migration; what matters here is that
      // tickets exist at or after the version that introduced them.
      expect(database.schemaVersion, greaterThanOrEqualTo(2));
    });
  });
}
