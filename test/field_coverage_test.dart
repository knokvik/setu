import 'dart:convert';
import 'dart:io';

import 'package:core_triage/core_triage.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keeps the question set and the ruleset from drifting apart.
///
/// If they drift, the failure is silent and total: a RED rule whose input is
/// never collected stays INDETERMINATE, the engine returns NEEDS_MORE_INFO on
/// every case, and no band is ever produced. That is a worse failure than a
/// crash, so it gets its own gate.
void main() {
  late RuleSet ruleset;

  setUpAll(() async {
    final file = File('${Directory.current.path}/rules/imci-mvp-1.0.0.json');
    ruleset = RuleSet.fromJson((jsonDecode(await file.readAsString()) as Map).cast<String, dynamic>());
  });

  test('the app collects exactly the fields the shipped ruleset needs for RED rules', () {
    final fromRuleset = ruleset.redRequiredFields.toSet();
    final fromApp = FieldPaths.redRequiredFields.toSet();

    expect(
      fromApp.difference(fromRuleset),
      isEmpty,
      reason: 'FieldPaths.redRequiredFields asks for fields no RED rule needs',
    );
    expect(
      fromRuleset.difference(fromApp),
      isEmpty,
      reason: 'A RED rule needs a field the UI never collects — the engine will '
          'block on NEEDS_MORE_INFO forever. Add it to FieldPaths.redRequiredFields '
          'and give it a question screen.',
    );
  });

  test('every collected field has a stable dotted path in a known group', () {
    for (final path in FieldPaths.redRequiredFields) {
      expect(path, contains('.'), reason: '$path is not a dotted path');
      final group = path.split('.').first;
      expect(
        const ['symptoms', 'danger_signs', 'observations', 'vitals'],
        contains(group),
        reason: '$path is in an unknown group and would be lost on serialisation',
      );
    }
  });

  test('the seven §10.5 general danger signs are a subset of the collected set', () {
    expect(FieldPaths.redRequiredFields.toSet(), containsAll(FieldPaths.mandatoryDangerSigns));
  });

  test('no rule references a population dataset (SI-11)', () {
    for (final rule in ruleset.rules) {
      for (final field in rule.requires) {
        expect(field.startsWith('district'), isFalse);
        expect(field.contains('nfhs'), isFalse);
        expect(field.contains('hmis'), isFalse);
      }
    }
  });

  test('every rule cites a clinical source (§10.4)', () {
    for (final rule in ruleset.rules) {
      expect(rule.sourceRef, isNotNull, reason: '${rule.id} has no source_ref');
      expect(rule.sourceRef, isNotEmpty, reason: '${rule.id} has an empty source_ref');
    }
  });
}
