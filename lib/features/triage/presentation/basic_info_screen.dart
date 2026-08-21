import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../../../localization/localization_extensions.dart';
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
    final patient = createPatient(
      PatientFormData(
        name: _nameController.text.trim(),
        ageMonths: int.parse(_ageController.text),
        sex: _sex,
      ),
    );
    await ref.read(triageRepositoryProvider).savePatient(patient);
    ref.read(draftProvider.notifier).setPatient(patient);
    if (mounted)
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const GuidedDangerSignsScreen()),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ageBasicInfo),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageSwitcher(),
          ),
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
              validator: (value) =>
                  value == null || value.trim().isEmpty ? l10n.enterName : null,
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
                if (age < 2 || age > 59) return l10n.ageRange;
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Sex>(
              initialValue: _sex,
              decoration: InputDecoration(labelText: l10n.sex),
              items: Sex.values
                  .map(
                    (sex) => DropdownMenuItem(
                      value: sex,
                      child: Text(l10n.sexLabel(sex)),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _sex = value ?? Sex.unknown),
            ),
            const SizedBox(height: 28),
            PrimaryAction(label: l10n.next, onPressed: _continue),
            const SizedBox(height: 12),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}
