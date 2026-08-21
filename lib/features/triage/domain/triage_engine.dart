import 'dart:convert';

import 'package:core_triage/core_triage.dart';

import 'models.dart';

abstract class ClinicalDecisionModel {
  Future<TriageResult> evaluate(TriageDraft draft);
}

/// Adapter used by the Flutter UI. The actual decision remains inside the
/// pure `core_triage` package and receives only structured, source-aware data.
class RuleBasedClinicalDecisionModel implements ClinicalDecisionModel {
  const RuleBasedClinicalDecisionModel(this.ruleset);

  final RuleSet ruleset;

  @override
  Future<TriageResult> evaluate(TriageDraft draft) async {
    final result = TriageEngine.evaluate(assessment: _toAssessment(draft), ruleset: ruleset);
    return _toLegacyResult(result);
  }

  static ClinicalAssessment _toAssessment(TriageDraft draft) {
    final fields = <String, SourcedValue>{};
    void answer(String path, Answer value) => fields[path] = SourcedValue(value: value == Answer.yes ? 'YES' : value == Answer.no ? 'NO' : null, source: value == Answer.unknown ? ClinicalSource.unset : ClinicalSource.guidedAnswer);
    void measured(String path, Object? value) => fields[path] = value == null ? const SourcedValue(value: null, source: ClinicalSource.notAvailable) : SourcedValue(value: value, source: ClinicalSource.measured);
    answer('danger_signs.unable_to_drink_or_breastfeed', draft.symptoms.unableToDrink);
    answer('danger_signs.vomits_everything', draft.symptoms.vomitsEverything);
    answer('danger_signs.convulsions_this_illness', draft.symptoms.convulsions);
    answer('danger_signs.convulsing_now', draft.symptoms.convulsingNow);
    answer('danger_signs.lethargic_or_unconscious', draft.symptoms.lethargic);
    answer('observations.chest_indrawing', draft.symptoms.chestIndrawing);
    answer('observations.stridor_when_calm', draft.symptoms.stridorWhenCalm);
    answer('symptoms.diarrhoea', draft.symptoms.diarrhoea);
    answer('symptoms.fever', draft.symptoms.fever);
    measured('vitals.temperature_c', draft.vitals.temperature);
    measured('vitals.respiratory_rate', draft.vitals.respiratoryRate);
    measured('vitals.muac_mm', draft.vitals.muac == null ? null : draft.vitals.muac! * 10);
    return ClinicalAssessment(ageMonths: draft.patient?.ageMonths ?? -1, fields: fields);
  }

  static TriageResult _toLegacyResult(ClinicalTriageResult result) {
    final flag = switch (result.band) {
      TriageBand.red => TriageFlag.red,
      TriageBand.yellow => TriageFlag.yellow,
      TriageBand.green => TriageFlag.green,
      TriageBand.needsMoreInfo => TriageFlag.needsMoreInfo,
      TriageBand.outOfScope => TriageFlag.outOfScope,
    };
    final reason = result.reason.isEmpty ? 'No explanation was produced.' : result.reason;
    final note = switch (result.band) {
      TriageBand.red => 'URGENT: Refer to the nearest PHC/hospital now. Do not delay for internet or app use.',
      TriageBand.yellow => 'Prompt: Arrange a PHC check soon and share the recorded findings.',
      TriageBand.green => 'Routine: Continue observation and return if the child worsens.',
      TriageBand.needsMoreInfo => 'More information is needed before a safe triage band can be shown: ${result.blockingQuestions.join(', ')}.',
      TriageBand.outOfScope => 'Please contact the PHC for age/scope review.',
    };
    return TriageResult(flag: flag, reason: reason, referralNote: note, confidence: result.band == TriageBand.needsMoreInfo ? 0 : .9, firedRuleIds: result.firedRules.map((rule) => rule.ruleId).toList(), blockingQuestions: result.blockingQuestions);
  }
}

/// Kept as a named compatibility type for demo wiring and future model work.
/// TODO(clinical): replace only the ruleset content after clinician sign-off;
/// do not replace the deterministic core with generative model output.
class PlaceholderOnDeviceTriageModel implements ClinicalDecisionModel {
  const PlaceholderOnDeviceTriageModel(this.ruleset);
  final RuleSet ruleset;

  @override
  Future<TriageResult> evaluate(TriageDraft draft) => RuleBasedClinicalDecisionModel(ruleset).evaluate(draft);
}

/// Test helper for callers that already have a JSON ruleset string.
RuleSet parseRuleSet(String json) => RuleSet.fromJson((jsonDecode(json) as Map).cast<String, dynamic>());
