import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../history/presentation/history_screen.dart';
import '../../triage/domain/models.dart';
import '../../triage/presentation/basic_info_screen.dart';
import '../../triage/presentation/guided_danger_signs_screen.dart';
import '../../triage/presentation/human_gate_screen.dart';
import '../../triage/presentation/patient_screen.dart';
import '../../triage/presentation/result_screen.dart';
import '../../triage/presentation/vitals_screen.dart';
import '../../triage/presentation/voice_recording_screen.dart';

/// Full-screen version of the page directory.
class ScreenDirectoryScreen extends StatelessWidget {
  const ScreenDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All screens / सर्व पाने')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: const [
          OfflineBadge(),
          SizedBox(height: 20),
          ScreenDirectoryContent(),
          SizedBox(height: 8),
          DisclaimerBanner(),
        ],
      ),
    );
  }
}

/// Reusable page options shown directly on Home and in the full directory.
///
/// Tapping a page opens the actual screen implementation. The normal worker
/// workflow remains sequential when using “Start new check-up”.
class ScreenDirectoryContent extends StatelessWidget {
  const ScreenDirectoryContent({super.key});

  @override
  Widget build(BuildContext context) {
    final pages = <_PageEntry>[
      _PageEntry(
        title: 'New patient / रुग्ण निवडा',
        subtitle: 'Select an existing child or create a new patient',
        icon: Icons.person_add_alt_1_rounded,
        builder: (_) => const PatientScreen(),
      ),
      _PageEntry(
        title: 'Age & basic info / माहिती',
        subtitle: 'Enter name, age, and sex',
        icon: Icons.badge_outlined,
        builder: (_) => const BasicInfoScreen(),
      ),
      _PageEntry(
        title: 'Danger signs / धोक्याची चिन्हे',
        subtitle: 'One guided Yes / No / Unknown question at a time',
        icon: Icons.checklist_rounded,
        builder: (_) => const GuidedDangerSignsScreen(),
      ),
      _PageEntry(
        title: 'Vitals / जीवनचिन्हे',
        subtitle: 'Temperature, respiratory rate, and MUAC',
        icon: Icons.monitor_heart_outlined,
        builder: (_) => const VitalsScreen(),
      ),
      _PageEntry(
        title: 'Voice recording / आवाज',
        subtitle: 'Record a Hindi or Marathi voice note',
        icon: Icons.mic_rounded,
        builder: (_) => const VoiceRecordingScreen(),
      ),
      _PageEntry(
        title: 'Human Gate / तपासा',
        subtitle: 'Review and confirm all collected information',
        icon: Icons.verified_user_outlined,
        builder: (_) => const HumanGateScreen(),
      ),
      _PageEntry(
        title: 'Triage result / निकाल',
        subtitle: 'Example saved result screen',
        icon: Icons.flag_outlined,
        builder: (_) => ResultScreen(visit: _demoVisit()),
      ),
      _PageEntry(
        title: 'History / नोंदी',
        subtitle: 'View locally saved cases',
        icon: Icons.history_rounded,
        builder: (_) => const HistoryScreen(),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(
          'All Setu pages',
          subtitle: 'Open any page directly. For a real assessment, use Start new check-up and follow the guided order.',
        ),
        const SizedBox(height: 18),
        ...pages.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE7F4EF),
                  foregroundColor: AppTheme.teal,
                  child: Icon(entry.icon),
                ),
                title: Text(
                  entry.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(entry.subtitle),
                trailing: const Icon(Icons.arrow_forward_rounded),
                onTap: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: entry.builder)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static Visit _demoVisit() {
    final patient = Patient(
      id: 'screen-preview-patient',
      name: 'Demo child',
      ageMonths: 8,
      sex: Sex.female,
      createdAt: DateTime(2026, 1, 1),
    );
    return Visit(
      id: 'screen-preview-visit',
      patient: patient,
      createdAt: DateTime(2026, 1, 1),
      symptoms: const SymptomChecklist(
        unableToDrink: Answer.no,
        vomitsEverything: Answer.no,
        convulsions: Answer.no,
        convulsingNow: Answer.no,
        lethargic: Answer.no,
        chestIndrawing: Answer.no,
        stridorWhenCalm: Answer.no,
        diarrhoea: Answer.no,
      ),
      vitals: const Vitals(temperature: 37.1, respiratoryRate: 30, muac: 13.2),
      freeTextSymptoms: 'Demo result for screen review.',
      result: const TriageResult(
        flag: TriageFlag.green,
        reason: 'No danger sign was selected in this screen preview.',
        referralNote:
            'Routine: continue observation and return if the child worsens.',
        confidence: 0.9,
        firedRuleIds: ['SCREEN-PREVIEW'],
      ),
    );
  }
}

class _PageEntry {
  const _PageEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final WidgetBuilder builder;
}
