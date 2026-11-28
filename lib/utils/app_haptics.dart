import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/haptic_provider.dart';

class AppHaptics {
  AppHaptics._();

  static bool _enabled(BuildContext context) {
    return context.read<HapticProvider>().enabled;
  }

  static Future<void> light(BuildContext context) async {
    if (!_enabled(context)) return;
    await HapticFeedback.lightImpact();
  }

  static Future<void> medium(BuildContext context) async {
    if (!_enabled(context)) return;
    await HapticFeedback.mediumImpact();
  }

  static Future<void> heavy(BuildContext context) async {
    if (!_enabled(context)) return;
    await HapticFeedback.heavyImpact();
  }

  static Future<void> selection(BuildContext context) async {
    if (!_enabled(context)) return;
    await HapticFeedback.selectionClick();
  }
}
