import 'dart:convert';
import 'dart:io';

import 'package:core_triage/core_triage.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:setu/features/triage/application/assessment_controller.dart';
import 'package:setu/features/triage/data/local/drift_clinical_store.dart';
import 'package:setu/features/triage/data/local/setu_database.dart';
import 'package:setu/features/triage/domain/repositories.dart';
import 'package:setu/features/triage/presentation/providers.dart';
import 'package:setu/localization/locale_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sqlite_test_setup.dart';

/// Boots the real app graph against an in-memory database, so widget tests
/// exercise the wired application rather than provider error states.
class AppHarness {
  AppHarness._({required this.database, required this.store, required this.ruleset, required this.preferences});

  final SetuDatabase database;
  final DriftClinicalStore store;
  final RuleSet ruleset;
  final SharedPreferences preferences;

  static const identity = WorkerIdentity(
    workerId: 'w-test',
    workerName: 'Test ASHA',
    workerCode: 'W-000',
    deviceId: 'device-test',
  );

  static Future<AppHarness> create() async {
    useSystemSqliteForTests();
    SharedPreferences.setMockInitialValues({});

    final database = SetuDatabase(NativeDatabase.memory());
    final file = File('${Directory.current.path}/rules/imci-mvp-1.0.0.json');
    final ruleset = RuleSet.fromJson((jsonDecode(await file.readAsString()) as Map).cast<String, dynamic>());

    return AppHarness._(
      database: database,
      store: DriftClinicalStore(database),
      ruleset: ruleset,
      preferences: await SharedPreferences.getInstance(),
    );
  }

  List<Override> get overrides => [
    sharedPreferencesProvider.overrideWithValue(preferences),
    clinicalStoreProvider.overrideWithValue(store as ClinicalStore),
    rulesetProvider.overrideWithValue(ruleset),
    workerIdentityProvider.overrideWithValue(identity),
  ];

  Widget wrap(Widget child) => ProviderScope(overrides: overrides, child: child);

  Future<void> dispose() => database.close();
}
