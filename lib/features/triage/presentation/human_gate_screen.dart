import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../../../localization/localization_extensions.dart';
import '../domain/models.dart';
import 'providers.dart';
import 'result_screen.dart';

class HumanGateScreen extends ConsumerStatefulWidget {
  const HumanGateScreen({super.key});

  @override
  ConsumerState<HumanGateScreen> createState() => _HumanGateScreenState();
}

class _HumanGateScreenState extends ConsumerState<HumanGateScreen> {
  bool _processing = false;

  Future<void> _confirm() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _processing = true);
    final model = await ref.read(decisionModelProvider.future);
    final result = await model.evaluate(ref.read(draftProvider));
    if (result.flag == TriageFlag.needsMoreInfo) {
      if (mounted) {
        setState(() => _processing = false);
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.moreInformationNeeded),
            content: Text(
              '${l10n.blockingQuestions}\n\n${result.blockingQuestions.join('\n')}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.editDetails),
              ),
            ],
          ),
        );
      }
      return;
    }
    ref.read(draftProvider.notifier).setResult(result);
    if (mounted) {
      setState(() => _processing = false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ResultScreen()),
      );
    }
  }

  Future<void> _edit() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _EditDraftSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(draftProvider);
    final patient = draft.patient;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.confirmDetails),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageSwitcher(),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              const ProgressHeader(current: 6, total: 6),
              const SizedBox(height: 22),
              SectionTitle(l10n.humanGate, subtitle: l10n.humanGateSubtitle),
              const SizedBox(height: 8),
              Text(
                l10n.humanGateDescription,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Column(
                    children: [
                      FieldRow(
                        label: l10n.newPatient,
                        value: patient?.name ?? '—',
                        icon: Icons.person,
                      ),
                      FieldRow(
                        label: l10n.ageInMonths,
                        value: patient == null
                            ? '—'
                            : l10n.ageMonthsValue(patient.ageMonths),
                        icon: Icons.cake_outlined,
                      ),
                      FieldRow(
                        label: l10n.sex,
                        value: patient == null
                            ? '—'
                            : l10n.sexLabel(patient.sex),
                        icon: Icons.wc_rounded,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.guidedAnswers,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      FieldRow(
                        label: l10n.dangerDrinkQuestion,
                        value: l10n.answerLabel(draft.symptoms.unableToDrink),
                        icon: Icons.local_drink,
                      ),
                      FieldRow(
                        label: l10n.dangerVomitsQuestion,
                        value: l10n.answerLabel(
                          draft.symptoms.vomitsEverything,
                        ),
                        icon: Icons.sick,
                      ),
                      FieldRow(
                        label: l10n.dangerConvulsionsQuestion,
                        value: l10n.answerLabel(draft.symptoms.convulsions),
                        icon: Icons.bolt,
                      ),
                      FieldRow(
                        label: l10n.dangerConvulsingNowQuestion,
                        value: l10n.answerLabel(draft.symptoms.convulsingNow),
                        icon: Icons.flash_on,
                      ),
                      FieldRow(
                        label: l10n.dangerLethargicQuestion,
                        value: l10n.answerLabel(draft.symptoms.lethargic),
                        icon: Icons.bedtime,
                      ),
                      FieldRow(
                        label: l10n.dangerChestQuestion,
                        value: l10n.answerLabel(draft.symptoms.chestIndrawing),
                        icon: Icons.air,
                      ),
                      FieldRow(
                        label: l10n.dangerStridorQuestion,
                        value: l10n.answerLabel(draft.symptoms.stridorWhenCalm),
                        icon: Icons.volume_up,
                      ),
                      FieldRow(
                        label: l10n.dangerDiarrhoeaQuestion,
                        value: l10n.answerLabel(draft.symptoms.diarrhoea),
                        icon: Icons.water_drop,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Column(
                    children: [
                      FieldRow(
                        label: l10n.temperature,
                        value: draft.vitals.temperature == null
                            ? l10n.notRecorded
                            : '${draft.vitals.temperature} °C',
                        icon: Icons.thermostat,
                      ),
                      FieldRow(
                        label: l10n.respiratoryRate,
                        value: draft.vitals.respiratoryRate == null
                            ? l10n.notRecorded
                            : '${draft.vitals.respiratoryRate} / min',
                        icon: Icons.air,
                      ),
                      FieldRow(
                        label: l10n.muac,
                        value: draft.vitals.muac == null
                            ? l10n.notRecorded
                            : '${draft.vitals.muac} cm',
                        icon: Icons.straighten,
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
                        l10n.voiceTranscript,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        draft.transcript.isEmpty
                            ? l10n.noVoiceNote
                            : draft.transcript,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _edit,
                icon: const Icon(Icons.edit_rounded),
                label: Text(l10n.editDetails),
              ),
              const SizedBox(height: 12),
              PrimaryAction(
                label: l10n.confirmAndContinue,
                icon: Icons.verified_rounded,
                onPressed: _processing ? null : _confirm,
              ),
              const SizedBox(height: 14),
              const DisclaimerBanner(),
            ],
          ),
          if (_processing)
            Container(
              color: Colors.white.withValues(alpha: .9),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      l10n.processingOffline,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EditDraftSheet extends ConsumerStatefulWidget {
  const _EditDraftSheet();

  @override
  ConsumerState<_EditDraftSheet> createState() => _EditDraftSheetState();
}

class _EditDraftSheetState extends ConsumerState<_EditDraftSheet> {
  late final TextEditingController _temp;
  late final TextEditingController _rr;
  late final TextEditingController _muac;
  late final TextEditingController _text;
  late SymptomChecklist _symptoms;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(draftProvider);
    _temp = TextEditingController(
      text: draft.vitals.temperature?.toString() ?? '',
    );
    _rr = TextEditingController(
      text: draft.vitals.respiratoryRate?.toString() ?? '',
    );
    _muac = TextEditingController(text: draft.vitals.muac?.toString() ?? '');
    _text = TextEditingController(
      text: draft.freeTextSymptoms.isEmpty
          ? draft.transcript
          : draft.freeTextSymptoms,
    );
    _symptoms = draft.symptoms;
  }

  @override
  void dispose() {
    _temp.dispose();
    _rr.dispose();
    _muac.dispose();
    _text.dispose();
    super.dispose();
  }

  void _save() {
    ref.read(draftProvider.notifier).setSymptoms(_symptoms);
    ref
        .read(draftProvider.notifier)
        .setVitals(
          Vitals(
            temperature: double.tryParse(_temp.text),
            respiratoryRate: int.tryParse(_rr.text),
            muac: double.tryParse(_muac.text),
          ),
        );
    ref.read(draftProvider.notifier).setFreeText(_text.text);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 18,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.editDetails,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _AnswerDropdown(
                label: l10n.dangerDrinkQuestion,
                value: _symptoms.unableToDrink,
                onChanged: (value) => setState(
                  () => _symptoms = _symptoms.copyWith(unableToDrink: value),
                ),
              ),
              _AnswerDropdown(
                label: l10n.dangerVomitsQuestion,
                value: _symptoms.vomitsEverything,
                onChanged: (value) => setState(
                  () => _symptoms = _symptoms.copyWith(vomitsEverything: value),
                ),
              ),
              _AnswerDropdown(
                label: l10n.dangerConvulsionsQuestion,
                value: _symptoms.convulsions,
                onChanged: (value) => setState(
                  () => _symptoms = _symptoms.copyWith(convulsions: value),
                ),
              ),
              _AnswerDropdown(
                label: l10n.dangerConvulsingNowQuestion,
                value: _symptoms.convulsingNow,
                onChanged: (value) => setState(
                  () => _symptoms = _symptoms.copyWith(convulsingNow: value),
                ),
              ),
              _AnswerDropdown(
                label: l10n.dangerLethargicQuestion,
                value: _symptoms.lethargic,
                onChanged: (value) => setState(
                  () => _symptoms = _symptoms.copyWith(lethargic: value),
                ),
              ),
              _AnswerDropdown(
                label: l10n.dangerChestQuestion,
                value: _symptoms.chestIndrawing,
                onChanged: (value) => setState(
                  () => _symptoms = _symptoms.copyWith(chestIndrawing: value),
                ),
              ),
              _AnswerDropdown(
                label: l10n.dangerStridorQuestion,
                value: _symptoms.stridorWhenCalm,
                onChanged: (value) => setState(
                  () => _symptoms = _symptoms.copyWith(stridorWhenCalm: value),
                ),
              ),
              _AnswerDropdown(
                label: l10n.dangerDiarrhoeaQuestion,
                value: _symptoms.diarrhoea,
                onChanged: (value) => setState(
                  () => _symptoms = _symptoms.copyWith(diarrhoea: value),
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _temp,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: '${l10n.temperature} °C',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _rr,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.respiratoryRatePerMinute,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _muac,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: '${l10n.muac} cm'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _text,
                maxLines: 3,
                decoration: InputDecoration(labelText: l10n.freeTextSymptoms),
              ),
              const SizedBox(height: 18),
              PrimaryAction(
                label: l10n.saveEdits,
                icon: Icons.save_rounded,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerDropdown extends StatelessWidget {
  const _AnswerDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final Answer value;
  final ValueChanged<Answer?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<Answer>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: Answer.values
          .map(
            (answer) => DropdownMenuItem(
              value: answer,
              child: Text(l10n.answerLabel(answer)),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}
