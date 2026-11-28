import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';

class FacultyPrefsProvider extends ChangeNotifier {
  String _selectedCourse = AppConstants.courses.first;
  int _selectedSemester = 1;

  String get selectedCourse => _selectedCourse;
  int get selectedSemester => _selectedSemester;

  void setCourse(String course) {
    if (_selectedCourse != course) {
      _selectedCourse = course;
      notifyListeners();
    }
  }

  void setSemester(int sem) {
    final clamped = sem.clamp(1, 8);
    if (_selectedSemester != clamped) {
      _selectedSemester = clamped;
      notifyListeners();
    }
  }
}
