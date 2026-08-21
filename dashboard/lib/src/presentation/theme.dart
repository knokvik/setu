import 'package:flutter/material.dart';

/// Band colours match the device app, but every use is paired with an icon and
/// a word — never colour alone (§6.4).
abstract final class BandTheme {
  static const red = Color(0xFFB3261E);
  static const yellow = Color(0xFFB26B00);
  static const green = Color(0xFF1B7F5A);
  static const navy = Color(0xFF12324F);

  static Color colour(String band) => switch (band) {
    'RED' => red,
    'YELLOW' => yellow,
    'GREEN' => green,
    _ => navy,
  };

  static IconData icon(String band) => switch (band) {
    'RED' => Icons.emergency_rounded,
    'YELLOW' => Icons.warning_amber_rounded,
    'GREEN' => Icons.check_circle_outline_rounded,
    _ => Icons.help_outline_rounded,
  };

  static String label(String band) => switch (band) {
    'RED' => 'RED — SEE NOW',
    'YELLOW' => 'YELLOW — SEE TODAY',
    'GREEN' => 'GREEN — ROUTINE',
    'NEEDS_MORE_INFO' => 'INCOMPLETE',
    _ => band,
  };

  static ThemeData light() => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: navy),
    scaffoldBackgroundColor: const Color(0xFFF7F8FA),
    cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero),
  );
}

String formatWaiting(Duration duration) {
  if (duration.inMinutes < 1) return 'just now';
  if (duration.inMinutes < 60) return '${duration.inMinutes} min';
  if (duration.inHours < 24) return '${duration.inHours} h';
  return '${duration.inDays} d';
}
