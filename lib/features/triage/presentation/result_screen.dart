import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../../../localization/localization_extensions.dart';
import '../domain/models.dart';
import 'demo_traceability_card.dart';
import 'providers.dart';

class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({this.visit, super.key});

  final Visit? visit;

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    if (widget.visit == null) Future.microtask(_saveCurrentVisit);
  }

  Future<void> _saveCurrentVisit() async {
    if (_saved) return;
    final draft = ref.read(draftProvider);
    if (draft.patient == null || draft.result == null) return;
    final visit = Visit(
      id: const Uuid().v4(),
      patient: draft.patient!,
      createdAt: DateTime.now(),
      symptoms: draft.symptoms,
      vitals: draft.vitals,
      freeTextSymptoms: draft.freeTextSymptoms.isEmpty
          ? draft.transcript
          : draft.freeTextSymptoms,
      result: draft.result,
    );
    await ref.read(triageRepositoryProvider).saveVisit(visit);
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final visit = widget.visit;
    final draft = ref.watch(draftProvider);
    final result = visit?.result ?? draft.result;
    final patient = visit?.patient ?? draft.patient;
    if (result == null || patient == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final color = _color(result.flag);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.triageResult),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageSwitcher(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const OfflineBadge(),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              children: [
                Icon(_icon(result.flag), size: 58, color: Colors.white),
                const SizedBox(height: 12),
                Text(
                  l10n.triageFlagLabel(result.flag),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  patient.name,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${l10n.ageMonthsValue(patient.ageMonths)} · ${l10n.confidenceValue((result.confidence * 100).round())}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.whyFlag,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    result.reason,
                    style: const TextStyle(fontSize: 17, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.referralNote,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    result.referralNote,
                    style: const TextStyle(fontSize: 17, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.savedOffline,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.green,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _saved || widget.visit != null
                        ? l10n.caseStored
                        : l10n.savingLocally,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.ruleset}: ${AppConstants.rulesetVersion}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
          if (widget.visit != null) ...[
            const SizedBox(height: 12),
            const DemoTraceabilityCard(),
          ],
          const SizedBox(height: 18),
          const DisclaimerBanner(),
          const SizedBox(height: 18),
          PrimaryAction(
            label: l10n.done,
            icon: Icons.check_rounded,
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ],
      ),
    );
  }

  static Color _color(TriageFlag flag) => switch (flag) {
    TriageFlag.red => AppTheme.red,
    TriageFlag.yellow => AppTheme.yellow,
    TriageFlag.green => AppTheme.green,
    TriageFlag.needsMoreInfo => AppTheme.yellow,
    TriageFlag.outOfScope => AppTheme.navy,
  };
  static IconData _icon(TriageFlag flag) => switch (flag) {
    TriageFlag.red => Icons.priority_high_rounded,
    TriageFlag.yellow => Icons.schedule_rounded,
    TriageFlag.green => Icons.check_circle_rounded,
    TriageFlag.needsMoreInfo => Icons.help_outline_rounded,
    TriageFlag.outOfScope => Icons.help_rounded,
  };
}
