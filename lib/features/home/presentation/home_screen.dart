import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../history/presentation/history_screen.dart';
import '../../triage/presentation/patient_screen.dart';
import 'screen_directory_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _tab == 0 ? const _HomeBody() : const HistoryScreen(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home / मुख्य',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History / नोंदी',
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'नमस्कार, ASHA साथी',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your offline care companion',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const OfflineBadge(),
            ],
          ),
          const SizedBox(height: 30),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.navy, Color(0xFF1C6274)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.health_and_safety_rounded,
                  color: Colors.white,
                  size: 38,
                ),
                SizedBox(height: 18),
                Text(
                  'Child check-up\nमुलाची तपासणी',
                  style: TextStyle(
                    fontSize: 26,
                    height: 1.12,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Record symptoms, ask danger-sign questions, and save a local triage note.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PrimaryAction(
            label: 'Start new check-up / नवीन तपासणी',
            icon: Icons.add_circle_outline_rounded,
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const PatientScreen())),
          ),
          const SizedBox(height: 18),
          const DisclaimerBanner(),
          const SizedBox(height: 22),
          const ScreenDirectoryContent(),
          const SizedBox(height: 22),
          Text(
            'Quick guide / सोपे टप्पे',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          const _GuideTile(
            icon: Icons.person_add_alt_1_rounded,
            title: '1. Select patient',
            subtitle: 'नाव आणि वय निवडा',
          ),
          const _GuideTile(
            icon: Icons.checklist_rounded,
            title: '2. Ask guided questions',
            subtitle: 'एकावेळी एक प्रश्न',
          ),
          const _GuideTile(
            icon: Icons.mic_rounded,
            title: '3. Speak or type symptoms',
            subtitle: 'हिंदी / मराठी आवाज',
          ),
          const _GuideTile(
            icon: Icons.flag_rounded,
            title: '4. Confirm and save',
            subtitle: 'मानवी तपासणी नंतर निकाल',
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              'Setu ${AppConstants.appVersion}',
              style: const TextStyle(color: Colors.black45),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideTile extends StatelessWidget {
  const _GuideTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 5,
          ),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE7F4EF),
            foregroundColor: AppTheme.teal,
            child: Icon(icon),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(subtitle),
        ),
      ),
    );
  }
}
