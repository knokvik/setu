import 'package:core_triage/core_triage.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/language_switcher.dart';
import '../../../localization/localization_extensions.dart';
import '../../history/presentation/history_screen.dart';
import '../../triage/domain/models.dart';
import '../../triage/presentation/guided_danger_signs_screen.dart';
import '../../triage/presentation/human_gate_screen.dart';
import '../../triage/presentation/patient_screen.dart';
import '../../triage/presentation/providers.dart';
import '../../triage/presentation/saved_case_screen.dart';
import '../../triage/presentation/vitals_screen.dart';
import '../../triage/presentation/voice_recording_screen.dart';
import '../../voice/presentation/live_talk_screen.dart';
import '../../voice/presentation/voice_pack_settings_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import 'screen_directory_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _tab = 0;

  void _openHistory() {
    _scaffoldKey.currentState?.closeDrawer();
    setState(() => _tab = 2);
  }

  void _openLiveTalk() {
    _scaffoldKey.currentState?.closeDrawer();
    setState(() => _tab = 1);
  }

  void _openSettings() {
    _scaffoldKey.currentState?.closeDrawer();
    setState(() => _tab = 3);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      key: _scaffoldKey,
      drawer: _SetuDrawer(
        onHome: () {
          _scaffoldKey.currentState?.closeDrawer();
          setState(() => _tab = 0);
        },
        onHistory: _openHistory,
        onLiveTalk: _openLiveTalk,
        onSettings: _openSettings,
      ),
      body: SafeArea(
        child: switch (_tab) {
          0 => _HomeBody(
            onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
            onOpenHistory: _openHistory,
          ),
          1 => const LiveTalkScreen(),
          2 => const HistoryScreen(),
          _ => const SettingsScreen(),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: l10n.home,
          ),
          const NavigationDestination(
            icon: Icon(Icons.mic_none_rounded),
            selectedIcon: Icon(Icons.mic_rounded),
            label: 'Live Talk',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: l10n.history,
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody({required this.onOpenMenu, required this.onOpenHistory});

  final VoidCallback onOpenMenu;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(recentCasesProvider);
    final l10n = AppLocalizations.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SetuTopBar(onMenu: onOpenMenu),
          const SizedBox(height: 18),
          const _WelcomeBlock(),
          const SizedBox(height: 16),
          const _OfflineCarousel(),
          const SizedBox(height: 24),
          SectionTitle(l10n.quickActions, subtitle: l10n.quickActionsSubtitle),
          const SizedBox(height: 12),
          _ShortcutGrid(onOpenHistory: onOpenHistory),
          const SizedBox(height: 26),
          SectionTitle(
            l10n.assessmentTools,
            subtitle: l10n.assessmentToolsSubtitle,
          ),
          const SizedBox(height: 12),
          _FunctionTile(
            icon: Icons.checklist_rounded,
            title: l10n.guidedDangerSigns,
            subtitle: l10n.guidedDangerSignsSubtitle,
            screen: const GuidedDangerSignsScreen(),
          ),
          _FunctionTile(
            icon: Icons.monitor_heart_outlined,
            title: l10n.vitals,
            subtitle: l10n.vitalsSubtitle,
            screen: const RespiratoryRateCounterScreen(),
          ),
          _FunctionTile(
            icon: Icons.verified_user_outlined,
            title: l10n.humanGate,
            subtitle: l10n.humanGateSubtitle,
            screen: const HumanGateScreen(),
          ),
          const SizedBox(height: 26),
          _RecentCasesSection(visits: visits, onOpenHistory: onOpenHistory),
          const SizedBox(height: 22),
          const DisclaimerBanner(),
          const SizedBox(height: 16),
          Center(
            child: Text(
              l10n.appVersionOffline(AppConstants.appVersion),
              style: const TextStyle(color: Colors.black45),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetuTopBar extends StatelessWidget {
  const _SetuTopBar({required this.onMenu});

  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        _RoundIconButton(
          icon: Icons.menu_rounded,
          label: l10n.menu,
          onPressed: onMenu,
        ),
        Expanded(
          child: Center(
            child: Text(
              l10n.appTitle,
              style: TextStyle(
                color: AppTheme.navy,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ),
        _RoundIconButton(
          icon: Icons.notifications_none_rounded,
          label: l10n.notifications,
          onPressed: () => _showNotifications(context),
        ),
        const SizedBox(width: 4),
        const LanguageSwitcher(compact: true),
        const SizedBox(width: 4),
        _ConnectivityButton(onPressed: () => _showOfflineInfo(context)),
      ],
    );
  }

  void _showNotifications(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).noNotifications)),
    );
  }

  void _showOfflineInfo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(22, 4, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context).offlineMode,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.navy,
              ),
            ),
            SizedBox(height: 10),
            Text(
              AppLocalizations.of(context).offlineModeDescription,
              style: TextStyle(fontSize: 17, height: 1.35),
            ),
            SizedBox(height: 12),
            Text(
              AppLocalizations.of(context).futureSync,
              style: TextStyle(color: Colors.black54, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: AppTheme.navy, size: 27),
          ),
        ),
      ),
    );
  }
}

