import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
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
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.allScreens),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageSwitcher(),
          ),
        ],
      ),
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
    final l10n = AppLocalizations.of(context);
    final pages = <_PageEntry>[
      _PageEntry(
        title: l10n.newPatient,
        subtitle: l10n.screenNewPatientSubtitle,
        icon: Icons.person_add_alt_1_rounded,
        builder: (_) => const PatientScreen(),
      ),
      _PageEntry(
        title: l10n.ageBasicInfo,
        subtitle: l10n.screenBasicInfoSubtitle,
        icon: Icons.badge_outlined,
        builder: (_) => const BasicInfoScreen(),
      ),
      _PageEntry(
        title: l10n.dangerSigns,
        subtitle: l10n.screenDangerSubtitle,
        icon: Icons.checklist_rounded,
        builder: (_) => const GuidedDangerSignsScreen(),
      ),
      _PageEntry(
        title: l10n.vitals,
        subtitle: l10n.screenVitalsSubtitle,
        icon: Icons.monitor_heart_outlined,
        builder: (_) => const VitalsScreen(),
      ),
      _PageEntry(
        title: l10n.voiceRecording,
        subtitle: l10n.screenVoiceSubtitle,
        icon: Icons.mic_rounded,
        builder: (_) => const VoiceRecordingScreen(),
      ),
      _PageEntry(
        title: l10n.confirmDetails,
        subtitle: l10n.screenHumanGateSubtitle,
        icon: Icons.verified_user_outlined,
        builder: (_) => const HumanGateScreen(),
      ),
      _PageEntry(
        title: l10n.triageResult,
        subtitle: l10n.screenResultSubtitle,
        icon: Icons.flag_outlined,
        builder: (_) => ResultScreen(visit: _demoVisit(l10n)),
      ),
      _PageEntry(
        title: l10n.history,
        subtitle: l10n.screenHistorySubtitle,
        icon: Icons.history_rounded,
        builder: (_) => const HistoryScreen(),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(l10n.allScreens, subtitle: l10n.allScreensSubtitle),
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

  static Visit _demoVisit(AppLocalizations l10n) {
    final patient = Patient(
      id: 'screen-preview-patient',
      name: l10n.demoChild,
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
      freeTextSymptoms: l10n.demoResultForReview,
      result: TriageResult(
        flag: TriageFlag.green,
        reason: l10n.demoNoDangerSign,
        referralNote: l10n.demoRoutineObservation,
        confidence: 0.9,
        firedRuleIds: const ['SCREEN-PREVIEW'],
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
