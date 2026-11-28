import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/noteverse_theme.dart';
import '../../providers/user_provider.dart';

class _NoticeTarget {
  final String course;
  final int? semester; // null => all semesters in course

  const _NoticeTarget({required this.course, required this.semester});

  String get label =>
      semester == null ? '$course • All semesters' : '$course • Sem $semester';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _NoticeTarget &&
          runtimeType == other.runtimeType &&
          course == other.course &&
          semester == other.semester;

  @override
  int get hashCode => Object.hash(course, semester);
}

class FacultyNoticeComposeScreen extends StatefulWidget {
  const FacultyNoticeComposeScreen({super.key});

  @override
  State<FacultyNoticeComposeScreen> createState() =>
      _FacultyNoticeComposeScreenState();
}

class _FacultyNoticeComposeScreenState
    extends State<FacultyNoticeComposeScreen> {
  _NoticeTarget? _target;
  final _title = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _sendNotice() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final teacherName =
        FirebaseAuth.instance.currentUser?.displayName?.trim().isNotEmpty ==
                true
            ? FirebaseAuth.instance.currentUser!.displayName!.trim()
            : 'Faculty';
    final target = _target;
    final title = _title.text.trim();
    final message = _message.text.trim();
    final user = Provider.of<UserProvider>(context, listen: false).user;
    final college = (user?.college ?? '').trim().isNotEmpty
        ? user!.college.trim()
        : AppConstants.collegeName;

    if (uid == null ||
        target == null ||
        title.isEmpty ||
        message.isEmpty ||
        college.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Missing college/course or notice details')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      final usersSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('course', isEqualTo: target.course)
          .where('college', isEqualTo: college)
          .get();

      final studentUids = usersSnap.docs
          .where((doc) {
            final data = doc.data();
            final role = (data['role'] ?? '').toString().toLowerCase();
            final semRaw = data['semester'];
            final sem = semRaw is int
                ? semRaw
                : (semRaw is num ? semRaw.toInt() : -1);
            if (role != 'student') return false;
            final requiredSem = target.semester;
            return requiredSem == null ? true : sem == requiredSem;
          })
          .map((doc) => doc.id)
          .toSet()
          .toList();

      if (studentUids.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No students found in selected scope')),
        );
        return;
      }

      final db = FirebaseFirestore.instance;
      var batch = db.batch();
      var opCount = 0;

      for (final studentUid in studentUids) {
        final ref = db.collection('notifications').doc();
        batch.set(ref, {
          'uid': studentUid,
          'title': title,
          'body': message,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
          'category': 'notice',
          'senderRole': 'faculty',
          'senderUid': uid,
          'senderName': teacherName,
          'college': college,
          'course': target.course,
          'semester': target.semester ?? 0,
          'scopeType': target.semester == null ? 'course' : 'semester',
        });
        opCount++;

        if (opCount == 400) {
          await batch.commit();
          batch = db.batch();
          opCount = 0;
        }
      }

      if (opCount > 0) {
        await batch.commit();
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Notice sent to ${studentUids.length} students')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send notice: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final course = (user?.course ?? '').trim().isNotEmpty
        ? user!.course.trim()
        : AppConstants.courses.first;
    final college = (user?.college ?? '').trim().isNotEmpty
        ? user!.college.trim()
        : AppConstants.collegeName;

    final targets = <_NoticeTarget>[
      _NoticeTarget(course: course, semester: null),
      ...List.generate(
        8,
        (i) => _NoticeTarget(course: course, semester: i + 1),
      ),
    ];

    _target = targets.firstWhere(
      (t) => t == _target,
      orElse: () => targets.first,
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Broadcast Notice',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131D31) : cs.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isDark ? const Color(0x2EFFFFFF) : const Color(0x180F172A),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.campaign_rounded,
                        color: Color(0xFFF59E0B),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Target Audience',
                            style: GoogleFonts.outfit(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '$course • $college',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<_NoticeTarget>(
                  isExpanded: true,
                  value: _target,
                  decoration: InputDecoration(
                    labelText: 'Select Target Class',
                    prefixIcon: const Icon(Icons.school_rounded, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor: isDark ? const Color(0x0FFFFFFF) : cs.surfaceContainerLowest,
                  ),
                  items: targets
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(
                            t.label,
                            style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _target = v),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _title,
                  style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    labelText: 'Notice Headline',
                    prefixIcon: const Icon(Icons.title_rounded, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor: isDark ? const Color(0x0FFFFFFF) : cs.surfaceContainerLowest,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _message,
                  minLines: 4,
                  maxLines: 7,
                  style: GoogleFonts.outfit(fontSize: 14, height: 1.4),
                  decoration: InputDecoration(
                    labelText: 'Announcement Details',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor: isDark ? const Color(0x0FFFFFFF) : cs.surfaceContainerLowest,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: NoteverseTheme.brandPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _sending ? null : _sendNotice,
                    icon: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      _sending ? 'Broadcasting Notice...' : 'Send Broadcast to Students',
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
