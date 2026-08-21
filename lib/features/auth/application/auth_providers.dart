import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../localization/locale_provider.dart';
import '../../triage/presentation/providers.dart';
import '../data/auth_api_client.dart';
import '../data/auth_session.dart';
import '../data/google_sign_in_gateway.dart';
import '../data/token_store.dart';
import 'auth_controller.dart';

/// Where the PHC server lives. Absent by default — the app is fully usable
/// with no backend at all, which is the point of SI-8.
class ServerConfig {
  const ServerConfig(this.baseUri);

  static const preferenceKey = 'setu_server_url';

  final Uri? baseUri;

  bool get isConfigured => baseUri != null;

  static ServerConfig fromPreferences(SharedPreferences preferences) {
    final raw = preferences.getString(preferenceKey);
    final configured = raw == null || raw.trim().isEmpty
        ? const String.fromEnvironment('SETU_API_BASE_URL')
        : raw.trim();
    if (configured.trim().isEmpty) return const ServerConfig(null);
    return ServerConfig(Uri.tryParse(configured.trim()));
  }
}

final serverConfigProvider = NotifierProvider<ServerConfigController, ServerConfig>(
  ServerConfigController.new,
);

class ServerConfigController extends Notifier<ServerConfig> {
  @override
  ServerConfig build() => ServerConfig.fromPreferences(ref.watch(sharedPreferencesProvider));

  Future<void> setBaseUri(String? url) async {
    final preferences = ref.read(sharedPreferencesProvider);
    if (url == null || url.trim().isEmpty) {
      await preferences.remove(ServerConfig.preferenceKey);
      state = const ServerConfig(null);
      return;
    }
    await preferences.setString(ServerConfig.preferenceKey, url.trim());
    state = ServerConfig(Uri.tryParse(url.trim()));
  }
}

final tokenStoreProvider = Provider<TokenStore>((ref) => const SecureTokenStore());

final googleSignInGatewayProvider = Provider<GoogleSignInGateway>((ref) => GoogleSignInGateway());

final authApiProvider = Provider<AuthApi?>((ref) {
  final config = ref.watch(serverConfigProvider);
  if (!config.isConfigured) return null;
  return HttpAuthApi(baseUri: config.baseUri!);
});

final authControllerProvider = Provider<AuthController>((ref) {
  final api = ref.watch(authApiProvider);
  final controller = AuthController(
    tokenStore: ref.watch(tokenStoreProvider),
    deviceId: ref.watch(workerIdentityProvider).deviceId,
    apiFactory: api == null ? null : () => api,
  );
  ref.onDispose(controller.dispose);
  return controller;
});

/// Emits the current session, seeded from secure storage on first listen.
final authStateProvider = StreamProvider<AuthState>((ref) {
  final controller = ref.watch(authControllerProvider);
  final stream = controller.stateStream;
  // Restore is fire-and-forget: the clinical path must not wait on it.
  Future<void>.microtask(controller.restore);
  return stream;
});

/// The signed-in session, or null. Used to label the sync surfaces.
final currentSessionProvider = Provider<AuthSession?>((ref) {
  final state = ref.watch(authStateProvider).valueOrNull;
  return state is AuthSignedIn ? state.session : null;
});
