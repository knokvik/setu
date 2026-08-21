import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../triage/domain/models.dart';
import '../../triage/presentation/providers.dart';
import '../../triage/presentation/result_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved cases / जतन नोंदी'), actions: const [Padding(padding: EdgeInsets.only(right: 18), child: OfflineBadge())]),
      body: visits.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Could not open saved cases.\n$error', textAlign: TextAlign.center)),
        data: (items) => items.isEmpty ? const _EmptyHistory() : ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final visit = items[index];
            final result = visit.result!;
            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultScreen(visit: visit))),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    _FlagDot(flag: result.flag),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(visit.patient.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('${visit.patient.ageMonths} months · ${_formatDate(visit.createdAt)}'),
                      const SizedBox(height: 4),
                      Text(result.flag.label, style: TextStyle(fontWeight: FontWeight.w700, color: _flagColor(result.flag))),
                    ])),
                    const Icon(Icons.chevron_right_rounded),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  static Color _flagColor(TriageFlag flag) => switch (flag) { TriageFlag.red => AppTheme.red, TriageFlag.yellow => AppTheme.yellow, TriageFlag.green => AppTheme.green, TriageFlag.needsMoreInfo => AppTheme.yellow, TriageFlag.outOfScope => AppTheme.navy };
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Center(child: Padding(padding: const EdgeInsets.all(30), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.folder_open_rounded, size: 64, color: Colors.grey.shade400),
      const SizedBox(height: 14),
      const Text('No saved cases yet\nअजून नोंद नाही', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text('Completed check-ups stay on this device for offline access.', textAlign: TextAlign.center),
    ])));
  }
}

class _FlagDot extends StatelessWidget {
  const _FlagDot({required this.flag});
  final TriageFlag flag;

  @override
  Widget build(BuildContext context) {
    final color = switch (flag) { TriageFlag.red => AppTheme.red, TriageFlag.yellow => AppTheme.orange, TriageFlag.green => AppTheme.green, TriageFlag.needsMoreInfo => AppTheme.orange, TriageFlag.outOfScope => AppTheme.navy };
    return CircleAvatar(radius: 24, backgroundColor: color.withValues(alpha: .14), child: Icon(Icons.flag_rounded, color: color, size: 28));
  }
}
