import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/firestore_seed_service.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../utils/app_haptics.dart';
import 'admin_feedbacks_screen.dart';
import 'faculty/admin_faculty_requests_screen.dart';
import 'faculty/faculty_app_shell.dart';
import 'faculty/faculty_verification_screen.dart';
import 'role_selection_screen.dart';
import 'workspace_setup_screen.dart';

/// Hidden entry: long-press the Library header name 2s or 7 quick taps on header.
class DeveloperMenuScreen extends StatefulWidget {
  const DeveloperMenuScreen({super.key});

  @override
  State<DeveloperMenuScreen> createState() => _DeveloperMenuScreenState();
}

class _DeveloperMenuScreenState extends State<DeveloperMenuScreen> {
  final _seed = FirestoreSeedService();
  bool _busy = false;
  String? _message;

  Future<void> _runSeed() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _message = 'Sign in first.');
      return;
    }
    await AppHaptics.medium(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final r = await _seed.seedBcaMcaDemo(uploaderUid: uid);
      setState(() {
        _message =
            'Seeded ${r.subjectsWritten} subjects, ${r.notesWritten} notes.';
      });
      if (mounted) await AppHaptics.heavy(context);
    } catch (e) {
      setState(() => _message = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _seedNotifications() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await _seed.seedNotificationsForUser(uid);
      setState(() => _message = 'Sample notifications added.');
    } catch (e) {
      setState(() => _message = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addSampleELearningVideo() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await FirebaseFirestore.instance.collection('elearning_videos').add({
        'title': 'Operating Systems — Process Scheduling (Faculty Lecture)',
        'videoId': '2h3eWaPx8SA',
        'creator': 'Dr. R. K. Sharma (SDGI Faculty)',
        'track': 'cpp',
        'course': 'BCA',
        'semester': 2,
        'duration': '35m',
        'level': 'Beginner',
        'description': 'Exclusive university lecture on CPU Process Scheduling and algorithms.',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) await AppHaptics.heavy(context);
      setState(() {
        _message = 'Faculty video added to Firestore `elearning_videos`! Open E-Learning Lab to view it live.';
      });
    } catch (e) {
      setState(() => _message = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _seedSampleTimetable() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _message = 'Sign in first.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final samples = [
        {
          'course': 'BCA',
          'semester': 2,
          'subjectId': 'os_201',
          'subjectName': 'Operating Systems',
          'day': 'Monday',
          'startTime': '09:30 AM',
          'endTime': '10:30 AM',
          'room': 'Room 302',
          'authorType': 'admin',
          'facultyName': 'Dr. Sharma',
        },
        {
          'course': 'BCA',
          'semester': 2,
          'subjectId': 'dsa_202',
          'subjectName': 'Data Structures & Algorithms',
          'day': 'Monday',
          'startTime': '10:45 AM',
          'endTime': '11:45 AM',
          'room': 'Lab 2',
          'authorType': 'admin',
          'facultyName': 'Prof. Verma',
        },
        {
          'course': 'BCA',
          'semester': 2,
          'subjectId': 'web_203',
          'subjectName': 'Web Technologies',
          'day': 'Tuesday',
          'startTime': '09:30 AM',
          'endTime': '10:30 AM',
          'room': 'Lab 1',
          'authorType': 'admin',
          'facultyName': 'Dr. Khan',
        },
        {
          'course': 'BCA',
          'semester': 2,
          'subjectId': 'dbms_204',
          'subjectName': 'Database Management Systems',
          'day': 'Tuesday',
          'startTime': '11:00 AM',
          'endTime': '12:00 PM',
          'room': 'Room 205',
          'authorType': 'admin',
          'facultyName': 'Prof. Gupta',
        },
        {
          'course': 'BCA',
          'semester': 2,
          'subjectId': 'cn_205',
          'subjectName': 'Computer Networks',
          'day': 'Wednesday',
          'startTime': '10:00 AM',
          'endTime': '11:00 AM',
          'room': 'Room 301',
          'authorType': 'admin',
          'facultyName': 'Dr. Sharma',
        },
        {
          'course': 'BCA',
          'semester': 2,
          'subjectId': 'math_206',
          'subjectName': 'Discrete Mathematics',
          'day': 'Thursday',
          'startTime': '09:30 AM',
          'endTime': '10:30 AM',
          'room': 'Room 102',
          'authorType': 'admin',
          'facultyName': 'Prof. Anita',
        },
        {
          'course': 'BCA',
          'semester': 2,
          'subjectId': 'se_207',
          'subjectName': 'Software Engineering',
          'day': 'Friday',
          'startTime': '11:30 AM',
          'endTime': '12:30 PM',
          'room': 'Room 302',
          'authorType': 'admin',
          'facultyName': 'Prof. Verma',
        },
        {
          'course': 'BCA',
          'semester': 2,
          'subjectId': 'lab_208',
          'subjectName': 'Programming Project Lab',
          'day': 'Saturday',
          'startTime': '10:00 AM',
          'endTime': '01:00 PM',
          'room': 'Computer Lab 3',
          'authorType': 'admin',
          'facultyName': 'Faculty Team',
        },
      ];

      final batch = FirebaseFirestore.instance.batch();
      for (final s in samples) {
        final docRef = FirebaseFirestore.instance.collection('time_table').doc();
        batch.set(docRef, {
          ...s,
          'createdBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      if (mounted) await AppHaptics.heavy(context);
      setState(() {
        _message = 'Added ${samples.length} sample timetable lectures to Firestore `time_table`!';
      });
    } catch (e) {
      setState(() => _message = 'Seed notice: $e\n(Note: Firestore rules may require admin role to write to `time_table`. If so, use ClassDeck Admin app to add timetable).');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Developer'),
        backgroundColor: Colors.white,
        foregroundColor: cs.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'ClassDeck Staff & Faculty UI',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Test the clean & modern Faculty App screens from the design mockup.',
            style: TextStyle(
              fontSize: 13,
              color: cs.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              AppHaptics.medium(context);
              context.read<UserProvider>().setRole(AppRole.faculty);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FacultyAppShell()),
              );
            },
            icon: const Icon(Icons.school_rounded),
            label: const Text('Open Faculty App Shell'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              AppHaptics.light(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FacultyVerificationScreen()),
              );
            },
            icon: const Icon(Icons.verified_user_outlined, color: Color(0xFF2563EB)),
            label: const Text('Faculty Verification (Onboarding Form)'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              AppHaptics.light(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminFacultyRequestsScreen()),
              );
            },
            icon: const Icon(Icons.admin_panel_settings_outlined, color: Color(0xFF10B981)),
            label: const Text('Admin: Verify Faculty Requests'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              AppHaptics.light(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminFeedbacksScreen()),
              );
            },
            icon: const Icon(Icons.rate_review_outlined, color: Color(0xFFF59E0B)),
            label: const Text('Admin: View User Feedbacks'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              AppHaptics.light(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RoleSelectionScreen(isSwitching: true)),
              );
            },
            icon: const Icon(Icons.switch_account_rounded),
            label: const Text('Open Role Selection Screen'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              AppHaptics.light(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WorkspaceSetupScreen(targetRole: AppRole.faculty)),
              );
            },
            icon: const Icon(Icons.hourglass_top_rounded),
            label: const Text('Open Workspace Setup Flow'),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 14),
          Text(
            'Firestore demo data',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Creates subjects + notes for BCA & MCA (semesters 1–6). '
            'Requires rules that allow authenticated writes to `subjects` and your own `notes`.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: cs.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy ? null : _runSeed,
            icon: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload_rounded),
            label: const Text('Seed BCA & MCA data'),
            style: FilledButton.styleFrom(
              backgroundColor: ThemeProvider.brandPrimary,
              foregroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _seedNotifications,
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Add sample notifications'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _addSampleELearningVideo,
            icon: const Icon(Icons.video_library_rounded, color: Color(0xFF2563EB)),
            label: const Text('Add Faculty Video (Firestore Test)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _seedSampleTimetable,
            icon: const Icon(Icons.schedule_rounded, color: Color(0xFF8E24AA)),
            label: const Text('Seed Sample Timetable (BCA Sem 2)'),
          ),
          if (_message != null) ...[
            const SizedBox(height: 20),
            Text(
              _message!,
              style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}
