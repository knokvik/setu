import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/constants/app_constants.dart';
import 'features/triage/data/local/drift_clinical_store.dart';
import 'features/triage/data/local/encrypted_database.dart';
import 'features/triage/data/services/ruleset_service.dart';
import 'features/triage/domain/repositories.dart';
import 'features/triage/presentation/providers.dart';
import 'localization/locale_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();

  try {
    // §14.1 — this throws rather than opening a plaintext clinical database.
    final database = await const EncryptedDatabaseFactory().openDatabase();
    final store = DriftClinicalStore(database);
    final ruleset = await const BundledRuleSetService().load();
    final identity = await loadOrCreateIdentity(store);

    runApp(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          clinicalStoreProvider.overrideWithValue(store),
          rulesetProvider.overrideWithValue(ruleset),
          workerIdentityProvider.overrideWithValue(identity),
        ],
        child: const SetuApp(),
      ),
    );
  } on DatabaseNotEncrypted catch (error) {
    // Refusing to start is the correct behaviour: running unencrypted would
    // write children's health records to an unprotected file.
    runApp(_StartupFailure(message: error.message));
  } on RuleSetParseException catch (error) {
    // §10.8 — a corrupt ruleset must not fall through to an ad-hoc decision.
    runApp(_StartupFailure(message: 'The clinical ruleset could not be loaded: ${error.message}'));
  }
}

/// Shown instead of the app when a safety precondition is not met.
class _StartupFailure extends StatelessWidget {
  const _StartupFailure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 56, color: Color(0xFFB3261E)),
              const SizedBox(height: 16),
              Text(
                '${AppConstants.appName} cannot start safely',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(message, style: const TextStyle(fontSize: 16, height: 1.4)),
              const SizedBox(height: 24),
              const Text(
                'Contact your supervisor. Do not record assessments on this device until it is fixed.',
                style: TextStyle(fontSize: 16, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
