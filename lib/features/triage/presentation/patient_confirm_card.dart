import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/localization_extensions.dart';
import '../domain/records.dart';

/// Priority 3 #17 — the confirm card.
///
/// One screen between choosing a patient and assessing one, because in a busy
/// household picking the wrong sibling from a list is easy, and every downstream
/// record would then be attached to the wrong child.
class PatientConfirmCard extends StatelessWidget {
  const PatientConfirmCard({
    super.key,
    required this.patient,
    required this.onConfirm,
    required this.onReject,
  });

  final PatientRecord patient;
  final VoidCallback onConfirm;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.confirmChildTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(l10n.confirmChildTitle, subtitle: l10n.confirmChildSubtitle),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      // Photo placeholder: the slot exists so the layout does
                      // not shift when photo capture arrives.
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7F4EF),
                          borderRadius: BorderRadius.circular(48),
                        ),
                        child: const Icon(Icons.person, size: 52, color: AppTheme.teal),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.photoPlaceholder,
                        style: const TextStyle(color: Colors.black45, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        patient.displayLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),
                      _Row(label: l10n.newPatient, value: patient.localCode),
                      _Row(label: l10n.ageInMonths, value: l10n.ageMonthsValue(patient.ageMonths)),
                      _Row(label: l10n.sex, value: l10n.patientSexLabel(patient.sex)),
                      if (patient.village != null && patient.village!.isNotEmpty)
                        _Row(label: l10n.village, value: patient.village!),
                      // Shown masked, and only when consent was actually
                      // recorded — an id without consent is treated as absent.
                      if (patient.hasUsableAbha)
                        _Row(label: 'ABHA', value: AbhaId.mask(patient.abhaId!)),
                    ],
                  ),
                ),
              ),
              if (!patient.isInClinicalScope) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.yellow.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: AppTheme.yellow),
                      const SizedBox(width: 8),
                      Expanded(child: Text(l10n.outOfScopeBody)),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              PrimaryAction(
                label: l10n.confirmYes,
                icon: Icons.check_rounded,
                onPressed: onConfirm,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onReject,
                icon: const Icon(Icons.close_rounded),
                label: Text(l10n.confirmNo, style: const TextStyle(fontSize: 17)),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              ),
              const SizedBox(height: 12),
              const DisclaimerBanner(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.black54, fontSize: 16)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      ],
    ),
  );
}
