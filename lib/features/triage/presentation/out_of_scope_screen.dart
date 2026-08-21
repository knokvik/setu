import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/records.dart';

/// SI-6 terminal screen. No band is shown, because the engine deliberately
/// refuses to produce one outside 2–59 months.
class OutOfScopeScreen extends StatelessWidget {
  const OutOfScopeScreen({super.key, required this.reason, required this.patient});

  final String reason;
  final PatientRecord patient;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.flagOutOfScope)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon + text, never colour alone (§6.4).
              Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 40, color: AppTheme.yellow),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.flagOutOfScope,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                '${patient.displayLabel} · ${l10n.ageMonthsValue(patient.ageMonths)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(reason, style: const TextStyle(fontSize: 18, height: 1.4)),
              const SizedBox(height: 16),
              Text(l10n.outOfScopeBody, style: const TextStyle(fontSize: 18, height: 1.4)),
              const Spacer(),
              PrimaryAction(
                label: l10n.next,
                onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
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
