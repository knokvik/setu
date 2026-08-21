import 'package:flutter/material.dart';

class SupportedLanguage {
  const SupportedLanguage({
    required this.locale,
    required this.nativeName,
    required this.englishName,
  });

  final Locale locale;
  final String nativeName;
  final String englishName;

  String get code => locale.languageCode;
}

const supportedLanguages = <SupportedLanguage>[
  SupportedLanguage(
    locale: Locale('en'),
    nativeName: 'English',
    englishName: 'English',
  ),
  SupportedLanguage(
    locale: Locale('hi'),
    nativeName: 'हिंदी',
    englishName: 'Hindi',
  ),
  SupportedLanguage(
    locale: Locale('mr'),
    nativeName: 'मराठी',
    englishName: 'Marathi',
  ),
];

SupportedLanguage languageForCode(String code) => supportedLanguages.firstWhere(
  (language) => language.code == code,
  orElse: () => supportedLanguages.first,
);
