import 'dart:convert';
import 'dart:io';

import 'package:core_triage/core_triage.dart';

Future<RuleSet> loadRuleset() async {
  final file = File('${Directory.current.path}/rules/imci-mvp-1.0.0.json');
  return RuleSet.fromJson((jsonDecode(await file.readAsString()) as Map).cast<String, dynamic>());
}

const yes = SourcedValue(value: 'YES', source: ClinicalSource.guidedAnswer);
const no = SourcedValue(value: 'NO', source: ClinicalSource.guidedAnswer);
const measuredTemperature = SourcedValue(value: 37.0, source: ClinicalSource.measured);
const measuredRespiratoryRate = SourcedValue(value: 30, source: ClinicalSource.measured);
const measuredMuac = SourcedValue(value: 130, source: ClinicalSource.measured);

ClinicalAssessment completeAssessment({required int ageMonths, Map<String, SourcedValue> values = const {}}) {
  final fields = <String, SourcedValue>{
    'danger_signs.unable_to_drink_or_breastfeed': no,
    'danger_signs.vomits_everything': no,
    'danger_signs.convulsions_this_illness': no,
    'danger_signs.convulsing_now': no,
    'danger_signs.lethargic_or_unconscious': no,
    'observations.chest_indrawing': no,
    'observations.stridor_when_calm': no,
    'observations.grunting': no,
    'observations.nasal_flaring': no,
    'observations.severe_respiratory_distress': no,
    'observations.lethargic_or_unconscious': no,
    'observations.sunken_eyes': no,
    'observations.drinking_pattern': const SourcedValue(value: 'NORMAL', source: ClinicalSource.guidedAnswer),
    'observations.skin_pinch': const SourcedValue(value: 'NORMAL', source: ClinicalSource.guidedAnswer),
    'observations.restless_irritable': no,
    'observations.stiff_neck': no,
    'observations.feels_hot_to_touch': no,
    'observations.oedema_both_feet': no,
    'observations.visible_severe_wasting': no,
    'symptoms.cough': no,
    'symptoms.cough_duration_days': const SourcedValue(value: 0, source: ClinicalSource.confirmedByWorker),
    'symptoms.diarrhoea': no,
    'symptoms.diarrhoea_duration_days': const SourcedValue(value: 0, source: ClinicalSource.confirmedByWorker),
    'symptoms.blood_in_stool': no,
    'symptoms.fever': no,
    'symptoms.fever_duration_days': const SourcedValue(value: 0, source: ClinicalSource.confirmedByWorker),
    'vitals.temperature_c': measuredTemperature,
    'vitals.respiratory_rate': measuredRespiratoryRate,
    'vitals.muac_mm': measuredMuac,
  };
  fields.addAll(values);
  return ClinicalAssessment(ageMonths: ageMonths, sex: PatientSex.female, fields: fields);
}

ClinicalAssessment incompleteAssessment({required int ageMonths}) => ClinicalAssessment(ageMonths: ageMonths, sex: PatientSex.female);
