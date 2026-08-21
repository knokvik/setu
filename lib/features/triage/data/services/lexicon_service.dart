import 'dart:convert';

import 'package:core_extraction/core_extraction.dart';
import 'package:flutter/services.dart';

/// Loads the bundled lexicon (§9.3). Ships inside the APK, so extraction works
/// with the device in airplane mode.
class BundledLexiconService {
  const BundledLexiconService();

  static const assetPath = 'assets/lexicon/lexicon.mr-hi-en.json';

  Future<Lexicon> load() async {
    final raw = await rootBundle.loadString(assetPath);
    return Lexicon.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
  }
}
