import 'package:core_triage/core_triage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_case_helpers.dart';

void main() {
  late RuleSet ruleset;

  setUpAll(() async {
    ruleset = await loadRuleset();
  });

  test('red danger sign is deterministic and explainable', () {
    final result = TriageEngine.evaluate(assessment: completeAssessment(ageMonths: 8, values: {'danger_signs.lethargic_or_unconscious': yes}), ruleset: ruleset);
    expect(result.band, TriageBand.red);
    expect(result.firedRules.map((rule) => rule.ruleId), contains('DS-05'));
    expect(result.hasExplanation, isTrue);
  });

  test('unknown danger-sign data returns needs more information', () {
    final result = TriageEngine.evaluate(assessment: incompleteAssessment(ageMonths: 8), ruleset: ruleset);
    expect(result.band, TriageBand.needsMoreInfo);
    expect(result.blockingQuestions, contains('danger_signs.unable_to_drink_or_breastfeed'));
    expect(result.hasExplanation, isTrue);
  });

  test('complete non-danger assessment is green', () {
    final result = TriageEngine.evaluate(assessment: completeAssessment(ageMonths: 36), ruleset: ruleset);
    expect(result.band, TriageBand.green);
    expect(result.hasExplanation, isTrue);
    expect(result.firedRules, isNotEmpty);
  });
}
