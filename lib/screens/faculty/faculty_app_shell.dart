import 'package:flutter/material.dart';

import '../../widgets/noteverse_bottom_nav.dart';
import '../../widgets/noteverse_indexed_stack.dart';
import 'faculty_upload_screen.dart';
import 'tabs/faculty_assignments_tab.dart';
import 'tabs/faculty_home_tab.dart';
import 'tabs/faculty_profile_tab.dart';
import 'tabs/faculty_timetable_tab.dart';

class FacultyAppShell extends StatefulWidget {
  final int initialIndex;

  const FacultyAppShell({super.key, this.initialIndex = 0});

  @override
  State<FacultyAppShell> createState() => _FacultyAppShellState();
}

class _FacultyAppShellState extends State<FacultyAppShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _navigateToUpload() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const FacultyUploadScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FacultyHomeTab(
        onUploadTap: _navigateToUpload,
        onTabSelected: (i) => setState(() => _currentIndex = i),
      ),
      FacultyAssignmentsTab(
        onBack: () => setState(() => _currentIndex = 0),
      ),
      FacultyTimetableTab(
        onBack: () => setState(() => _currentIndex = 0),
      ),
      const FacultyProfileTab(),
    ];

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentIndex != 0) {
          setState(() => _currentIndex = 0);
        }
      },
      child: Scaffold(
        body: NoteverseIndexedStack(
          index: _currentIndex,
          children: pages,
        ),
        bottomNavigationBar: NoteverseBottomNav(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment_turned_in),
            label: 'Assignments',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.schedule_outlined),
            activeIcon: Icon(Icons.schedule),
            label: 'Timetable',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    ),
  );
}
}
