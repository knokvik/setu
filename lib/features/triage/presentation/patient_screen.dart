import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../domain/models.dart';
import 'basic_info_screen.dart';
import 'guided_danger_signs_screen.dart';
import 'providers.dart';

class PatientScreen extends ConsumerStatefulWidget {
  const PatientScreen({super.key});

  @override
  ConsumerState<PatientScreen> createState() => _PatientScreenState();
}

class _PatientScreenState extends ConsumerState<PatientScreen> {
  @override
  void initState() {
    super.initState();
    // Riverpod state must not be changed while this route is mounting.
    // Reset after the first frame so a new assessment starts cleanly without
    // triggering "Tried to modify a provider while the widget tree was building".
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(draftProvider.notifier).reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final patients = ref.watch(patientsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('New patient / रुग्ण निवडा')),
      body: patients.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const _CreatePatientPrompt(),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const OfflineBadge(),
            const SizedBox(height: 22),
            const SectionTitle(
              'Who are you checking?',
              subtitle: 'आजची तपासणी कोणासाठी?',
            ),
            const SizedBox(height: 18),
            PrimaryAction(
              label: 'Add new patient / नवीन रुग्ण',
              icon: Icons.person_add_alt_1_rounded,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BasicInfoScreen()),
              ),
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 26),
              const Text(
                'Saved patients / जतन रुग्ण',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ...items.map(
                (patient) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE7F4EF),
                        foregroundColor: AppTheme.teal,
                        child: Icon(Icons.person),
                      ),
                      title: Text(
                        patient.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${patient.ageMonths} months · ${patient.sex.label}',
                      ),
                      trailing: const Icon(Icons.arrow_forward_rounded),
                      onTap: () {
                        ref.read(draftProvider.notifier).setPatient(patient);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GuidedDangerSignsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CreatePatientPrompt extends StatelessWidget {
  const _CreatePatientPrompt();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'No saved patient list available. You can still create a new patient.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            PrimaryAction(
              label: 'Create patient',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BasicInfoScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PatientFormData {
  PatientFormData({
    required this.name,
    required this.ageMonths,
    required this.sex,
  });
  final String name;
  final int ageMonths;
  final Sex sex;
}

Patient createPatient(PatientFormData data) => Patient(
  id: const Uuid().v4(),
  name: data.name,
  ageMonths: data.ageMonths,
  sex: data.sex,
  createdAt: DateTime.now(),
);
