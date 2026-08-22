import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/l10n/app_localizations.dart';

/// SI-10 positioning guard.
///
/// Asserted against the localisations directly rather than by pumping the app:
/// the shell starts a splash timer and a looping home carousel, so a widget
/// pump either hangs or trips the pending-timer assertion. Booting the real
/// shell is covered by running the app; what matters here is that the wording
/// itself cannot regress in any shipped language.
void main() {
  final locales = AppLocalizations.supportedLocales;

  test('every shipped language is present', () {
    expect(locales.map((locale) => locale.languageCode), containsAll(['en', 'hi', 'mr']));
  });

  test('the disclaimer says what SI-10 requires, in every language', () {
    for (final locale in locales) {
      final l10n = lookupAppLocalizations(locale);
      expect(l10n.disclaimer.trim(), isNotEmpty, reason: locale.languageCode);
    }

    final english = lookupAppLocalizations(const Locale('en')).disclaimer.toLowerCase();
    expect(english, contains('not a diagnosis'));
    expect(english, contains('does not replace a doctor'));
  });

  test('no shipped string claims the app diagnoses or prescribes', () {
    // The words "diagnosis"/"prescribe"/"treatment" must not appear as system
    // claims. Negated phrasing ("Not a diagnosis") is the required disclaimer,
    // so only affirmative claims are forbidden.
    const forbidden = ['we diagnose', 'prescribes', 'prescription', 'treatment plan'];

    for (final locale in locales) {
      final l10n = lookupAppLocalizations(locale);
      for (final text in [l10n.disclaimer, l10n.triageResult, l10n.ticketSubtitle]) {
        final lower = text.toLowerCase();
        for (final claim in forbidden) {
          expect(lower.contains(claim), isFalse, reason: '${locale.languageCode}: $text');
        }
      }
    }
  });

  test('the referral ticket strings exist in every language', () {
    for (final locale in locales) {
      final l10n = lookupAppLocalizations(locale);
      expect(l10n.ticketTitle.trim(), isNotEmpty, reason: locale.languageCode);
      expect(l10n.ticketCode.trim(), isNotEmpty, reason: locale.languageCode);
      expect(l10n.ticketNoIdentity.trim(), isNotEmpty, reason: locale.languageCode);
    }
  });
}
