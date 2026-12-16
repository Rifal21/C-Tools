import 'dart:convert';

import 'package:flutter/services.dart';

/// CORE-10. Read from a bundled file for now; a remote source can return the same JSON later.
class Flags {
  const Flags({this.freeLimits = false, this.hiddenTools = const {}, this.homeOrder = const [], this.updateCheck = true});

  factory Flags.parse(String source) {
    final m = jsonDecode(source) as Map<String, Object?>;
    return Flags(
      freeLimits: m['free_limits'] == true,
      hiddenTools: {...(m['hidden_tools'] as List? ?? const []).cast<String>()},
      updateCheck: m['update_check'] != false,
      homeOrder: (m['home_order'] as List? ?? const []).cast<String>(),
    );
  }

  static Future<Flags> load() async {
    try {
      return Flags.parse(await rootBundle.loadString('assets/config/flags.json'));
    } catch (_) {
      return const Flags();
    }
  }

  /// Enforces the free-tier limits. Stays off until a Pro plan exists to lift them.
  final bool freeLimits;
  final Set<String> hiddenTools;
  final List<String> homeOrder;

  /// Switch off in builds for Google Play, which handles updates itself.
  final bool updateCheck;
}
