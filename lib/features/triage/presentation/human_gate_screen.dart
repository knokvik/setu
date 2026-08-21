import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../domain/assessment_draft.dart';
import '../domain/assessment_flow.dart';
import 'guided_danger_signs_screen.dart';
import 'providers.dart';
import 'question_catalogue.dart';

/// The human gate (SI-5, §9.6).
///
/// Everything the extractor produced arrives here as a *draft*. Until the
/// worker accepts a value it stays `EXTRACTED_UNCONFIRMED` and is invisible to
/// the engine. Rejecting a value drops it rather than recording a negative:
/// "the model was wrong" is not the same clinical fact as "the answer is no".
class HumanGateScreen extends ConsumerStatefulWidget {
  const HumanGateScreen({super.key});

  @override
  ConsumerState<HumanGateScreen> createState() => _HumanGateScreenState();
}

class _HumanGateScreenState extends ConsumerState<HumanGateScreen> {
  final Map<String, SourcedValue> _accepted = {};
  final Set<String> _rejected = {};

  AssessmentDraft? get _draft => switch (ref.read(assessmentSessionProvider)) {
    ExtractedDraft(:final draft) => draft,
    Confirmation(:final draft) => draft,
    ManualFallback(:final draft) => draft,
    _ => null,
  };

  /// Only fields the extractor drafted need confirming. Anything the worker
  /// already answered directly is not re-litigated here.
  List<MapEntry<String, SourcedValue>> get _pending {
    final draft = _draft;
    if (draft == null) return const [];
    return draft.fields.entries
        .where((entry) => entry.value.source == ClinicalSource.extractedUnconfirmed)
        .toList(growable: false);
  }

  void _accept(String path, SourcedValue value) => setState(() {
    _rejected.remove(path);
    _accepted[path] = SourcedValue(value: value.value, source: ClinicalSource.confirmedByWorker);
  });

  void _reject(String path) => setState(() {
    _accepted.remove(path);
    _rejected.add(path);
  });

  Future<void> _edit(String path, SourcedValue value) async {
    final controller = TextEditingController(text: value.value?.toString() ?? '');
    final l10n = AppLocalizations.of(context);

    final edited = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(QuestionCatalogue.forPath(path)?.prompt(l10n) ?? path),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.no)),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: Text(l10n.saveEdits),
          ),
        ],
      ),
    );

    if (edited == null || edited.isEmpty) return;
    _accept(path, SourcedValue(value: edited, source: ClinicalSource.confirmedByWorker));
  }

  void _continue() {
    final session = ref.read(assessmentSessionProvider.notifier);
    final state = ref.read(assessmentSessionProvider);

    // Guard against terminal or otherwise invalid states (e.g. PERSISTED_QUEUED
    // if the user navigated back after completing a previous assessment).
    if (state is! ExtractedDraft &&
        state is! Confirmation &&
        state is! ManualFallback) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    if (state is ExtractedDraft) {
      // ExtractedDraft → QuestionsComplete → Confirmation → FieldsConfirmed → MandatoryQuestions
      session.send(const QuestionsComplete());
      session.send(FieldsConfirmed(Map.of(_accepted)));
    } else if (state is Confirmation) {
      // Confirmation → FieldsConfirmed → MandatoryQuestions
      session.send(FieldsConfirmed(Map.of(_accepted)));
    } else if (state is ManualFallback) {
      // ManualFallback has no extracted fields to confirm; FieldsConfirmed is
      // not legal here. Skip straight to MandatoryQuestions via QuestionsComplete.
      session.send(const QuestionsComplete());
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const GuidedDangerSignsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pending = _pending;
    final draft = _draft;
    final manualFallback = ref.read(assessmentSessionProvider) is ManualFallback;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.humanGate),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: LanguageSwitcher()),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            SectionTitle(l10n.humanGate, subtitle: l10n.humanGateSubtitle),
            const SizedBox(height: 12),

            if (manualFallback) ...[
              Card(
                color: const Color(0xFFFFF5E3),
                child: const ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Icon(Icons.keyboard_alt_rounded, color: AppTheme.yellow),
                  title: Text('Manual entry available'),
                  subtitle: Text('Voice inference was unavailable. Continue by answering the questions manually.'),
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (draft?.capture.transcriptRaw != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F7F9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black12),
                ),
                child: Text(
                  draft!.capture.transcriptRaw!,
                  style: const TextStyle(fontSize: 17, height: 1.4),
                ),
              ),
              const SizedBox(height: 18),
            ],

            if (pending.isEmpty)
              Text(l10n.demoNoDangerSign, style: const TextStyle(fontSize: 17)),

            for (final entry in pending)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DraftFieldCard(
                  path: entry.key,
                  value: entry.value,
                  accepted: _accepted.containsKey(entry.key),
                  rejected: _rejected.contains(entry.key),
                  onAccept: () => _accept(entry.key, entry.value),
                  onReject: () => _reject(entry.key),
                  onEdit: () => _edit(entry.key, entry.value),
                ),
              ),

            const SizedBox(height: 20),
            PrimaryAction(label: l10n.next, onPressed: _continue),
            const SizedBox(height: 12),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}

class _DraftFieldCard extends StatelessWidget {
  const _DraftFieldCard({
    required this.path,
    required this.value,
    required this.accepted,
    required this.rejected,
    required this.onAccept,
    required this.onReject,
    required this.onEdit,
  });

  final String path;
  final SourcedValue value;
  final bool accepted;
  final bool rejected;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = QuestionCatalogue.forPath(path)?.prompt(l10n) ?? path;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.mic_none_rounded, size: 18, color: Colors.black45),
                const SizedBox(width: 6),
                Text(
                  '${value.value}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                if (accepted) const Icon(Icons.check_circle, color: AppTheme.green),
                if (rejected) const Icon(Icons.cancel, color: AppTheme.red),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onAccept,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(l10n.yes),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close_rounded),
                    label: Text(l10n.no),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_rounded),
                    label: Text(l10n.saveEdits),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
