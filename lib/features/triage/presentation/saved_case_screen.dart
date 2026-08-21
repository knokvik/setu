import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/localization_extensions.dart';
import '../domain/records.dart';

/// Read-only view of a saved assessment.
///
/// Deliberately has no edit affordance: clinical records are append-only
/// (SI-7), and there is no path here that could lower a band (SI-4).
class SavedCaseScreen extends StatelessWidget {
  const SavedCaseScreen({super.key, required this.record, this.patientLabel});

  final AssessmentRecord record;
  final String? patientLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = record.result;
    final (colour, icon) = switch (result.band) {
      TriageBand.red => (AppTheme.red, Icons.emergency_rounded),
      TriageBand.yellow => (AppTheme.yellow, Icons.warning_amber_rounded),
      TriageBand.green => (AppTheme.green, Icons.check_circle_outline_rounded),
      _ => (AppTheme.teal, Icons.help_outline_rounded),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.triageResult)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colour.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colour, width: 2),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 40, color: colour),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.bandLabel(result.band),
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: colour),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (patientLabel != null)
              Text(patientLabel!, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            Text(
              '${l10n.ageMonthsValue(record.document.patient.ageMonths)} · '
              '${l10n.patientSexLabel(record.document.patient.sex)}',
              style: const TextStyle(color: Colors.black54, fontSize: 16),
            ),
            const SizedBox(height: 20),

            Text(l10n.whyThisBand, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (final rule in result.firedRules)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('• ${rule.reasonText}  [${rule.ruleId}]',
                    style: const TextStyle(fontSize: 17, height: 1.35)),
              ),

            if (result.flooredBy.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(l10n.notCheckedLabel,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              for (final path in result.flooredBy)
                Text('• $path', style: const TextStyle(fontSize: 16, color: Colors.black54)),
            ],

            const SizedBox(height: 20),
            Text(l10n.referralNote, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F7F9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black12),
              ),
              child: SelectableText(
                record.referralText,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.35),
              ),
            ),

            const SizedBox(height: 16),
            // SI-9 — the versions that produced this decision.
            Text(
              'Ruleset ${result.rulesetVersion} · Engine ${result.engineVersion}',
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}
