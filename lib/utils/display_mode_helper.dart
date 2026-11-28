import 'package:flutter/services.dart';

class DisplayModeHelper {
  static const MethodChannel _channel = MethodChannel('com.example.noteverse/display');

  static Future<void> enableHighRefreshRate() async {
    try {
      await _channel.invokeMethod('setHighRefreshRate');
    } catch (_) {
      // Ignored if not supported or on non-Android platform
    }
  }
}
