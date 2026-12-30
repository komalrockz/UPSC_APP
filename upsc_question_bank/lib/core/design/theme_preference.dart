import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One observable theme preference for the entire router, including drawers,
/// pushed profile pages and the authentication screen.
class ThemePreference extends ValueNotifier<bool> {
  final SharedPreferences preferences;
  Future<void> _writes = Future.value();

  ThemePreference(this.preferences)
    : super(preferences.getBool('dark_theme') ?? true);

  void select(bool dark) {
    if (value == dark) return;
    value = dark;
    // Serialize writes so rapid toggles save the last selection.
    _writes = _writes.then((_) async {
      try {
        final saved = await preferences.setBool('dark_theme', dark);
        if (!saved) debugPrint('Theme preference could not be saved.');
      } catch (_) {
        debugPrint('Theme preference could not be saved.');
      }
    });
    unawaited(_writes);
  }

  Future<void> get saved => _writes;
}
