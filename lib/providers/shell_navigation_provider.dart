import 'package:flutter/foundation.dart';

/// Controls the main bottom-navigation tab from anywhere inside [AppShell].
class ShellNavigationProvider extends ChangeNotifier {
  int _index = 0;

  int get index => _index;

  void goToTab(int index) {
    if (index < 0 || index > 3) return;
    if (_index == index) return;
    _index = index;
    notifyListeners();
  }
}
