import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../auth/application/auth_providers.dart';

import '../../triage/data/sync/followup_puller.dart';
import '../../triage/data/sync/outbox_drain.dart';
import '../../triage/data/sync/sync_client.dart';
import '../../triage/presentation/providers.dart';
import '../application/sync_controller.dart';

/// True whenever the device believes it has a usable connection.
final connectivityProvider = Provider<Stream<bool>>((ref) {
  return Connectivity().onConnectivityChanged.map(
    (results) => results.any((result) => result != ConnectivityResult.none),
  );
});

final syncClientProvider = Provider<SyncClient?>((ref) {
  final server = ref.watch(serverConfigProvider);
  if (!server.isConfigured) return null;

  final auth = ref.watch(authControllerProvider);
  return HttpSyncClient(
    baseUri: server.baseUri!,
    // Resolved per request so an expired access token refreshes itself at sync
    // time rather than prompting the worker mid-assessment (§13.2).
    accessToken: auth.accessTokenForSync,
    appVersion: AppConstants.appVersion,
  );
});

final syncControllerProvider = Provider<SyncController?>((ref) {
  final client = ref.watch(syncClientProvider);
  if (client == null) return null;

  final store = ref.watch(clinicalStoreProvider);
  final controller = SyncController(
    store: store,
    connectivity: ref.watch(connectivityProvider),
    drainFactory: () => OutboxDrain(
      store: store,
      client: client,
      deviceId: ref.watch(workerIdentityProvider).deviceId,
    ),
    pullerFactory: () => FollowupPuller(store: store, client: client),
  );
  ref.onDispose(controller.dispose);
  return controller;
});

final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  final controller = ref.watch(syncControllerProvider);
  if (controller == null) {
    // No backend configured: report the local queue so the chip still tells
    // the worker how much is waiting.
    return ref.watch(pendingSyncCountProvider.stream).map((pending) => SyncIdle(pending: pending));
  }
  return controller.statusStream;
});
