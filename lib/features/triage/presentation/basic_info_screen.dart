import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../../../localization/localization_extensions.dart';
import '../domain/assessment_flow.dart';
import 'guided_danger_signs_screen.dart';
import 'out_of_scope_screen.dart';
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
  final _villageController = TextEditingController();
  PatientSex _sex = PatientSex.unknown;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _villageController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final store = ref.read(clinicalStoreProvider);
    final patient = createPatient(
      PatientFormData(
        name: _nameController.text.trim(),
        ageMonths: int.parse(_ageController.text),
        sex: _sex,
        village: _villageController.text.trim().isEmpty ? null : _villageController.text.trim(),
      ),
      localCode: await store.patients.nextLocalCode(),
    );
    await store.patients.save(patient);

    final state = await ref.read(assessmentSessionProvider.notifier).selectPatient(patient);
    if (!mounted) return;

    setState(() => _saving = false);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => state is OutOfScope
            ? OutOfScopeScreen(reason: state.reason, patient: state.patient)
            : const GuidedDangerSignsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ageBasicInfo),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: LanguageSwitcher()),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const ProgressHeader(current: 1, total: 6),
            const SizedBox(height: 24),
            SectionTitle(l10n.tellAboutChild),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.childName),
              // A name is not required to triage a child (§7.4).
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ageController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.ageInMonths,
                helperText: l10n.starterScope,
              ),
              validator: (value) {
                final age = int.tryParse(value ?? '');
                if (age == null) return l10n.enterAge;
                // Out-of-scope ages are allowed here and routed by SI-6 on the
                // next screen, so the record still exists for the PHC.
                if (age < 0 || age > 216) return l10n.ageRange;
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _villageController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.village),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<PatientSex>(
              initialValue: _sex,
              decoration: InputDecoration(labelText: l10n.sex),
              items: PatientSex.values
                  .map((sex) => DropdownMenuItem(value: sex, child: Text(l10n.patientSexLabel(sex))))
                  .toList(),
              onChanged: (value) => setState(() => _sex = value ?? PatientSex.unknown),
            ),
            const SizedBox(height: 28),
            PrimaryAction(label: l10n.next, onPressed: _saving ? null : _continue),
            const SizedBox(height: 12),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}
