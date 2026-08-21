import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/auth_controller.dart';
import '../application/auth_providers.dart';
import '../data/auth_session.dart';

/// Connects the device to a PHC server.
///
/// Deliberately reachable only from the sync surfaces, never from the
/// assessment flow: a worker who has never signed in must still be able to
/// complete and save a full assessment (SI-8).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _serverController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _busy = false;
  AuthFailure? _failure;

  @override
  void initState() {
    super.initState();
    final configured = ref.read(serverConfigProvider).baseUri;
    if (configured != null) _serverController.text = configured.toString();
  }

  @override
  void dispose() {
    _serverController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _failure = null;
    });

    await ref.read(serverConfigProvider.notifier).setBaseUri(_serverController.text);
    final state = await ref.read(authControllerProvider).signIn(
      workerCode: _codeController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() {
      _busy = false;
      _failure = state is AuthSignedOut ? state.lastFailure : null;
    });

    if (state is AuthSignedIn) Navigator.of(context).pop();
  }

  String _failureMessage(AuthFailure failure, AppLocalizations l10n) => switch (failure) {
    AuthFailure.invalidCredentials => l10n.signInInvalid,
    AuthFailure.rateLimited => l10n.signInRateLimited,
    AuthFailure.deviceRevoked => l10n.signInRevoked,
    AuthFailure.unreachable => l10n.signInUnreachable,
    AuthFailure.serverError => l10n.signInServerError,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(currentSessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              SectionTitle(l10n.signInTitle, subtitle: l10n.signInSubtitle),
              const SizedBox(height: 20),

              if (session != null) ...[
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.verified_user_rounded, color: AppTheme.green),
                    title: Text(l10n.signedInAs(session.workerCode ?? session.workerId)),
                    subtitle: Text(session.role),
                    trailing: TextButton(
                      onPressed: () async {
                        await ref.read(authControllerProvider).signOut();
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: Text(l10n.signOutAction),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              TextFormField(
                controller: _serverController,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.serverUrl,
                  hintText: 'https://phc.example.org',
                ),
                validator: (value) {
                  final uri = Uri.tryParse((value ?? '').trim());
                  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return l10n.enterServerUrl;
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _codeController,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: l10n.workerCode),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? l10n.enterWorkerCode : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(labelText: l10n.password),
                validator: (value) => (value ?? '').isEmpty ? l10n.enterPassword : null,
              ),

              if (_failure != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.yellow.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: AppTheme.yellow),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _failureMessage(_failure!, l10n),
                          style: const TextStyle(fontSize: 16, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),
              PrimaryAction(
                label: l10n.signInAction,
                icon: Icons.login_rounded,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: 16),
              const DisclaimerBanner(),
            ],
          ),
        ),
      ),
    );
  }
}
