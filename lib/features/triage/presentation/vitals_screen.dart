import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_widgets.dart';
import '../domain/models.dart';
import 'providers.dart';
import 'voice_recording_screen.dart';

class VitalsScreen extends ConsumerStatefulWidget {
  const VitalsScreen({super.key});

  @override
  ConsumerState<VitalsScreen> createState() => _VitalsScreenState();
}

class _VitalsScreenState extends ConsumerState<VitalsScreen> {
  final _temperatureController = TextEditingController();
  final _muacController = TextEditingController();
  int _respiratoryRate = 0;

  @override
  void initState() {
    super.initState();
    final vitals = ref.read(draftProvider).vitals;
    if (vitals.temperature != null) _temperatureController.text = vitals.temperature!.toString();
    if (vitals.muac != null) _muacController.text = vitals.muac!.toString();
    _respiratoryRate = vitals.respiratoryRate ?? 0;
  }

  @override
  void dispose() {
    _temperatureController.dispose();
    _muacController.dispose();
    super.dispose();
  }

  void _continue() {
    ref.read(draftProvider.notifier).setVitals(Vitals(
      temperature: double.tryParse(_temperatureController.text),
      respiratoryRate: _respiratoryRate == 0 ? null : _respiratoryRate,
      muac: double.tryParse(_muacController.text),
    ));
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VoiceRecordingScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vitals / मोजमाप')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
        const ProgressHeader(current: 4, total: 6),
        const SizedBox(height: 24),
        const SectionTitle('Measure and enter vitals', subtitle: 'मोजमाप काळजीपूर्वक भरा'),
        const SizedBox(height: 18),
        TextField(controller: _temperatureController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Temperature / तापमान', suffixText: '°C', helperText: 'Leave blank if not measured')),
        const SizedBox(height: 18),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Respiratory rate / श्वास दर', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Count breaths for 60 seconds.', style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 12),
          Row(children: [
            _CounterButton(icon: Icons.remove, onTap: () => setState(() => _respiratoryRate = (_respiratoryRate - 1).clamp(0, 200))),
            Expanded(child: Text('$_respiratoryRate', textAlign: TextAlign.center, style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w800))),
            _CounterButton(icon: Icons.add, onTap: () => setState(() => _respiratoryRate = (_respiratoryRate + 1).clamp(0, 200))),
          ]),
          const SizedBox(height: 6),
          Align(alignment: Alignment.center, child: Text(_respiratoryRate == 0 ? 'Not recorded yet' : 'breaths / minute')),
        ]))),
        const SizedBox(height: 18),
        TextField(controller: _muacController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'MUAC / हाताचा घेर', suffixText: 'cm', helperText: 'Optional nutrition screening measure')),
        const SizedBox(height: 28),
        PrimaryAction(label: 'Next: voice note / पुढे', onPressed: _continue),
        const SizedBox(height: 12),
        const DisclaimerBanner(),
      ]),
    );
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(width: 58, height: 58, child: IconButton.filledTonal(onPressed: onTap, icon: Icon(icon, size: 28)));
}
