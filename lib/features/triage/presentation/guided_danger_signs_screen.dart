import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../domain/assessment_flow.dart';
import 'providers.dart';
import 'question_catalogue.dart';
import 'result_screen.dart';
import 'vitals_screen.dart';
import '../../voice/presentation/form_mic_button.dart';

/// §10.5 — one question per screen, phrased as something the worker can
/// physically observe, covering every field the ruleset's RED rules need.
///
/// The list is derived from the loaded ruleset rather than hard-coded, so the
/// UI can never collect fewer fields than the engine requires (SI-3).
class GuidedDangerSignsScreen extends ConsumerStatefulWidget {
  const GuidedDangerSignsScreen({super.key});

  @override
  ConsumerState<GuidedDangerSignsScreen> createState() => _GuidedDangerSignsScreenState();
}

class _GuidedDangerSignsScreenState extends ConsumerState<GuidedDangerSignsScreen> {
  List<ClinicalQuestion> _questions = const [];
  int _index = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final session = ref.read(assessmentSessionProvider.notifier);
      // Manual path: voice is optional and converges on the same questions.
      if (ref.read(assessmentSessionProvider) is PatientSelected) {
        session.send(const BeginAssessment());
        session.send(const ChooseManual());
        session.send(const QuestionsComplete());
      }
      setState(() => _questions = QuestionCatalogue.forPaths(session.outstandingQuestions));
    });
  }

  ClinicalQuestion? get _current => _index < _questions.length ? _questions[_index] : null;

  void _advance() {
    if (_index < _questions.length - 1) {
      setState(() => _index++);
    } else {
      _finish();
    }
  }

  /// Records an answer. "Unknown" deliberately records nothing, so the field
  /// stays unanswered and the engine keeps asking rather than reading it as
  /// "no" (SI-3).
  void _answer(String path, SourcedValue? value) {
    if (value != null) {
      ref.read(assessmentSessionProvider.notifier).answer(path, value);
    }
    _advance();
  }

  void _markUnobtainable(String path) {
    ref.read(assessmentSessionProvider.notifier).markUnobtainable(path);
    _advance();
  }

  Future<void> _finish() async {
    setState(() => _busy = true);
    final session = ref.read(assessmentSessionProvider.notifier);

    // MandatoryQuestions → VitalsCapture requires QuestionsComplete first.
    // NeedsMoreInfo already sent QuestionsComplete in its own re-entry path
    // (see _finish's NeedsMoreInfo branch below), so skip for that state.
    final currentState = ref.read(assessmentSessionProvider);
    if (currentState is MandatoryQuestions) {
      session.send(const QuestionsComplete());
    }

    final state = await session.evaluate();
    if (!mounted) return;

    if (state is NeedsMoreInfo) {
      // The engine named exactly what is still missing; re-ask only that.
      session.send(const QuestionsComplete());
      setState(() {
        _questions = QuestionCatalogue.forPaths(state.blockingQuestions);
        _index = 0;
        _busy = false;
      });
      return;
    }

    setState(() => _busy = false);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ResultScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final question = _current;

    if (_busy || question == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.dangerSigns)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dangerSigns),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: LanguageSwitcher()),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProgressHeader(current: _index + 1, total: _questions.length),
              const SizedBox(height: 8),
              Text(
                l10n.questionProgress(_index + 1, _questions.length),
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 24),
              Center(
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F4EF),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Icon(question.icon, size: 48, color: AppTheme.teal),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                question.prompt(l10n),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: _AnswerArea(
                    key: ValueKey(question.path),
                    question: question,
                    onAnswer: (value) => _answer(question.path, value),
                    onUnobtainable: () => _markUnobtainable(question.path),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerArea extends StatefulWidget {
  const _AnswerArea({
    super.key,
    required this.question,
    required this.onAnswer,
    required this.onUnobtainable,
  });

  final ClinicalQuestion question;
  final void Function(SourcedValue? value) onAnswer;
  final VoidCallback onUnobtainable;

  @override
  State<_AnswerArea> createState() => _AnswerAreaState();
}

class _AnswerAreaState extends State<_AnswerArea> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submitNumeric(AppLocalizations l10n) {
    final spec = widget.question.numeric!;
    final parsed = num.tryParse(_controller.text.trim());
    if (parsed == null) {
      setState(() => _error = l10n.enterValue);
      return;
    }
    if (!spec.isPlausible(parsed)) {
      setState(() => _error = l10n.valueOutOfRange);
      return;
    }
    widget.onAnswer(SourcedValue(
      value: spec.decimals == 0 ? parsed.toInt() : parsed,
      source: ClinicalSource.measured,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return switch (widget.question.kind) {
      AnswerKind.yesNo => Column(
        children: [
          _AnswerButton(
            label: l10n.yes,
            icon: Icons.check_circle_outline_rounded,
            color: AppTheme.red,
            onTap: () => widget.onAnswer(const SourcedValue.guided('YES')),
          ),
          const SizedBox(height: 12),
          _AnswerButton(
            label: l10n.no,
            icon: Icons.cancel_outlined,
            color: AppTheme.green,
            onTap: () => widget.onAnswer(const SourcedValue.guided('NO')),
          ),
          const SizedBox(height: 12),
          // Records nothing: the engine will ask again rather than assume "no".
          _AnswerButton(
            label: l10n.unknown,
            icon: Icons.help_outline_rounded,
            color: AppTheme.yellow,
            onTap: () => widget.onAnswer(null),
          ),
        ],
      ),
      AnswerKind.choice => Column(
        children: [
          for (final option in widget.question.options) ...[
            _AnswerButton(
              label: option.label(l10n),
              icon: option.icon,
              color: AppTheme.teal,
              onTap: () => widget.onAnswer(SourcedValue.confirmed(option.value)),
            ),
            const SizedBox(height: 12),
          ],
          _AnswerButton(
            label: l10n.unknown,
            icon: Icons.help_outline_rounded,
            color: AppTheme.yellow,
            onTap: () => widget.onAnswer(null),
          ),
        ],
      ),
      AnswerKind.numeric => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.question.numeric!.decimals > 0,
            ),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              suffixText: widget.question.numeric!.unit,
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 12),
          FormMicButton(
            language: Localizations.localeOf(context).languageCode,
            onTranscript: (text) {
              _controller.text = text;
              _controller.selection = TextSelection.collapsed(offset: text.length);
              setState(() => _error = null);
            },
          ),
          const SizedBox(height: 20),
          // Counting breaths by eye for a full minute is error-prone, so the
          // respiratory rate gets a dedicated timed tap counter (§3.5).
          if (widget.question.path == FieldPaths.respiratoryRate) ...[
            OutlinedButton.icon(
              onPressed: () async {
                final counted = await Navigator.of(context).push<int>(
                  MaterialPageRoute(builder: (_) => const RespiratoryRateCounterScreen()),
                );
                if (counted != null) {
                  widget.onAnswer(SourcedValue(value: counted, source: ClinicalSource.measured));
                }
              },
              icon: const Icon(Icons.touch_app_rounded),
              label: Text(l10n.qRespiratoryRate, style: const TextStyle(fontSize: 17)),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            ),
            const SizedBox(height: 12),
          ],
          PrimaryAction(label: l10n.next, onPressed: () => _submitNumeric(l10n)),
          const SizedBox(height: 20),
          // §10.7 — honest about equipment the worker does not have. This
          // floors the band at YELLOW rather than blocking the assessment.
          OutlinedButton.icon(
            onPressed: widget.onUnobtainable,
            icon: const Icon(Icons.block_rounded),
            label: Text(l10n.cannotCheck, style: const TextStyle(fontSize: 18)),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.cannotCheckHint,
            style: const TextStyle(color: Colors.black54, fontSize: 15),
          ),
        ],
      ),
    };
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    // §6.4 — 56 px minimum touch target.
    height: 62,
    child: OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: color),
      label: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: BorderSide(color: Colors.black26, width: 1.2),
      ),
    ),
  );
}
