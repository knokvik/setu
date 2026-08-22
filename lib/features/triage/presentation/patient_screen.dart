import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../../../localization/localization_extensions.dart';
import '../domain/assessment_flow.dart';
import '../domain/records.dart';
import 'basic_info_screen.dart';
import 'guided_danger_signs_screen.dart';
import 'out_of_scope_screen.dart';
import 'patient_confirm_card.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(assessmentSessionProvider.notifier).reset();
    });
  }

  /// Priority 3 #17 — confirm the child before anything clinical happens.
  /// Picking the wrong sibling from a list is easy in a busy household, and
  /// every downstream record would then belong to the wrong child.
  void _open(PatientRecord patient) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PatientConfirmCard(
          patient: patient,
          onReject: () => Navigator.of(context).pop(),
          onConfirm: () => _startAssessment(patient),
        ),
      ),
    );
  }

  /// SI-6 — an out-of-scope child is routed away before any assessment starts.
  Future<void> _startAssessment(PatientRecord patient) async {
    final session = ref.read(assessmentSessionProvider.notifier);
    final state = await session.selectPatient(patient);
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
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
    final patients = ref.watch(patientSearchProvider);
    final query = ref.watch(patientSearchQueryProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.newPatient),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: LanguageSwitcher()),
        ],
      ),
      body: patients.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const _CreatePatientPrompt(),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const OfflineBadge(),
            const SizedBox(height: 22),
            SectionTitle(l10n.whoChecking, subtitle: l10n.whoCheckingSubtitle),
            const SizedBox(height: 18),
            PrimaryAction(
              label: l10n.addNewPatient,
              icon: Icons.person_add_alt_1_rounded,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BasicInfoScreen()),
              ),
            ),
            const SizedBox(height: 18),
            // Priority 3 #18 — local search, works with no network.
            TextField(
              onChanged: ref.read(patientSearchQueryProvider.notifier).set,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                labelText: l10n.searchPatients,
                border: const OutlineInputBorder(),
              ),
            ),
            if (items.isEmpty && query.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(l10n.noMatches, textAlign: TextAlign.center),
            ],
            if (items.isNotEmpty) ...[
              const SizedBox(height: 26),
              Text(l10n.savedPatients, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ...items.map(
                (patient) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFE7F4EF),
                        foregroundColor: patient.isInClinicalScope ? AppTheme.teal : AppTheme.yellow,
                        child: Icon(patient.isInClinicalScope ? Icons.person : Icons.info_outline),
                      ),
                      title: Text(
                        patient.displayLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${patient.localCode} · ${l10n.ageMonthsValue(patient.ageMonths)}'
                        ' · ${l10n.patientSexLabel(patient.sex)}',
                      ),
                      trailing: const Icon(Icons.arrow_forward_rounded),
                      onTap: () => _open(patient),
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
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.noSavedPatients, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            PrimaryAction(
              label: l10n.addNewPatient,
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
    this.village,
    this.caregiverContact,
    this.abhaId,
    this.abhaConsentAt,
  });

  final String name;
  final int ageMonths;
  final PatientSex sex;
  final String? village;
  final String? caregiverContact;
  final String? abhaId;
  final DateTime? abhaConsentAt;
}

PatientRecord createPatient(PatientFormData data, {required String localCode}) {
  final now = DateTime.now();
  return PatientRecord(
    id: const Uuid().v4(),
    localCode: localCode,
    name: data.name.trim().isEmpty ? null : data.name.trim(),
    ageMonths: data.ageMonths,
    sex: data.sex,
    village: data.village,
    caregiverContact: data.caregiverContact,
    createdAt: now,
    updatedAt: now,
    abhaId: data.abhaId,
    abhaConsentAt: data.abhaConsentAt,
  );
}
