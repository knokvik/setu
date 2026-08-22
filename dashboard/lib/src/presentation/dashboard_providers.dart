import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_api.dart';

/// Where the API lives. Overridable at build time:
///   flutter build web --dart-define=SETU_API=https://phc.example.org/
const apiBaseUrl = String.fromEnvironment('SETU_API', defaultValue: 'http://localhost:8080/');

final apiProvider = Provider<DashboardApi>(
  (ref) => DashboardApi(baseUri: Uri.parse(apiBaseUrl)),
);

final sessionProvider = NotifierProvider<SessionController, DashboardSession?>(
  SessionController.new,
);

class SessionController extends Notifier<DashboardSession?> {
  @override
  DashboardSession? build() => null;

  Future<void> signIn({required String workerCode, required String password}) async {
    state = await ref.read(apiProvider).login(workerCode: workerCode, password: password);
  }

  void signOut() {
    ref.read(apiProvider).logout();
    state = null;
  }
}

/// Queue filters. Default is unreviewed only: a doctor opening the dashboard
/// wants the work, not the archive.
class QueueFilter {
  const QueueFilter({this.band, this.status = 'NEW'});
  final String? band;
  final String? status;

  QueueFilter copyWith({String? band, String? status, bool clearBand = false}) =>
      QueueFilter(band: clearBand ? null : band ?? this.band, status: status ?? this.status);
}

final queueFilterProvider = NotifierProvider<QueueFilterController, QueueFilter>(
  QueueFilterController.new,
);

class QueueFilterController extends Notifier<QueueFilter> {
  @override
  QueueFilter build() => const QueueFilter();

  void setBand(String? band) =>
      state = band == null ? state.copyWith(clearBand: true) : state.copyWith(band: band);

  void setStatus(String? status) => state = QueueFilter(band: state.band, status: status);
}

final queueProvider = FutureProvider.autoDispose<({List<CaseSummary> items, int total})>((ref) {
  // Watching the session means signing out clears the queue rather than
  // leaving another clinician's list on screen.
  ref.watch(sessionProvider);
  final filter = ref.watch(queueFilterProvider);
  return ref.watch(apiProvider).listCases(band: filter.band, status: filter.status);
});

final statsProvider = FutureProvider.autoDispose<CaseStats>((ref) {
  ref.watch(sessionProvider);
  // Recomputed whenever the queue changes, so a review updates the strip.
  ref.watch(queueProvider);
  return ref.watch(apiProvider).stats();
});

final caseDetailProvider =
    FutureProvider.autoDispose.family<CaseDetail, String>((ref, id) {
  ref.watch(sessionProvider);
  return ref.watch(apiProvider).caseDetail(id);
});
