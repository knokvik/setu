import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/presentation/dashboard_providers.dart';
import 'src/presentation/queue_page.dart';
import 'src/presentation/sign_in_page.dart';
import 'src/presentation/theme.dart';

void main() => runApp(const ProviderScope(child: SetuDashboard()));

class SetuDashboard extends ConsumerWidget {
  const SetuDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // §13.2 — the role guard is enforced server-side on every route. This only
    // decides which screen to draw.
    final session = ref.watch(sessionProvider);

    return MaterialApp(
      title: 'Setu — PHC review',
      debugShowCheckedModeBanner: false,
      theme: BandTheme.light(),
      home: session == null ? const SignInPage() : const QueuePage(),
    );
  }
}
