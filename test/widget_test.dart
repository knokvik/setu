import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/app.dart';
import 'package:setu/l10n/app_localizations.dart';
import 'package:setu/localization/locale_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-shell smoke test.
///
/// `SetuApp` reads `sharedPreferencesProvider`, which throws unless overridden,
/// so the app must be pumped inside a ProviderScope that supplies it — exactly
/// as `main()` does.
///
/// The clinical store is deliberately not injected here: this test covers the
/// shell and SI-10 positioning only. The wired data path is covered end-to-end
/// by `phase3_end_to_end_test.dart` against a real database.
void main() {
  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: const SetuApp(),
      ),
    );
    // Splash navigates to home after 700 ms.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
  }

  testWidgets('the app boots to the home screen without throwing', (tester) async {
    await pumpApp(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('SI-10 — the disclaimer wording is intact', (tester) async {
    await pumpApp(tester);

    // MaterialApp's own element sits above the Localizations widget, so take a
    // context from inside the navigator instead.
    final context = tester.element(find.byType(Scaffold).first);
    final disclaimer = AppLocalizations.of(context).disclaimer;

    expect(disclaimer.toLowerCase(), contains('not a diagnosis'));
    expect(disclaimer.toLowerCase(), contains('does not replace a doctor'));
    expect(
      AppLocalizations.supportedLocales.map((locale) => locale.languageCode),
      containsAll(['en', 'hi', 'mr']),
    );
  });

  testWidgets('SI-10 — no user-facing string claims the app diagnoses', (tester) async {
    await pumpApp(tester);

    for (final widget in tester.widgetList<Text>(find.byType(Text))) {
      final text = (widget.data ?? '').toLowerCase();
      expect(text.contains('we diagnose'), isFalse, reason: widget.data);
      expect(text.contains('prescribe'), isFalse, reason: widget.data);
      expect(text.contains('treatment plan'), isFalse, reason: widget.data);
    }
  });
}
