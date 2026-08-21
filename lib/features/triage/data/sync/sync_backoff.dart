import 'dart:math';

/// §12.4 retry schedule: 30 s → 2 m → 10 m → 1 h → 6 h → 24 h, capped.
///
/// The jitter is not cosmetic. When a village regains signal, forty devices
/// come back at the same instant; without jitter they all retry on the same
/// tick and knock the server over exactly when it is most needed.
class SyncBackoff {
  // ignore: prefer_initializing_formals
  const SyncBackoff({this.jitterFraction = 0.2, Random? random}) : _random = random;


  static const schedule = <Duration>[
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
    Duration(hours: 1),
    Duration(hours: 6),
    Duration(hours: 24),
  ];

  final double jitterFraction;

  /// Injectable so the jitter is deterministic under test.
  final Random? _random;

  /// Delay before attempt number [attemptCount] + 1.
  Duration delayFor(int attemptCount) {
    final index = attemptCount.clamp(0, schedule.length - 1);
    final base = schedule[index];
    final random = _random ?? Random();

    // Uniform in [-jitter, +jitter].
    final swing = (random.nextDouble() * 2 - 1) * jitterFraction;
    final millis = (base.inMilliseconds * (1 + swing)).round();
    return Duration(milliseconds: max(1000, millis));
  }

  DateTime nextAttemptAt(int attemptCount, DateTime now) => now.add(delayFor(attemptCount));

  /// True once the schedule is exhausted and the row should stop consuming
  /// battery — it stays visible in "Needs attention" rather than disappearing.
  bool hasExhausted(int attemptCount) => attemptCount >= schedule.length * 2;
}
