import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// How a question is answered on screen.
enum AnswerKind {
  /// Yes / No / Unknown. "Unknown" records nothing, so the engine keeps
  /// treating the field as unanswered (SI-3).
  yesNo,

  /// One of a fixed set of clinical values, e.g. skin pinch speed.
  choice,

  /// A measured number, with an explicit "cannot check" escape (§10.7).
  numeric,
}

class QuestionOption {
  const QuestionOption({required this.value, required this.label, required this.icon});
  final String value;
  final String Function(AppLocalizations) label;
  final IconData icon;
}

class NumericSpec {
  const NumericSpec({
    required this.unit,
    required this.min,
    required this.max,
    this.decimals = 0,
  });
  final String unit;
  final num min;
  final num max;
  final int decimals;

  bool isPlausible(num value) => value >= min && value <= max;
}

/// One screen's worth of question (§10.5: one per screen, observable prompt).
class ClinicalQuestion {
  const ClinicalQuestion({
    required this.path,
    required this.icon,
    required this.prompt,
    this.kind = AnswerKind.yesNo,
    this.options = const [],
    this.numeric,
    this.allowUnobtainable = false,
  });

  final String path;
  final IconData icon;
  final String Function(AppLocalizations) prompt;
  final AnswerKind kind;
  final List<QuestionOption> options;
  final NumericSpec? numeric;

  /// §10.7 — only measurements can be "unobtainable". A yes/no question the
  /// worker can always ask has no such escape, by design.
  final bool allowUnobtainable;
}

/// Maps every field the ruleset's RED rules need onto a screen.
///
/// The order is deliberate: general danger signs first because they are the
/// fastest route to a RED band, then things you can see, then things you must
/// ask, and finally the measurements that need equipment the worker may not
/// have with them.
abstract final class QuestionCatalogue {
  static final Map<String, ClinicalQuestion> _byPath = {
    for (final question in _all) question.path: question,
  };

  static ClinicalQuestion? forPath(String path) => _byPath[path];

  /// Orders [paths] the way the assessment should walk them, dropping any the
  /// catalogue does not know about (which `field_coverage_test` prevents).
  static List<ClinicalQuestion> forPaths(Iterable<String> paths) {
    final wanted = paths.toSet();
    return _all.where((question) => wanted.contains(question.path)).toList(growable: false);
  }

  static List<ClinicalQuestion> get all => List.unmodifiable(_all);

