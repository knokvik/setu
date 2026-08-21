import 'dart:convert';

import 'package:core_triage/core_triage.dart';
import 'package:flutter/services.dart';

class BundledRuleSetService {
  const BundledRuleSetService();

  static const assetPath = 'rules/imci-mvp-1.0.0.json';

  Future<RuleSet> load() async {
    final raw = await rootBundle.loadString(assetPath);
    return RuleSet.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
  }
}
