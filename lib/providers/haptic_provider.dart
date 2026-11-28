import 'package:flutter/material.dart';

class HapticProvider extends ChangeNotifier {
  bool _enabled = true;

  bool get enabled => _enabled;

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    notifyListeners();
  }

  void toggle() {
    setEnabled(!_enabled);
  }
}
