import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';

/// Presentation-only demo metrics for the screen preview.
///
/// These values are intentionally hardcoded and must never be passed to the
/// clinical decision engine or presented as patient-specific confidence.
class DemoTraceabilityCard extends StatelessWidget {
  const DemoTraceabilityCard({super.key});

  static const _traceScore = 94;
  static const _dataCompleteness = 87;
  static const _evidenceCoverage = 100;
  static const _offlinePath = 100;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.insights_rounded, color: AppTheme.teal),
                const SizedBox(width: 8),
                Text(
                  l10n.demoTraceScore,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.demoTraceDescription,
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 16),
            _MetricRow(
              label: l10n.traceability,
              value: _traceScore,
              color: AppTheme.teal,
            ),
            _MetricRow(
              label: l10n.dataCompleteness,
              value: _dataCompleteness,
              color: AppTheme.yellow,
            ),
            _MetricRow(
              label: l10n.ruleEvidenceLinked,
              value: _evidenceCoverage,
              color: AppTheme.green,
            ),
            _MetricRow(
              label: l10n.offlinePathReady,
              value: _offlinePath,
              color: AppTheme.green,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                '$value/100',
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: .14),
            ),
          ),
        ],
      ),
    );
  }
}