  static final List<ClinicalQuestion> _all = [
    // ── General danger signs (§10.4 group A) ────────────────────────────────
    ClinicalQuestion(
      path: FieldPaths.unableToDrinkOrBreastfeed,
      icon: Icons.local_drink_rounded,
      prompt: (l10n) => l10n.dangerDrinkQuestion,
    ),
    ClinicalQuestion(
      path: FieldPaths.vomitsEverything,
      icon: Icons.sick_rounded,
      prompt: (l10n) => l10n.dangerVomitsQuestion,
    ),
    ClinicalQuestion(
      path: FieldPaths.convulsionsThisIllness,
      icon: Icons.bolt_rounded,
      prompt: (l10n) => l10n.dangerConvulsionsQuestion,
    ),
    ClinicalQuestion(
      path: FieldPaths.convulsingNow,
      icon: Icons.flash_on_rounded,
      prompt: (l10n) => l10n.dangerConvulsingNowQuestion,
    ),
    ClinicalQuestion(
      path: FieldPaths.lethargicOrUnconscious,
      icon: Icons.bedtime_rounded,
      prompt: (l10n) => l10n.dangerLethargicQuestion,
    ),

    // ── Breathing: observed first, then reported ────────────────────────────
    ClinicalQuestion(
      path: FieldPaths.chestIndrawing,
      icon: Icons.air_rounded,
      prompt: (l10n) => l10n.dangerChestQuestion,
    ),
    ClinicalQuestion(
      path: FieldPaths.stridorWhenCalm,
      icon: Icons.volume_up_rounded,
      prompt: (l10n) => l10n.dangerStridorQuestion,
    ),
    ClinicalQuestion(
      path: FieldPaths.grunting,
      icon: Icons.graphic_eq_rounded,
      prompt: (l10n) => l10n.qGrunting,
    ),
    ClinicalQuestion(
      path: FieldPaths.nasalFlaring,
      icon: Icons.face_rounded,
      prompt: (l10n) => l10n.qNasalFlaring,
    ),
    ClinicalQuestion(
      path: FieldPaths.severeRespiratoryDistress,
      icon: Icons.warning_amber_rounded,
      prompt: (l10n) => l10n.qSevereDistress,
    ),
    ClinicalQuestion(
      path: FieldPaths.cough,
      icon: Icons.masks_rounded,
      prompt: (l10n) => l10n.qCough,
    ),

    // ── General appearance ──────────────────────────────────────────────────
    ClinicalQuestion(
      path: FieldPaths.observedLethargic,
      icon: Icons.night_shelter_rounded,
      prompt: (l10n) => l10n.qObservedLethargic,
    ),

    // ── Fever ───────────────────────────────────────────────────────────────
    ClinicalQuestion(
      path: FieldPaths.fever,
      icon: Icons.thermostat_rounded,
      prompt: (l10n) => l10n.qFever,
    ),
    ClinicalQuestion(
      path: FieldPaths.stiffNeck,
      icon: Icons.accessibility_new_rounded,
      prompt: (l10n) => l10n.qStiffNeck,
    ),

    // ── Diarrhoea and dehydration ───────────────────────────────────────────
    ClinicalQuestion(
      path: FieldPaths.diarrhoea,
      icon: Icons.water_drop_rounded,
      prompt: (l10n) => l10n.dangerDiarrhoeaQuestion,
    ),
    ClinicalQuestion(
      path: FieldPaths.sunkenEyes,
      icon: Icons.remove_red_eye_rounded,
      prompt: (l10n) => l10n.qSunkenEyes,
    ),
    ClinicalQuestion(
      path: FieldPaths.skinPinch,
      icon: Icons.back_hand_rounded,
      prompt: (l10n) => l10n.qSkinPinch,
      kind: AnswerKind.choice,
      options: [
        QuestionOption(value: 'NORMAL', label: (l10n) => l10n.skinPinchNormal, icon: Icons.check_circle_outline_rounded),
        QuestionOption(value: 'SLOW', label: (l10n) => l10n.skinPinchSlow, icon: Icons.hourglass_bottom_rounded),
        QuestionOption(value: 'VERY_SLOW', label: (l10n) => l10n.skinPinchVerySlow, icon: Icons.error_outline_rounded),
      ],
    ),
    ClinicalQuestion(
      path: FieldPaths.drinkingPattern,
      icon: Icons.water_rounded,
      prompt: (l10n) => l10n.qDrinking,
      kind: AnswerKind.choice,
      options: [
        QuestionOption(value: 'NORMAL', label: (l10n) => l10n.drinkingNormal, icon: Icons.check_circle_outline_rounded),
        QuestionOption(value: 'EAGER_THIRSTY', label: (l10n) => l10n.drinkingEager, icon: Icons.local_drink_rounded),
        QuestionOption(value: 'POOR_OR_UNABLE', label: (l10n) => l10n.drinkingPoor, icon: Icons.error_outline_rounded),
      ],
    ),

    // ── Nutrition ───────────────────────────────────────────────────────────
    ClinicalQuestion(
      path: FieldPaths.oedemaBothFeet,
      icon: Icons.pan_tool_rounded,
      prompt: (l10n) => l10n.qOedema,
    ),
    ClinicalQuestion(
      path: FieldPaths.visibleSevereWasting,
      icon: Icons.monitor_weight_rounded,
      prompt: (l10n) => l10n.qWasting,
    ),

    // ── Measurements last: they need equipment (§10.7) ──────────────────────
    ClinicalQuestion(
      path: FieldPaths.respiratoryRate,
      icon: Icons.timer_rounded,
      prompt: (l10n) => l10n.qRespiratoryRate,
      kind: AnswerKind.numeric,
      numeric: const NumericSpec(unit: '/min', min: 10, max: 120),
      allowUnobtainable: true,
    ),
    ClinicalQuestion(
      path: FieldPaths.temperatureC,
      icon: Icons.thermostat_rounded,
      prompt: (l10n) => l10n.qTemperature,
      kind: AnswerKind.numeric,
      numeric: const NumericSpec(unit: '°C', min: 30, max: 43, decimals: 1),
      allowUnobtainable: true,
    ),
    ClinicalQuestion(
      path: FieldPaths.muacMm,
      icon: Icons.straighten_rounded,
      prompt: (l10n) => l10n.qMuac,
      kind: AnswerKind.numeric,
      numeric: const NumericSpec(unit: 'mm', min: 70, max: 250),
      allowUnobtainable: true,
    ),
  ];
}
