import 'package:flutter/material.dart';
import 'package:core_model/core_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_api.dart';
import 'case_detail_page.dart';
import 'dashboard_providers.dart';
import 'theme.dart';

/// §6a.2 — RED first, then oldest within a band. The server does the ordering;
/// the client never re-sorts, so the queue a doctor sees is the queue the
/// server can be audited on.
class QueuePage extends ConsumerWidget {
  const QueuePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(queueProvider);
    final filter = ref.watch(queueFilterProvider);
    final session = ref.watch(sessionProvider);
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Case queue'),
        actions: [
          if (session != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(child: Text(session.role)),
            ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(queueProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => ref.read(sessionProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          const _ReportsStrip(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                for (final band in const [null, 'RED', 'YELLOW', 'GREEN'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(band ?? 'All'),
                      selected: filter.band == band,
                      onSelected: (_) => ref.read(queueFilterProvider.notifier).setBand(band),
                    ),
                  ),
                const Spacer(),
                for (final entry in const {'NEW': 'Unreviewed', 'REVIEWED': 'Reviewed', null: 'All'}.entries)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: filter.status == entry.key,
                      onSelected: (_) =>
                          ref.read(queueFilterProvider.notifier).setStatus(entry.key),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: queue.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _QueueError(error: error),
              data: (page) => page.items.isEmpty
                  ? const Center(child: Text('Nothing waiting.'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: page.items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _CaseRow(summary: page.items[index], now: now),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Feature 35 — counts by flag, with unreviewed REDs called out.
class _ReportsStrip extends ConsumerWidget {
  const _ReportsStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider).valueOrNull;
    if (stats == null) return const SizedBox(height: 8);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          _Metric(
            label: 'Unreviewed RED',
            value: '${stats.unreviewedRed}',
            colour: stats.unreviewedRed > 0 ? BandTheme.red : BandTheme.green,
            emphasise: stats.unreviewedRed > 0,
          ),
          _Metric(
            label: 'RED total',
            value: '${stats.byBand['RED']?.total ?? 0}',
            colour: BandTheme.red,
          ),
          _Metric(
            label: 'YELLOW',
            value: '${stats.byBand['YELLOW']?.total ?? 0}',
            colour: BandTheme.yellow,
          ),
          _Metric(
            label: 'GREEN',
            value: '${stats.byBand['GREEN']?.total ?? 0}',
            colour: BandTheme.green,
          ),
          _Metric(label: 'Pending review', value: '${stats.unreviewed}', colour: BandTheme.navy),
          _Metric(label: 'All cases', value: '${stats.total}', colour: BandTheme.navy),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.colour,
    this.emphasise = false,
  });

  final String label;
  final String value;
  final Color colour;
  final bool emphasise;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: emphasise ? Border.all(color: colour, width: 2) : null,
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: colour,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54)),
          ],
        ),
      ),
    ),
  );
}

class _QueueError extends StatelessWidget {
  const _QueueError({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    final message = error is DashboardApiException
        ? (error as DashboardApiException).detail
        : error.toString();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Could not load the queue.\n$message', textAlign: TextAlign.center),
      ),
    );
  }
}

class _CaseRow extends StatelessWidget {
  const _CaseRow({required this.summary, required this.now});

  final CaseSummary summary;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final band = summary.band.wireName;
    final colour = BandTheme.colour(band);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CaseDetailPage(assessmentId: summary.assessmentId)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon + word, never colour alone.
              Icon(BandTheme.icon(band), color: colour, size: 30),
              const SizedBox(width: 14),
              SizedBox(
                width: 168,
                child: Text(
                  BandTheme.label(band),
                  style: TextStyle(fontWeight: FontWeight.w800, color: colour),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        summary.patientLocalCode ?? summary.assessmentId,
                        if (summary.ageMonths != null) '${summary.ageMonths} mo',
                      ].join(' · '),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (summary.primaryReason != null)
                      Text(summary.primaryReason!,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              // §6b caution banners, so a doctor is never misled by a record
              // whose provenance is uncertain.
              if (summary.escalatedByWorker)
                const _Flag(label: 'Worker escalated', icon: Icons.arrow_upward_rounded),
              if (summary.clockSkew)
                const _Flag(label: 'Clock skew', icon: Icons.schedule_rounded),
              if (summary.verified == false)
                const _Flag(label: 'Unverified', icon: Icons.report_problem_outlined),
              if (summary.rulesetUnknown)
                const _Flag(label: 'Unknown ruleset', icon: Icons.help_outline_rounded),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatWaiting(summary.waitingFor(now)),
                    style: TextStyle(
                      fontWeight: summary.isOverdue(now) ? FontWeight.w900 : FontWeight.w500,
                      color: summary.isOverdue(now) ? BandTheme.red : Colors.black54,
                    ),
                  ),
                  if (summary.reviewed)
                    const Text('Reviewed', style: TextStyle(color: Colors.black45)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Flag extends StatelessWidget {
  const _Flag({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Icon(icon, size: 20, color: BandTheme.yellow),
    ),
  );
}
