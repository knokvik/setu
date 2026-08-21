import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_widgets.dart';
import '../domain/models.dart';
import 'guided_danger_signs_screen.dart';
import 'patient_screen.dart';
import 'providers.dart';

class BasicInfoScreen extends ConsumerStatefulWidget {
  const BasicInfoScreen({super.key});

  @override
  ConsumerState<BasicInfoScreen> createState() => _BasicInfoScreenState();
}

class _BasicInfoScreenState extends ConsumerState<BasicInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  Sex _sex = Sex.unknown;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final patient = createPatient(PatientFormData(name: _nameController.text.trim(), ageMonths: int.parse(_ageController.text), sex: _sex));
    await ref.read(triageRepositoryProvider).savePatient(patient);
    ref.read(draftProvider.notifier).setPatient(patient);
    if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GuidedDangerSignsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Age & basic info / माहिती')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
          const ProgressHeader(current: 1, total: 6),
          const SizedBox(height: 24),
          const SectionTitle('Tell us about the child', subtitle: 'मुलाबद्दल थोडी माहिती'),
          const SizedBox(height: 20),
          TextFormField(controller: _nameController, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Child name / मुलाचे नाव'), validator: (value) => value == null || value.trim().isEmpty ? 'Enter a name' : null),
          const SizedBox(height: 16),
          TextFormField(controller: _ageController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age in months / वय (महिने)', helperText: 'Starter scope: 2 to 59 months'), validator: (value) {
            final age = int.tryParse(value ?? '');
            if (age == null) return 'Enter age in months';
            if (age < 0 || age > 120) return 'Enter a valid age';
            return null;
          }),
          const SizedBox(height: 16),
          DropdownButtonFormField<Sex>(initialValue: _sex, decoration: const InputDecoration(labelText: 'Sex / लिंग'), items: Sex.values.map((sex) => DropdownMenuItem(value: sex, child: Text(sex.label))).toList(), onChanged: (value) => setState(() => _sex = value ?? Sex.unknown)),
          const SizedBox(height: 28),
          PrimaryAction(label: 'Next / पुढे', onPressed: _continue),
          const SizedBox(height: 12),
          const DisclaimerBanner(),
        ]),
      ),
    );
  }
}
