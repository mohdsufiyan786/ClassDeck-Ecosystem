import 'package:flutter/material.dart';
import 'faculty_portal_screen.dart';

export 'faculty_portal_screen.dart';

class FacultyVerificationScreen extends StatelessWidget {
  final int initialTab;
  const FacultyVerificationScreen({super.key, this.initialTab = 1});

  @override
  Widget build(BuildContext context) {
    return FacultyPortalScreen(initialTab: initialTab);
  }
}
