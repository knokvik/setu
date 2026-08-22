import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/localization_extensions.dart';
import '../domain/assessment_flow.dart';
import 'providers.dart';
import 'question_catalogue.dart';
import 'ticket_screen.dart';

/// §6.4 layout order: band -> reasons -> what to do next -> referral -> save.
/// Reasons are never behind a tap, and the band is always icon + text, never
/// colour alone.
class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({super.key});

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (ref.read(assessmentSessionProvider) is ResultShown) {
        await ref.read(assessmentSessionProvider.notifier).generateReferral();
      }
    });
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final session = ref.read(assessmentSessionProvider.notifier);
    await session.confirmSaved();
    if (!mounted) return;
    setState(() => _busy = false);

    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.assessmentSavedOffline)),
    );

    // Priority 2 — hand the family something they can carry to the PHC. If
    // ticket issuance failed for any reason the assessment is still safely
    // saved, so fall back to home rather than blocking on it.
    final ticket = session.controller.ticket;
    if (ticket == null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TicketScreen(
          ticket: ticket,
          referralNote: session.referral?.plainText,
        ),
      ),
    );
  }

  /// SI-4 — escalation only. There is no counterpart that lowers a band.
  Future<void> _escalate() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.escalateTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.escalateHint),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(labelText: l10n.escalateNoteLabel),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(l10n.no)),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.escalateAction),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    await ref.read(assessmentSessionProvider.notifier).escalateToRed(
      note: controller.text.trim().isEmpty ? null : controller.text.trim(),
    );
    if (!mounted) return;
    await ref.read(assessmentSessionProvider.notifier).generateReferral();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(assessmentSessionProvider);
    final session = ref.read(assessmentSessionProvider.notifier);

    final result = switch (state) {
      ResultShown(:final result) => result,
      ReferralGenerated(:final result) => result,
      PersistedQueued(:final result) => result,
      _ => null,
    };

    if (result == null || _busy) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.triageResult)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final band = result.band;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.triageResult)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            _BandHeader(band: band, label: l10n.bandLabel(band)),
            const SizedBox(height: 24),

            // Reasons, always visible (§6.4).
            _Section(title: l10n.whyThisBand),
            for (final rule in result.firedRules)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ReasonTile(rule: rule),
              ),

            if (result.flooredBy.isNotEmpty) ...[
              const SizedBox(height: 12),
              _Section(title: l10n.notCheckedLabel),
              for (final path in result.flooredBy)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.help_outline_rounded, size: 20, color: AppTheme.yellow),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_label(path, l10n), style: const TextStyle(fontSize: 17))),
                    ],
                  ),
                ),
            ],

            const SizedBox(height: 20),
            _Section(title: l10n.whatToDoNext),
            Text(_advice(result.adviceKey, l10n), style: const TextStyle(fontSize: 18, height: 1.4)),

            const SizedBox(height: 24),
            _Section(title: l10n.referralNote),
            if (session.referral != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F7F9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black12),
                ),
                child: SelectableText(
                  session.referral!.plainText,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.35),
                ),
              ),
            const SizedBox(height: 10),
            if (session.referral != null)
              OutlinedButton.icon(
                onPressed: () => Clipboard.setData(
                  ClipboardData(text: session.referral!.plainText),
                ),
                icon: const Icon(Icons.copy_rounded),
                label: Text(l10n.referralNote),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              ),

            const SizedBox(height: 24),
            // SI-4: available on every band, and one-directional.
            if (band != TriageBand.red)
              OutlinedButton.icon(
                onPressed: _escalate,
                icon: const Icon(Icons.arrow_upward_rounded, color: AppTheme.red),
                label: Text(
                  l10n.escalateTitle,
                  style: const TextStyle(color: AppTheme.red, fontSize: 17, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  side: const BorderSide(color: AppTheme.red, width: 1.5),
                ),
              ),

            const SizedBox(height: 16),
            PrimaryAction(
              label: l10n.finishAndSave,
              icon: Icons.save_rounded,
              onPressed: state is ReferralGenerated ? _save : null,
            ),
            const SizedBox(height: 16),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }

  String _label(String path, AppLocalizations l10n) =>
      QuestionCatalogue.forPath(path)?.prompt(l10n) ?? path;

  String _advice(String key, AppLocalizations l10n) => switch (key) {
    'advice.red.urgent_referral' => l10n.flagRed,
    'advice.yellow.prompt_phc' => l10n.flagYellow,
    'advice.green.routine_followup' => l10n.flagGreen,
    _ => l10n.moreInformationNeeded,
  };
}

class _BandHeader extends StatelessWidget {
  const _BandHeader({required this.band, required this.label});

  final TriageBand band;
  final String label;

  @override
  Widget build(BuildContext context) {
    // Icon + text carry the meaning; colour is reinforcement only, because a
    // colour-blind worker on a washed-out screen must still read the band.
    final (colour, icon) = switch (band) {
      TriageBand.red => (AppTheme.red, Icons.emergency_rounded),
      TriageBand.yellow => (AppTheme.yellow, Icons.warning_amber_rounded),
      TriageBand.green => (AppTheme.green, Icons.check_circle_outline_rounded),
      _ => (AppTheme.teal, Icons.help_outline_rounded),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colour, width: 2),
      ),
      child: Row(
        children: [
          Icon(icon, size: 44, color: colour),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: colour),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
  );
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({required this.rule});
  final FiredRule rule;

  @override
  Widget build(BuildContext context) {
    final colour = switch (rule.severity) {
      RuleSeverity.red => AppTheme.red,
      RuleSeverity.yellow => AppTheme.yellow,
      RuleSeverity.green => AppTheme.green,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.circle, size: 12, color: colour),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rule.reasonText, style: const TextStyle(fontSize: 18, height: 1.35)),
              // The rule id is what makes the decision auditable.
              Text(
                rule.sourceRef == null ? rule.ruleId : '${rule.ruleId} · ${rule.sourceRef}',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
