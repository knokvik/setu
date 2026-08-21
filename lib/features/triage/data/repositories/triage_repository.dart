import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/models.dart';
import '../local/app_database.dart' as db;

class TriageRepository {
  TriageRepository(this.database);

  final db.AppDatabase database;
  final Uuid _uuid = const Uuid();

  Future<void> savePatient(Patient patient) => database.savePatient(
    db.PatientsCompanion.insert(
      id: patient.id,
      name: patient.name,
      ageMonths: patient.ageMonths,
      sex: patient.sex.code,
      createdAt: patient.createdAt,
    ),
  );

  Future<void> saveVisit(Visit visit) async {
    final result = visit.result ?? const TriageResult(
      flag: TriageFlag.yellow,
      reason: 'Result not available.',
      referralNote: 'Please contact the PHC.',
      confidence: 0,
      firedRuleIds: ['DATA-ERROR'],
    );
    final payload = {
      'visit_id': visit.id,
      'patient_id': visit.patient.id,
      'clinical_assessment': {
        'age_months': visit.patient.ageMonths,
        'sex': visit.patient.sex.code,
        ...visit.vitals.toJson(),
        ...visit.symptoms.toJson(),
        'free_text_symptoms': visit.freeTextSymptoms,
      },
      'triage_result': result.toJson(),
      'trace': {
        'ruleset_version': AppConstants.rulesetVersion,
        'engine_version': AppConstants.engineVersion,
        'asr_model_version': AppConstants.asrModelVersion,
        'app_version': AppConstants.appVersion,
      },
    };
    await database.saveVisit(
      visit: db.VisitsCompanion.insert(
        id: visit.id,
        patientId: visit.patient.id,
        createdAt: visit.createdAt,
        clinicalJson: jsonEncode(payload['clinical_assessment']),
        resultJson: jsonEncode(result.toJson()),
      ),
      outboxEntry: db.OutboxCompanion.insert(
        id: _uuid.v4(),
        entityType: 'visit',
        entityId: visit.id,
        payloadJson: jsonEncode(payload),
        createdAt: visit.createdAt,
      ),
    );
  }

  Stream<List<Patient>> watchPatients() => database.watchPatientRows().map((rows) => rows.map((row) => Patient(id: row.id, name: row.name, ageMonths: row.ageMonths, sex: Sex.fromCode(row.sex), createdAt: row.createdAt)).toList());

  Stream<List<Visit>> watchVisits() => database.watchVisitRows().map((rows) => rows.map(_mapRow).toList());

  Visit _mapRow(db.VisitRow row) {
    final c = row.clinical;
    final r = row.result;
    Answer answer(String key) => Answer.values.firstWhere((item) => item.name == c[key], orElse: () => Answer.unknown);
    return Visit(
      id: row.visit.id,
      patient: Patient(id: row.patient.id, name: row.patient.name, ageMonths: row.patient.ageMonths, sex: Sex.fromCode(row.patient.sex), createdAt: row.patient.createdAt),
      createdAt: row.visit.createdAt,
      symptoms: SymptomChecklist(
        unableToDrink: answer('unable_to_drink'),
        vomitsEverything: answer('vomits_everything'),
        convulsions: answer('convulsions'),
        convulsingNow: answer('convulsing_now'),
        lethargic: answer('lethargic'),
        chestIndrawing: answer('chest_indrawing'),
        stridorWhenCalm: answer('stridor_when_calm'),
        diarrhoea: answer('diarrhoea'),
        fever: answer('fever'),
      ),
      vitals: Vitals(
        temperature: (c['temperature'] as num?)?.toDouble(),
        respiratoryRate: (c['respiratory_rate'] as num?)?.toInt(),
        muac: (c['muac_cm'] as num?)?.toDouble(),
      ),
      freeTextSymptoms: c['free_text_symptoms'] as String? ?? '',
      result: TriageResult.fromJson(r),
    );
  }
}
