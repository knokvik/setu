import 'asr_result.dart';

/// What the UI does with a transcript (§8.3).
enum AsrRoute {
  /// confidence >= high: show the extracted draft normally.
  showDraft,

  /// mid band: show the draft, pre-expanded, with a "check carefully" banner.
  showDraftWithCaution,

  /// Below the floor, empty, or errored: never show a draft at all.
  manualFallback,
}

/// §8.3 thresholds.
///
/// These are configuration, not logic: the spec requires them to live outside
/// the decision code so a deployment can tighten them without a code change.
class AsrConfidenceThresholds {
  const AsrConfidenceThresholds({this.high = 0.75, this.floor = 0.50})
    : assert(floor <= high, 'floor must not exceed high');

  static const defaults = AsrConfidenceThresholds();

  final double high;
  final double floor;

  Map<String, double> toJson() => {'high': high, 'floor': floor};

  factory AsrConfidenceThresholds.fromJson(Map<String, dynamic>? json) {
    if (json == null) return defaults;
    return AsrConfidenceThresholds(
      high: (json['high'] as num?)?.toDouble() ?? defaults.high,
      floor: (json['floor'] as num?)?.toDouble() ?? defaults.floor,
    );
  }
}

abstract final class AsrConfidencePolicy {
  /// Maps a result onto a route. Errors and empty text always fall back to
  /// manual entry — a blank draft is worse than no draft, because it invites
  /// the worker to accept nothing as something.
  static AsrRoute route(
    AsrResult result, {
    AsrConfidenceThresholds thresholds = AsrConfidenceThresholds.defaults,
  }) {
    if (result.hasError || result.isEmpty) return AsrRoute.manualFallback;
    if (result.confidence < thresholds.floor) return AsrRoute.manualFallback;
    if (result.confidence < thresholds.high) return AsrRoute.showDraftWithCaution;
    return AsrRoute.showDraft;
  }

  /// Whether the confirmation screen should open every row expanded.
  static bool shouldPreExpandFields(AsrRoute route) => route == AsrRoute.showDraftWithCaution;
}
