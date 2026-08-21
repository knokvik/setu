import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/presentation/home_screen.dart';
import '../application/auth_controller.dart';
import '../application/auth_providers.dart';
import '../data/auth_session.dart';

/// Email/password and Google entry point for the shared SetuDash account.
/// Authentication is only for identity and sync; local triage stays usable.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _serverController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _facilityController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _registerMode = false;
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
    _nameController.dispose();
    _emailController.dispose();
    _facilityController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() { _busy = true; _failure = null; });
    await ref.read(serverConfigProvider.notifier).setBaseUri(_serverController.text);
    final controller = ref.read(authControllerProvider);
    final state = _registerMode
        ? await controller.register(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
            facilityCode: _facilityController.text,
          )
        : await controller.signIn(email: _emailController.text, password: _passwordController.text);
    await _finish(state);
  }

  Future<void> _google() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() { _busy = true; _failure = null; });
    await ref.read(serverConfigProvider.notifier).setBaseUri(_serverController.text);
    try {
      final token = await ref.read(googleSignInGatewayProvider).authenticate();
      final state = await ref.read(authControllerProvider).signInWithGoogle(idToken: token);
      await _finish(state);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() { _busy = false; _failure = error.failure; });
    }
  }

  Future<void> _finish(AuthState state) async {
    if (!mounted) return;
    setState(() { _busy = false; _failure = state is AuthSignedOut ? state.lastFailure : null; });
    if (state is AuthSignedIn) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    }
  }

  String _failureMessage(AuthFailure failure, AppLocalizations l10n) => switch (failure) {
    AuthFailure.invalidCredentials => l10n.signInInvalid,
    AuthFailure.rateLimited => l10n.signInRateLimited,
    AuthFailure.deviceRevoked => l10n.signInRevoked,
    AuthFailure.notProvisioned => 'This Google account is not provisioned for SETU.',
    AuthFailure.invalidInput => 'Enter your email and password.',
    AuthFailure.googleUnavailable => 'Google sign-in is unavailable. Try email/password.',
    AuthFailure.unreachable => l10n.signInUnreachable,
    AuthFailure.serverError => l10n.signInServerError,
  };

  String? _emailValidator(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Enter your email.';
    if (_registerMode && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Enter a valid email.';
    return null;
  }

  String? _passwordValidator(String? value) {
    if ((value ?? '').isEmpty) return AppLocalizations.of(context).enterPassword;
    if (_registerMode && (value ?? '').length < 8) return 'Use at least 8 characters.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_registerMode ? 'Create ASHA account' : l10n.signInTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              SectionTitle(
                _registerMode ? 'Join SETU' : l10n.signInTitle,
                subtitle: _registerMode ? 'Use the same account as the SETU PHC dashboard.' : l10n.signInSubtitle,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _serverController,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(labelText: l10n.serverUrl, hintText: 'https://phc.example.org'),
                validator: (value) {
                  final uri = Uri.tryParse((value ?? '').trim());
                  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return l10n.enterServerUrl;
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (_registerMode) ...[
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (value) => (value ?? '').trim().isEmpty ? 'Enter your name.' : null,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(labelText: _registerMode ? 'Email' : 'Email or worker code'),
                validator: _emailValidator,
              ),
              const SizedBox(height: 16),
              if (_registerMode) ...[
                TextFormField(
                  controller: _facilityController,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'PHC / facility code (optional)',
                    helperText: 'Your administrator may require this for registration.',
                  ),
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(labelText: l10n.password),
                validator: _passwordValidator,
              ),
              if (_failure != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppTheme.yellow.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: AppTheme.yellow),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_failureMessage(_failure!, l10n), style: const TextStyle(fontSize: 16, height: 1.35))),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              PrimaryAction(
                label: _registerMode ? 'Create account' : l10n.signInAction,
                icon: _registerMode ? Icons.person_add_alt_1_rounded : Icons.login_rounded,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : _google,
                icon: const Icon(Icons.account_circle_outlined),
                label: const Text('Continue with Google'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy ? null : () => setState(() { _registerMode = !_registerMode; _failure = null; }),
                child: Text(_registerMode ? 'Already have an account? Sign in' : 'New ASHA worker? Create account'),
              ),
              const SizedBox(height: 12),
              const DisclaimerBanner(),
            ],
          ),
        ),
      ),
    );
  }
}
