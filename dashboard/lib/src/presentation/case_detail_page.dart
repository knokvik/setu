import 'package:core_model/core_model.dart';
import 'package:core_referral/core_referral.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_api.dart';
import 'dashboard_providers.dart';
import 'theme.dart';

/// §6a.3 — the case as a clinician needs to read it.
///
/// The two blocks that matter most are the ones a naive implementation leaves
/// out: the danger signs that were screened and found **absent**, and what
/// could not be measured. Both exist to stop the doctor phoning the ASHA back.
class CaseDetailPage extends ConsumerWidget {
  const CaseDetailPage({super.key, required this.assessmentId});

  final String assessmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(caseDetailProvider(assessmentId));

    return Scaffold(
      appBar: AppBar(title: const Text('Case review')),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(error is DashboardApiException ? error.detail : '$error'),
          ),
        ),
        data: (data) => _CaseBody(detail: data),
      ),
    );
  }
}

class _CaseBody extends ConsumerWidget {
  const _CaseBody({required this.detail});

  final CaseDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final band = detail.result.band.wireName;
    final colour = BandTheme.colour(band);
    final document = detail.document;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colour.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colour, width: 2),
          ),
          child: Row(
            children: [
              Icon(BandTheme.icon(band), color: colour, size: 40),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(BandTheme.label(band),
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w900, color: colour)),
                    Text(
                      '${detail.patient?['local_code'] ?? document.patientId} · '
                      '${ReferralNoteBuilder.formatAge(document.patient.ageMonths)} · '
                      '${document.patient.sex.wireName}',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        _CautionBanners(detail: detail),

        _Section(
          title: 'Why this band',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final rule in detail.result.firedRules)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '• ${rule.reasonText}  [${rule.ruleId}]'
                    '${rule.sourceRef == null ? '' : '  (${rule.sourceRef})'}',
                    style: const TextStyle(fontSize: 16, height: 1.4),
                  ),
                ),
            ],
          ),
        ),

        // 6a.3 — the explicit negative. Absence of a danger sign is clinical
        // information, and stating it removes a phone call.
        _Section(
          title: 'Danger signs screened',
          child: Column(
            children: [
              for (final path in FieldPaths.mandatoryDangerSigns)
                _AnswerRow(
                  label: ReferralLabels.field(path, 'en'),
                  value: document.fields[path],
                ),
            ],
          ),
        ),

        _Section(
          title: 'Vitals',
          child: Column(
            children: [
              for (final path in const [
                FieldPaths.temperatureC,
                FieldPaths.respiratoryRate,
                FieldPaths.muacMm,
              ])
                _AnswerRow(
                  label: ReferralLabels.field(path, 'en'),
                  value: document.fields[path],
                ),
            ],
          ),
        ),

        if (detail.flooredBy.isNotEmpty)
          _Section(
            title: 'Not assessed / limitations',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final path in detail.flooredBy)
                  Text('• ${ReferralLabels.field(path, 'en')} — not measured; '
                      'related criteria could not be excluded.'),
              ],
            ),
          ),

        _Section(
          title: 'Referral note as the worker saw it',
          child: SelectableText(
            detail.referralText,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.35),
          ),
        ),

        if (detail.history.length > 1)
          _Section(
            title: 'Patient timeline',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in detail.history)
                  Text('• ${entry['band']} — ${entry['received_at']}'
                      '${entry['supersedes_id'] != null ? '  (correction)' : ''}'),
              ],
            ),
          ),

        const SizedBox(height: 8),
        _ReviewPanel(detail: detail),
        const SizedBox(height: 24),
        const Text(
          'This summary is a triage aid for clinician review. It is not a diagnosis.',
          style: TextStyle(color: Colors.black54),
        ),
      ],
    );
  }
}

class _CautionBanners extends StatelessWidget {
  const _CautionBanners({required this.detail});
  final CaseDetail detail;

  @override
  Widget build(BuildContext context) {
    final banners = <String>[
      if (detail.escalatedByWorker)
        'Raised to RED by the health worker, not by a rule threshold.',
      if (detail.clockSkew)
        'The device clock differed from the server by more than 10 minutes.',
      if (detail.verified == false)
        'The server re-ran the ruleset and reached a different band.',
      if (detail.rulesetUnknown)
        'This case used a ruleset version this server cannot verify.',
    ];
    if (banners.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: BandTheme.yellow.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: BandTheme.yellow),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final banner in banners)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 20, color: BandTheme.yellow),
                  const SizedBox(width: 8),
                  Expanded(child: Text(banner)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AnswerRow extends StatelessWidget {
  const _AnswerRow({required this.label, required this.value});

  final String label;
  final SourcedValue? value;

  @override
  Widget build(BuildContext context) {
    final known = value != null && value!.isKnown;
    final unobtainable = value?.isUnobtainable ?? false;

    final text = known
        ? '${value!.value}'
        : unobtainable
            ? 'not measured'
            : 'not recorded';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: known ? Colors.black87 : BandTheme.yellow,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    ),
  );
}

/// §15.3 — agreement capture. This is validation data for human-reviewed rule
/// refinement; it never changes the stored band and never edits a rule.
class _ReviewPanel extends ConsumerStatefulWidget {
  const _ReviewPanel({required this.detail});
  final CaseDetail detail;

  @override
  ConsumerState<_ReviewPanel> createState() => _ReviewPanelState();
}

class _ReviewPanelState extends ConsumerState<_ReviewPanel> {
  String _outcome = 'REVIEWED';
  String? _agreement;
  String? _clinicianBand;
  final _notes = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await ref.read(apiProvider).submitReview(
        assessmentId: widget.detail.assessmentId,
        outcome: _outcome,
        agreement: _agreement,
        clinicianBand: _clinicianBand,
        notes: _notes.text,
      );
      ref.invalidate(queueProvider);
      ref.invalidate(caseDetailProvider(widget.detail.assessmentId));
      if (mounted) setState(() => _message = 'Review recorded.');
    } on DashboardApiException catch (error) {
      if (mounted) setState(() => _message = error.detail);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canReview = ref.watch(sessionProvider)?.canReview ?? false;
    if (!canReview) return const SizedBox.shrink();

    return _Section(
      title: 'Record review',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final outcome in const ['REVIEWED', 'NEEDS_MORE_INFO', 'ESCALATED'])
                ChoiceChip(
                  label: Text(outcome.replaceAll('_', ' ').toLowerCase()),
                  selected: _outcome == outcome,
                  onSelected: (_) => setState(() => _outcome = outcome),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Do you agree with the band?'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in const {
                'AGREE': 'Agree',
                'SHOULD_BE_HIGHER': 'Should be higher',
                'SHOULD_BE_LOWER': 'Should be lower',
              }.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: _agreement == entry.key,
                  onSelected: (_) => setState(
                    () => _agreement = _agreement == entry.key ? null : entry.key,
                  ),
                ),
            ],
          ),
          if (_agreement != null && _agreement != 'AGREE') ...[
            const SizedBox(height: 14),
            const Text('What band would you assign?'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final band in const ['RED', 'YELLOW', 'GREEN'])
                  ChoiceChip(
                    label: Text(band),
                    selected: _clinicianBand == band,
                    onSelected: (_) => setState(
                      () => _clinicianBand = _clinicianBand == band ? null : band,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _notes,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? 'Saving…' : 'Save review'),
              ),
              const SizedBox(width: 12),
              if (_message != null) Text(_message!),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Recorded as validation data. It does not change this case’s band '
            'and never edits a rule.',
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
