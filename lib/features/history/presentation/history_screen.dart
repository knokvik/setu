import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../../triage/domain/models.dart';
import '../../triage/presentation/providers.dart';
import '../../triage/presentation/providers.dart';
import '../../triage/presentation/saved_case_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final visits = ref.watch(recentCasesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.savedCases),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 8),
            child: LanguageSwitcher(),
          ),
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: _HistoryConnectivity(),
          ),
        ],
      ),
      body: visits.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              '${l10n.couldNotOpenSavedCases}\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _HistoryOverview(cases: items),
            const SizedBox(height: 22),
            if (items.isEmpty) const _EmptyHistory(),
            if (items.isNotEmpty) ...[
              SectionTitle(
                l10n.caseSummaries,
                subtitle: l10n.caseSummariesSubtitle,
              ),
              const SizedBox(height: 12),
              ...items.map(
                (summary) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _HistoryCaseCard(summary: summary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoryConnectivity extends StatelessWidget {
  const _HistoryConnectivity();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: AppLocalizations.of(context).offlineReady,
      child: Container(
        width: 42,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFFE5F4EF),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(
              3,
              (index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Container(
                  width: 4,
                  height: 7 + index * 4,
                  decoration: BoxDecoration(
                    color: AppTheme.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryOverview extends StatelessWidget {
  const _HistoryOverview({required this.cases});

  final List<CaseSummary> cases;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final urgent = cases.where((summary) {
      final band = summary.band;
      return band == TriageBand.red || band == TriageBand.yellow;
    }).length;
    final routine = cases
        .where((summary) => summary.band == TriageBand.green)
        .length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, Color(0xFF1C7180)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.savedWork,
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            l10n.savedWorkDescription,
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _SummaryMetric(value: '${cases.length}', label: l10n.savedCount),
              const SizedBox(width: 10),
              _SummaryMetric(value: '$urgent', label: l10n.reviewCount),
              const SizedBox(width: 10),
              _SummaryMetric(value: '$routine', label: l10n.routineCount),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCaseCard extends StatelessWidget {
  const _HistoryCaseCard({required this.summary});

  final CaseSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final band = summary.band;
    final color = _bandColor(band);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(
          builder: (_) => SavedCaseScreen(
            record: summary.record,
            patientLabel: summary.displayLabel,
          ),
        )),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _BandBadge(band: band, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.displayLabel,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_ageLabel(l10n, summary.ageMonths)} · ${_formatDate(summary.createdAt)}',
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 28),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: color, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        summary.primaryReason.isEmpty
                            ? l10n.savingLocally
                            : summary.primaryReason,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _DetailChip(
                    icon: Icons.thermostat_rounded,
                    label: _vital(summary, FieldPaths.temperatureC) == null
                        ? '${l10n.temperature} —'
                        : '${_vital(summary, FieldPaths.temperatureC)}°C',
                  ),
                  _DetailChip(
                    icon: Icons.air_rounded,
                    label:
                        '${_vital(summary, FieldPaths.respiratoryRate) ?? '—'} ${l10n.breathsMinute}',
                  ),
                  _DetailChip(
                    icon: Icons.straighten_rounded,
                    label:
                        '${_vital(summary, FieldPaths.muacMm) ?? '—'} mm ${l10n.muac}',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  l10n.openFullSummary,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _ageLabel(AppLocalizations l10n, int months) {
    if (months < 12) return l10n.ageMonthsValue(months);
    final years = months ~/ 12;
    final remainder = months % 12;
    return remainder == 0
        ? l10n.yearsValue(years)
        : l10n.yearsMonthsValue(years, remainder);
  }

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  /// Reads a measured vital for the summary row, or null when it was never
  /// measured — which the row renders as an em dash rather than a zero.
  static Object? _vital(CaseSummary summary, String path) {
    final value = summary.record.document.fields[path];
    return value != null && value.isKnown ? value.value : null;
  }

  static Color _bandColor(TriageBand band) => switch (band) {
    TriageBand.red => AppTheme.red,
    TriageBand.yellow || TriageBand.needsMoreInfo => AppTheme.yellow,
    TriageBand.green => AppTheme.green,
    TriageBand.outOfScope => AppTheme.navy,
  };
}

class _BandBadge extends StatelessWidget {
  const _BandBadge({required this.band, required this.color});

  final TriageBand band;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.flag_rounded, color: color, size: 25),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: AppTheme.teal),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.black54),
        ),
      ],
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          children: [
            Icon(
              Icons.folder_open_rounded,
              size: 70,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 14),
            Text(
              l10n.noSavedCases,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              l10n.noSavedCasesSubtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                height: 1.35,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 18),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}
