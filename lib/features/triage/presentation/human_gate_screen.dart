import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_widgets.dart';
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
    setState(() => _processing = true);
    final model = await ref.read(decisionModelProvider.future);
    final result = await model.evaluate(ref.read(draftProvider));
    if (result.flag == TriageFlag.needsMoreInfo) {
      if (mounted) {
        setState(() => _processing = false);
        await showDialog<void>(context: context, builder: (context) => AlertDialog(
          title: const Text('More information needed'),
          content: Text('Please answer these fields before a safe band can be shown:\n\n${result.blockingQuestions.join('\n')}'),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Edit details'))],
        ));
      }
      return;
    }
    ref.read(draftProvider.notifier).setResult(result);
    if (mounted) {
      setState(() => _processing = false);
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ResultScreen()));
    }
  }

  Future<void> _edit() async {
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => const _EditDraftSheet());
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(draftProvider);
    final patient = draft.patient;
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm details / तपासा')),
      body: Stack(children: [
        ListView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 28), children: [
          const ProgressHeader(current: 6, total: 6),
          const SizedBox(height: 22),
          const SectionTitle('Human gate', subtitle: 'निकालापूर्वी प्रत्येक माहिती तपासा'),
          const SizedBox(height: 8),
          const Text('Voice and manual inputs are drafts until you confirm them.', style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 18),
          Card(child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), child: Column(children: [
            FieldRow(label: 'Patient / रुग्ण', value: patient?.name ?? '—', icon: Icons.person),
            FieldRow(label: 'Age', value: '${patient?.ageMonths ?? '—'} months', icon: Icons.cake_outlined),
            FieldRow(label: 'Sex / लिंग', value: patient?.sex.label ?? '—', icon: Icons.wc_rounded),
          ]))),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Guided answers / प्रश्नांची उत्तरे', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            FieldRow(label: 'Can drink', value: draft.symptoms.unableToDrink == Answer.yes ? 'No / नाही' : draft.symptoms.unableToDrink.label, icon: Icons.local_drink),
            FieldRow(label: 'Vomits everything', value: draft.symptoms.vomitsEverything.label, icon: Icons.sick),
            FieldRow(label: 'Convulsions', value: draft.symptoms.convulsions.label, icon: Icons.bolt),
            FieldRow(label: 'Convulsing now', value: draft.symptoms.convulsingNow.label, icon: Icons.flash_on),
            FieldRow(label: 'Very sleepy', value: draft.symptoms.lethargic.label, icon: Icons.bedtime),
            FieldRow(label: 'Chest indrawing', value: draft.symptoms.chestIndrawing.label, icon: Icons.air),
            FieldRow(label: 'Stridor when calm', value: draft.symptoms.stridorWhenCalm.label, icon: Icons.volume_up),
            FieldRow(label: 'Diarrhoea', value: draft.symptoms.diarrhoea.label, icon: Icons.water_drop),
          ]))),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), child: Column(children: [
            FieldRow(label: 'Temperature', value: draft.vitals.temperature == null ? 'Not recorded' : '${draft.vitals.temperature} °C', icon: Icons.thermostat),
            FieldRow(label: 'Respiratory rate', value: draft.vitals.respiratoryRate == null ? 'Not recorded' : '${draft.vitals.respiratoryRate} / min', icon: Icons.air),
            FieldRow(label: 'MUAC', value: draft.vitals.muac == null ? 'Not recorded' : '${draft.vitals.muac} cm', icon: Icons.straighten),
          ]))),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Voice transcript / आवाज मजकूर', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(draft.transcript.isEmpty ? 'No voice note added.' : draft.transcript),
          ]))),
          const SizedBox(height: 18),
          OutlinedButton.icon(onPressed: _edit, icon: const Icon(Icons.edit_rounded), label: const Text('Edit details / माहिती बदला')),
          const SizedBox(height: 12),
          PrimaryAction(label: 'Confirm & get triage / निश्चित करा', icon: Icons.verified_rounded, onPressed: _processing ? null : _confirm),
          const SizedBox(height: 14),
          const DisclaimerBanner(),
        ]),
        if (_processing) Container(color: Colors.white.withValues(alpha: .9), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Processing offline…', style: TextStyle(fontWeight: FontWeight.w700))]))),
      ]),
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
    _temp = TextEditingController(text: draft.vitals.temperature?.toString() ?? '');
    _rr = TextEditingController(text: draft.vitals.respiratoryRate?.toString() ?? '');
    _muac = TextEditingController(text: draft.vitals.muac?.toString() ?? '');
    _text = TextEditingController(text: draft.freeTextSymptoms.isEmpty ? draft.transcript : draft.freeTextSymptoms);
    _symptoms = draft.symptoms;
  }

  @override
  void dispose() {
    _temp.dispose(); _rr.dispose(); _muac.dispose(); _text.dispose(); super.dispose();
  }

  void _save() {
    ref.read(draftProvider.notifier).setSymptoms(_symptoms);
    ref.read(draftProvider.notifier).setVitals(Vitals(temperature: double.tryParse(_temp.text), respiratoryRate: int.tryParse(_rr.text), muac: double.tryParse(_muac.text)));
    ref.read(draftProvider.notifier).setFreeText(_text.text);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.viewInsetsOf(context).bottom + 18), child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Edit details', style: Theme.of(context).textTheme.titleLarge), IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))]),
      const SizedBox(height: 10),
      _AnswerDropdown(label: 'Can drink?', value: _symptoms.unableToDrink, onChanged: (value) => setState(() => _symptoms = _symptoms.copyWith(unableToDrink: value))),
      _AnswerDropdown(label: 'Vomits everything?', value: _symptoms.vomitsEverything, onChanged: (value) => setState(() => _symptoms = _symptoms.copyWith(vomitsEverything: value))),
      _AnswerDropdown(label: 'Convulsions?', value: _symptoms.convulsions, onChanged: (value) => setState(() => _symptoms = _symptoms.copyWith(convulsions: value))),
      _AnswerDropdown(label: 'Convulsing now?', value: _symptoms.convulsingNow, onChanged: (value) => setState(() => _symptoms = _symptoms.copyWith(convulsingNow: value))),
      _AnswerDropdown(label: 'Very sleepy?', value: _symptoms.lethargic, onChanged: (value) => setState(() => _symptoms = _symptoms.copyWith(lethargic: value))),
      _AnswerDropdown(label: 'Chest indrawing?', value: _symptoms.chestIndrawing, onChanged: (value) => setState(() => _symptoms = _symptoms.copyWith(chestIndrawing: value))),
      _AnswerDropdown(label: 'Stridor when calm?', value: _symptoms.stridorWhenCalm, onChanged: (value) => setState(() => _symptoms = _symptoms.copyWith(stridorWhenCalm: value))),
      _AnswerDropdown(label: 'Diarrhoea?', value: _symptoms.diarrhoea, onChanged: (value) => setState(() => _symptoms = _symptoms.copyWith(diarrhoea: value))),
      const SizedBox(height: 4),
      TextField(controller: _temp, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Temperature °C')),
      const SizedBox(height: 10),
      TextField(controller: _rr, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Respiratory rate / min')),
      const SizedBox(height: 10),
      TextField(controller: _muac, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'MUAC cm')),
      const SizedBox(height: 10),
      TextField(controller: _text, maxLines: 3, decoration: const InputDecoration(labelText: 'Free text symptoms / इतर लक्षणे')),
      const SizedBox(height: 18),
      PrimaryAction(label: 'Save edits / जतन करा', icon: Icons.save_rounded, onPressed: _save),
    ]))));
  }
}

class _AnswerDropdown extends StatelessWidget {
  const _AnswerDropdown({required this.label, required this.value, required this.onChanged});
  final String label;
  final Answer value;
  final ValueChanged<Answer?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<Answer>(initialValue: value, decoration: InputDecoration(labelText: label), items: Answer.values.map((answer) => DropdownMenuItem(value: answer, child: Text(answer.label))).toList(), onChanged: onChanged);
}