class _ConnectivityButton extends StatelessWidget {
  const _ConnectivityButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: AppLocalizations.of(context).offlineReady,
      child: Material(
        color: const Color(0xFFE5F4EF),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(
                  3,
                  (index) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: Container(
                      width: 4,
                      height: 8 + (index * 5),
                      decoration: BoxDecoration(
                        color: AppTheme.green,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeBlock extends StatelessWidget {
  const _WelcomeBlock();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.greeting,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              SizedBox(height: 4),
              Text(
                l10n.appTagline,
                style: TextStyle(fontSize: 16, color: Colors.black54),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 17, color: AppTheme.green),
              SizedBox(width: 6),
              Text(
                l10n.offline,
                style: TextStyle(
                  color: AppTheme.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OfflineCarousel extends StatefulWidget {
  const _OfflineCarousel();

  @override
  State<_OfflineCarousel> createState() => _OfflineCarouselState();
}

class _OfflineCarouselState extends State<_OfflineCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  List<_HeroSlide> _slides(AppLocalizations l10n) => [
    _HeroSlide(
      eyebrow: l10n.careWithConfidence,
      title: l10n.checkChildStepByStep,
      subtitle: l10n.guidedDangerSignsSubtitle,
      icon: Icons.health_and_safety_rounded,
      colors: const [Color(0xFF123047), Color(0xFF1C7180)],
      accent: const Color(0xFF9FE0D2),
    ),
    _HeroSlide(
      eyebrow: l10n.voiceInYourLanguage,
      title: '${l10n.hindi}\nor ${l10n.marathi}',
      subtitle: l10n.speakSymptomsSubtitle,
      icon: Icons.mic_rounded,
      colors: const [Color(0xFF6B3A66), Color(0xFFB85D57)],
      accent: const Color(0xFFFFD29B),
    ),
    _HeroSlide(
      eyebrow: l10n.readyWithoutInternet,
      title: l10n.saveCaseLocally,
      subtitle: l10n.savedWorkDescription,
      icon: Icons.folder_special_rounded,
      colors: const [Color(0xFF14534B), Color(0xFF208A6B)],
      accent: const Color(0xFFB4E6A9),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      final nextPage = (_page + 1) % 3;
      _controller.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides(AppLocalizations.of(context));
    return Column(
      children: [
        SizedBox(
          height: 196,
          child: PageView.builder(
            controller: _controller,
            itemCount: slides.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => _HeroCard(slide: slides[index]),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            slides.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: index == _page ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: index == _page ? AppTheme.teal : Colors.black26,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroSlide {
  const _HeroSlide({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.accent,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final Color accent;
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.slide});

  final _HeroSlide slide;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      padding: const EdgeInsets.fromLTRB(20, 18, 14, 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: slide.colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  slide.eyebrow,
                  style: TextStyle(
                    color: slide.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  slide.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  slide.subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: _SlideIllustration(icon: slide.icon, accent: slide.accent),
          ),
        ],
      ),
    );
  }
}

class _SlideIllustration extends StatelessWidget {
  const _SlideIllustration({required this.icon, required this.accent});

  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 124,
          height: 124,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .12),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 82,
          height: 82,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Icon(icon, color: AppTheme.navy, size: 46),
        ),
        Positioned(
          right: 4,
          bottom: 16,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppTheme.green,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid({required this.onOpenHistory});

  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shortcuts = [
      _Shortcut(
        icon: Icons.add_circle_outline_rounded,
        title: l10n.newCheckup,
        subtitle: l10n.newPatient,
        color: AppTheme.teal,
        onTap: () => _push(context, const PatientScreen()),
      ),
      _Shortcut(
        icon: Icons.mic_rounded,
        title: l10n.voiceNote,
        subtitle: l10n.voiceLanguage,
        color: const Color(0xFF8A4C77),
        onTap: () => _push(context, const VoiceRecordingScreen()),
      ),
      _Shortcut(
        icon: Icons.folder_copy_outlined,
        title: l10n.savedCases,
        subtitle: l10n.history,
        color: AppTheme.orange,
        onTap: onOpenHistory,
      ),
      _Shortcut(
        icon: Icons.grid_view_rounded,
        title: l10n.allPages,
        subtitle: l10n.allScreens,
        color: AppTheme.navy,
        onTap: () => _push(context, const ScreenDirectoryScreen()),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: shortcuts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.32,
      ),
      itemBuilder: (context, index) =>
          _ShortcutTile(shortcut: shortcuts[index]),
    );
  }

  static void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}

class _Shortcut {
  const _Shortcut({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({required this.shortcut});

  final _Shortcut shortcut;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: shortcut.onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: shortcut.color.withValues(alpha: .12),
                foregroundColor: shortcut.color,
                child: Icon(shortcut.icon, size: 25),
              ),
              const Spacer(),
              Text(
                shortcut.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                shortcut.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FunctionTile extends StatelessWidget {
  const _FunctionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.screen,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget screen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          minVerticalPadding: 10,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 3,
          ),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE5F4EF),
            foregroundColor: AppTheme.teal,
            child: Icon(icon),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppTheme.navy,
            ),
          ),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => screen)),
        ),
      ),
    );
  }
}

class _RecentCasesSection extends StatelessWidget {
  const _RecentCasesSection({
    required this.visits,
    required this.onOpenHistory,
  });

  final AsyncValue<List<CaseSummary>> visits;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return visits.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) {
        if (items.isEmpty) return const _HomeEmptyState();
        final recent = items.take(2).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: SectionTitle(
                    l10n.recentCases,
                    subtitle: l10n.recentCasesSubtitle,
                  ),
                ),
                TextButton(onPressed: onOpenHistory, child: Text(l10n.viewAll)),
              ],
            ),
            const SizedBox(height: 12),
            ...recent.map(
              (summary) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _HomeCaseCard(
                  summary: summary,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SavedCaseScreen(
                        record: summary.record,
                        patientLabel: summary.displayLabel,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HomeEmptyState extends StatelessWidget {
  const _HomeEmptyState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 25,
              backgroundColor: Color(0xFFE5F4EF),
              foregroundColor: AppTheme.teal,
              child: Icon(Icons.folder_open_rounded),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                l10n.savedCaseEmpty,
                style: TextStyle(fontSize: 16, height: 1.3),
              ),
            ),
            Icon(Icons.arrow_downward_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

class _HomeCaseCard extends StatelessWidget {
  const _HomeCaseCard({required this.summary, required this.onTap});

  final CaseSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = summary.record.result;
    final color = _bandColor(result.band);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 66,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.displayLabel,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${l10n.ageMonthsValue(summary.ageMonths)} · ${_formatDate(summary.createdAt)}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      l10n.bandLabel(result.band),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

  static Color _bandColor(TriageBand band) => switch (band) {
    TriageBand.red => AppTheme.red,
    TriageBand.yellow || TriageBand.needsMoreInfo => AppTheme.yellow,
    TriageBand.green => AppTheme.green,
    TriageBand.outOfScope => AppTheme.navy,
  };
}

class _SetuDrawer extends StatelessWidget {
  const _SetuDrawer({required this.onHome, required this.onHistory, required this.onLiveTalk, required this.onSettings});

  final VoidCallback onHome;
  final VoidCallback onHistory;
  final VoidCallback onLiveTalk;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.navy, Color(0xFF1C7180)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.teal,
                    child: Icon(Icons.health_and_safety_rounded, size: 32),
                  ),
                  SizedBox(height: 14),
                  Text(
                    l10n.appTitle,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    l10n.appTagline,
                    style: TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: Text(l10n.home),
              onTap: onHome,
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline_rounded),
              title: Text(l10n.newCheckup),
              onTap: () => _push(context, const PatientScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: Text(l10n.savedCases),
              onTap: onHistory,
            ),
            ListTile(
              leading: const Icon(Icons.record_voice_over_rounded),
              title: const Text('Live Talk'),
              onTap: onLiveTalk,
            ),
            ListTile(
              leading: const Icon(Icons.settings_voice_rounded),
              title: const Text('Voice pack settings'),
              onTap: () => _push(context, const VoicePackSettingsScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.settings_rounded),
              title: const Text('Settings'),
              onTap: onSettings,
            ),
            ListTile(
              leading: const Icon(Icons.grid_view_rounded),
              title: Text(l10n.allPages),
              onTap: () => _push(context, const ScreenDirectoryScreen()),
            ),
            const Divider(indent: 18, endIndent: 18),
            Padding(
              padding: EdgeInsets.fromLTRB(22, 8, 22, 8),
              child: Text(
                l10n.disclaimer,
                style: TextStyle(color: Colors.black54, height: 1.3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _push(BuildContext context, Widget screen) {
    Navigator.of(context).pop();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}
