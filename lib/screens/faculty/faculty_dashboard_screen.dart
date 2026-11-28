import 'package:flutter/material.dart';

import 'faculty_app_shell.dart';

/// Legacy alias forwarding to the executive [FacultyAppShell].
class FacultyDashboardScreen extends StatelessWidget {
  final VoidCallback? onNavigateToSubjects;
  final VoidCallback? onNavigateToUpload;
  final VoidCallback? onNavigateToTimetable;

  const FacultyDashboardScreen({
    super.key,
    this.onNavigateToSubjects,
    this.onNavigateToUpload,
    this.onNavigateToTimetable,
  });

  @override
  Widget build(BuildContext context) {
    return const FacultyAppShell();
  }
}
