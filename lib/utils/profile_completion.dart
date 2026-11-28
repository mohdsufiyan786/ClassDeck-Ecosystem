import '../models/app_user.dart';

/// Firestore `users/{uid}` is considered complete when college, course + semester are set.
bool isUserProfileComplete(AppUser? user) {
  if (user == null) return false;
  final college = user.college.trim();
  final c = user.course.trim();
  final s = user.semester;
  return college.isNotEmpty && c.isNotEmpty && s >= 1 && s <= 8;
}

bool isUserDocProfileComplete(Map<String, dynamic>? data) {
  if (data == null) return false;
  final college = ((data['college'] ?? '') as String).trim();
  final c = ((data['course'] ?? '') as String).trim();
  final raw = data['semester'];
  final s = raw is int ? raw : (raw is num ? raw.toInt() : 0);
  return college.isNotEmpty && c.isNotEmpty && s >= 1 && s <= 8;
}
