import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../models/timetable_item.dart';
import '../../../providers/faculty_prefs_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/user_provider.dart';
import '../../notification_screen.dart';
import '../../pyqs_screen.dart';
import '../../syllabus_screen.dart';
import '../faculty_elearning_screen.dart';
import '../faculty_notice_compose_screen.dart';
import 'faculty_assignments_tab.dart';
import 'faculty_notes_tab.dart';
import 'faculty_timetable_tab.dart';

/// Premium Faculty Dashboard UI matching the modern executive design.
/// Features verified top profile, dynamic Next-Up lecture hero, live 3-stat cards,
/// quick action command center, featured Notes & Curated Feed banner, 2x2 grid,
/// E-Learning & Virtual Labs card, and recent uploads.
class FacultyHomeTab extends StatelessWidget {
  const FacultyHomeTab({
    super.key,
    required this.onUploadTap,
    this.onTabSelected,
  });

  final VoidCallback onUploadTap;
  final ValueChanged<int>? onTabSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final authUser = FirebaseAuth.instance.currentUser;
    final photoUrl = authUser?.photoURL;
    final user = context.watch<UserProvider>().user;
    final facultyPrefs = context.watch<FacultyPrefsProvider>();
    final course = facultyPrefs.selectedCourse;
    final semester = facultyPrefs.selectedSemester;

    // Faculty Name & Initials
    final fullName = (user?.name ?? authUser?.displayName ?? 'Faculty Member').trim();
    final nameParts = fullName.split(' ').where((s) => s.isNotEmpty).toList();
    final initials = nameParts.length >= 2
        ? '${nameParts[0][0]}${nameParts[1][0]}'.toUpperCase()
        : (nameParts.isNotEmpty ? nameParts[0][0].toUpperCase() : 'FC');

    // Faculty Academic Details (No Course/Semester badge as requested)
    final designation = (user?.designation ?? '').trim();
    final department = (user?.department ?? '').trim();
    final college = (user?.college ?? '').trim();

    String academicSubtitle;
    if (designation.isNotEmpty && department.isNotEmpty) {
      academicSubtitle = '$designation • $department';
    } else if (designation.isNotEmpty) {
      academicSubtitle = designation;
    } else if (department.isNotEmpty) {
      academicSubtitle = 'Dept. of $department';
    } else if (college.isNotEmpty) {
      academicSubtitle = college;
    } else {
      academicSubtitle = AppConstants.collegeName;
    }

    // Dynamic greeting based on time of day
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'GOOD MORNING'
        : hour < 17
            ? 'GOOD AFTERNOON'
            : 'GOOD EVENING';

    // Day of the week for timetable
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final todayDay = days[DateTime.now().weekday <= 7 ? DateTime.now().weekday - 1 : 0];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF8FAFD),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Top Profile Header ──────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Avatar with Green Online Dot
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEEF2FF),
                          border: Border.all(
                            color: isDark ? Colors.white24 : const Color(0xFFE2E8F0),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: photoUrl != null && photoUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: photoUrl,
                                  fit: BoxFit.cover,
                                  errorWidget: (context, url, error) =>
                                      _buildInitialsAvatar(initials, isDark),
                                )
                              : _buildInitialsAvatar(initials, isDark),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF10B981),
                            border: Border.all(
                              color: isDark ? const Color(0xFF0B0F19) : Colors.white,
                              width: 2.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),

                  // Greeting, Name with Verified Badge & Academic Subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greeting,
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 1),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                fullName,
                                style: GoogleFonts.outfit(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.4,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified_rounded,
                              color: Color(0xFF0284C7),
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.account_balance_outlined,
                              size: 13,
                              color: Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                academicSubtitle,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Top Action Icons: Sun / Mode and Notification Bell
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Sun / Light Mode Toggle Button
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            context.read<ThemeProvider>().toggleDarkMode();
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark ? const Color(0xFF1E293B) : Colors.white,
                              border: Border.all(
                                color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              isDark ? Icons.nightlight_round : Icons.wb_sunny_outlined,
                              size: 18,
                              color: isDark ? const Color(0xFFFACC15) : const Color(0xFFF59E0B),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Notification Bell with Red Badge Dot
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const NotificationScreen(),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark ? const Color(0xFF1E293B) : Colors.white,
                              border: Border.all(
                                color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  Icons.notifications_outlined,
                                  size: 20,
                                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 9,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFFEF4444),
                                      border: Border.all(
                                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // ── 2. Real-time Lecture Schedule Hero Card ────────────────────
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('time_table')
                    .where('day', isEqualTo: todayDay)
                    .snapshots(),
                builder: (context, timeSnap) {
                  final timeDocs = timeSnap.data?.docs ?? [];
                  final isWeekend = DateTime.now().weekday == DateTime.saturday ||
                      DateTime.now().weekday == DateTime.sunday;

                  final allItems = timeDocs
                      .map((d) => TimeTableItem.fromFirestore(d))
                      .toList();
                  final batchMatches = allItems.where((i) {
                    final matchBatch = (i.course.toLowerCase() == course.toLowerCase()) &&
                        (i.semester == semester);
                    final matchTeacher = fullName.isNotEmpty &&
                        i.facultyName.isNotEmpty &&
                        (i.facultyName.toLowerCase().contains(fullName.toLowerCase()) ||
                         fullName.toLowerCase().contains(i.facultyName.toLowerCase()));
                    return matchBatch || matchTeacher;
                  }).toList();
                  final activeItems = batchMatches.isNotEmpty ? batchMatches : allItems;

                  return Column(
                    children: [
                      _RealtimeLectureScheduleHero(
                        timeDocs: timeDocs,
                        course: course,
                        semester: semester,
                        teacherName: fullName,
                        todayDay: todayDay,
                        isWeekend: isWeekend,
                        isDark: isDark,
                        onTap: () {
                          if (onTabSelected != null) {
                            onTabSelected!(2);
                          } else {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const FacultyTimetableTab(),
                              ),
                            );
                          }
                        },
                      ),

                      const SizedBox(height: 18),

                      // ── 3. Quick Stat Cards Row (3 side-by-side with progress bars) ──
                      Row(
                        children: [
                          // Card 1: CLASSES / LECTURES (Dynamic based on real timetable)
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final count = activeItems.length;
                                final countStr = count < 10 ? '0$count' : '$count';
                                final subStr = isWeekend && count == 0
                                    ? 'Weekend off'
                                    : (count > 0
                                        ? '$count scheduled'
                                        : 'No lectures');

                                return _buildMetricCard(
                                  context: context,
                                  isDark: isDark,
                                  label: 'CLASSES',
                                  labelIcon: Icons.north_east_rounded,
                                  labelIconColor: const Color(0xFF10B981),
                                  mainValue: countStr,
                                  mainSuffix: ' Today',
                                  subtitle: subStr,
                                  subtitleColor: const Color(0xFF10B981),
                                  progressFactor: count > 0 ? (count / 6).clamp(0.2, 1.0) : 0.1,
                                  progressColor: const Color(0xFF10B981),
                                  onTap: () {
                                    if (onTabSelected != null) {
                                      onTabSelected!(2);
                                    } else {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => const FacultyTimetableTab(),
                                        ),
                                      );
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Card 2: TASKS (Pending assignments / evaluations)
                          Expanded(
                            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              stream: FirebaseFirestore.instance
                                  .collection('assignments')
                                  .where('semester', isEqualTo: semester)
                                  .snapshots(),
                              builder: (context, snap) {
                                final count = snap.data?.docs.length ?? 3;
                                final countStr = count < 10 ? '0$count' : '$count';
                                return _buildMetricCard(
                                  context: context,
                                  isDark: isDark,
                                  label: 'TASKS',
                                  isDotIndicator: true,
                                  dotColor: const Color(0xFFF59E0B),
                                  mainValue: countStr,
                                  mainSuffix: ' Due',
                                  subtitle: '$count active today',
                                  subtitleColor: const Color(0xFFF59E0B),
                                  progressFactor: (count / 6).clamp(0.2, 1.0),
                                  progressColor: const Color(0xFFF59E0B),
                                  onTap: () {
                                    if (onTabSelected != null) {
                                      onTabSelected!(1);
                                    } else {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => const FacultyAssignmentsTab(),
                                        ),
                                      );
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Card 3: LIBRARY (Faculty Uploads / Verified Notes)
                          Expanded(
                            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              stream: FirebaseFirestore.instance
                                  .collection('notes')
                                  .where('uploaderUid',
                                      isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '')
                                  .snapshots(),
                              builder: (context, snap) {
                                final count = snap.data?.docs.length ?? 24;
                                return _buildMetricCard(
                                  context: context,
                                  isDark: isDark,
                                  label: 'LIBRARY',
                                  labelIcon: Icons.folder_rounded,
                                  labelIconColor: const Color(0xFF6366F1),
                                  mainValue: '$count',
                                  mainSuffix: ' Files',
                                  subtitle: '+4 added today',
                                  subtitleColor: const Color(0xFF6366F1),
                                  progressFactor: (count / 30).clamp(0.2, 1.0),
                                  progressColor: const Color(0xFF6366F1),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => FacultyNotesTab(onUploadTap: onUploadTap),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 16),

              // ── Faculty Quick Action Bar (Upload Note & Announce Notice) ──
              Row(
                children: [
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onUploadTap,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF06B6D4).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.cloud_upload_rounded,
                                  color: Color(0xFF0891B2),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Upload Note',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const FacultyNoticeComposeScreen(),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF97316).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.campaign_rounded,
                                  color: Color(0xFFEA580C),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Post Notice',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // ── 4. Section Header: Command Center ──────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 18,
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B48F6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Command Center',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        _showQuickPrefsSheet(context, facultyPrefs);
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Customize',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF3B48F6),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.tune_rounded,
                              size: 15,
                              color: Color(0xFF3B48F6),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // ── 5. Featured Card: "Notes & Curated Feed" (CORE ENGINE) ────
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FacultyNotesTab(onUploadTap: onUploadTap),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF3B48F6),
                          Color(0xFF2835DC),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF3B48F6).withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Icon, Core Engine Badge & Arrow
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.20),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.description_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'CORE ENGINE',
                                style: GoogleFonts.outfit(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.20),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        Text(
                          'Notes & Curated Feed',
                          style: GoogleFonts.outfit(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Access, download and share verified semester materials with one tap.',
                          style: GoogleFonts.outfit(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.88),
                            height: 1.35,
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Search Bar inside card with "Browse" button
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: Colors.white70,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Advanced Excel, C++, Math-I...',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: Colors.white70,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  'Browse',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF2835DC),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // ── 6. 2x2 Feature Cards Grid ──────────────────────────────────
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.94,
                children: [
                  // Card 1: Assignments
                  _buildFeatureGridCard(
                    context: context,
                    isDark: isDark,
                    icon: Icons.assignment_turned_in_rounded,
                    iconColor: const Color(0xFF0284C7),
                    iconBgColor: const Color(0xFFE0F2FE),
                    badgeText: 'ACTIVE',
                    badgeColor: const Color(0xFFE0F2FE),
                    badgeTextColor: const Color(0xFF0284C7),
                    title: 'Assignments',
                    description: 'C++ Pointer Lab due by 11:59 PM tonight',
                    linkText: 'Submit Work',
                    linkColor: const Color(0xFF0284C7),
                    onTap: () {
                      if (onTabSelected != null) {
                        onTabSelected!(1);
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FacultyAssignmentsTab(),
                          ),
                        );
                      }
                    },
                  ),

                  // Card 2: Timetable
                  _buildFeatureGridCard(
                    context: context,
                    isDark: isDark,
                    icon: Icons.calendar_month_rounded,
                    iconColor: const Color(0xFF7C3AED),
                    iconBgColor: const Color(0xFFF3E8FF),
                    badgeText: 'SCHEDULE',
                    badgeColor: const Color(0xFFF3E8FF),
                    badgeTextColor: const Color(0xFF7C3AED),
                    title: 'Timetable',
                    description: '4 lectures scheduled today across Block B',
                    linkText: 'Full Routine',
                    linkColor: const Color(0xFF7C3AED),
                    onTap: () {
                      if (onTabSelected != null) {
                        onTabSelected!(2);
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FacultyTimetableTab(),
                          ),
                        );
                      }
                    },
                  ),

                  // Card 3: Syllabus
                  _buildFeatureGridCard(
                    context: context,
                    isDark: isDark,
                    icon: Icons.menu_book_rounded,
                    iconColor: const Color(0xFF059669),
                    iconBgColor: const Color(0xFFDCFCE7),
                    badgeText: 'ACADEMIC',
                    badgeColor: const Color(0xFFDCFCE7),
                    badgeTextColor: const Color(0xFF059669),
                    title: 'Syllabus',
                    description: 'Module weights, credit systems & learning outcomes',
                    linkText: 'Curriculum',
                    linkColor: const Color(0xFF059669),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SyllabusScreen(course: course, semester: semester),
                        ),
                      );
                    },
                  ),

                  // Card 4: PYQs Hub
                  _buildFeatureGridCard(
                    context: context,
                    isDark: isDark,
                    icon: Icons.quiz_rounded,
                    iconColor: const Color(0xFFD97706),
                    iconBgColor: const Color(0xFFFEF3C7),
                    badgeText: 'EXAMS',
                    badgeColor: const Color(0xFFFEF3C7),
                    badgeTextColor: const Color(0xFFD97706),
                    title: 'PYQs Hub',
                    description: 'Last 5 years solved question papers',
                    linkText: 'Practice',
                    linkColor: const Color(0xFFD97706),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PyqsScreen(course: course, semester: semester),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── 7. Full-width Card: "E-Learning & Virtual Labs" ────────────
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const FacultyELearningScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Red Play Icon Box
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFE4E6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.smart_display_rounded,
                            color: Color(0xFFE11D48),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Title, MEDIA pill & description
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'E-Learning & Virtual Labs',
                                      style: GoogleFonts.outfit(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFE4E6),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'MEDIA',
                                      style: GoogleFonts.outfit(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFFE11D48),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Stream recorded lectures, simulations & quizzes',
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5,
                                  color: const Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 8),

                        // Play circle arrow icon
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Color(0xFF64748B),
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── 8. Recent Activity (Faculty uploaded notes) ─────────────────
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B48F6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Recent Activity',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('notes')
                    .where('uploaderUid',
                        isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '')
                    .limit(5)
                    .snapshots(),
                builder: (context, snap) {
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'No recent uploads yet. Tap "Upload Note" above to share materials with your students.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 12.5,
                            color: cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: docs.map((d) {
                      final data = d.data();
                      final title = (data['title'] ?? 'Note').toString();
                      final subject = (data['subjectName'] ?? data['subject'] ?? '').toString();
                      final courseDoc = (data['course'] ?? '').toString();
                      final semDoc = data['semester']?.toString() ?? '1';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFF3B48F6).withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.description_rounded,
                                color: Color(0xFF3B48F6),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: GoogleFonts.outfit(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '$subject • $courseDoc Sem $semDoc',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11.5,
                                      color: const Color(0xFF64748B),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF10B981),
                              size: 18,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helper: Initials Avatar ───────────────────────────────────────────────
  static Widget _buildInitialsAvatar(String initials, bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF1E1B4B) : const Color(0xFFEEF2FF),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF4F46E5),
        ),
      ),
    );
  }

  // ── Helper: 3 Quick Metric Cards ──────────────────────────────────────────
  static Widget _buildMetricCard({
    required BuildContext context,
    required bool isDark,
    required String label,
    IconData? labelIcon,
    Color? labelIconColor,
    bool isDotIndicator = false,
    Color? dotColor,
    required String mainValue,
    required String mainSuffix,
    required String subtitle,
    required Color subtitleColor,
    required double progressFactor,
    required Color progressColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Label + Icon or Dot
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF94A3B8),
                      letterSpacing: 0.6,
                    ),
                  ),
                  if (isDotIndicator && dotColor != null)
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotColor,
                      ),
                    )
                  else if (labelIcon != null)
                    Icon(
                      labelIcon,
                      size: 13,
                      color: labelIconColor ?? const Color(0xFF94A3B8),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Main Value & Suffix
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    mainValue,
                    style: GoogleFonts.outfit(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      mainSuffix,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),

              // Subtitle
              Text(
                subtitle,
                style: GoogleFonts.outfit(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: subtitleColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 10),

              // Mini progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Container(
                  height: 4,
                  width: double.infinity,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : const Color(0xFFF1F5F9),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progressFactor.clamp(0.05, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: progressColor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helper: 2x2 Feature Grid Card ─────────────────────────────────────────
  static Widget _buildFeatureGridCard({
    required BuildContext context,
    required bool isDark,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String badgeText,
    required Color badgeColor,
    required Color badgeTextColor,
    required String title,
    required String description,
    required String linkText,
    required Color linkColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top Row: Soft square icon box & badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.outfit(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: badgeTextColor,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),

              // Title & Description
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF64748B),
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),

              // Bottom Link
              Row(
                children: [
                  Text(
                    linkText,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: linkColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.north_east_rounded,
                    size: 13,
                    color: linkColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Quick Preferences Sheet (Interactive Course & Semester Customization) ──
  void _showQuickPrefsSheet(BuildContext context, FacultyPrefsProvider prefs) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setModalState) {
            final activeCourse = prefs.selectedCourse;
            final activeSem = prefs.selectedSemester;

            return Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Customize Faculty Scope',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select teaching course & semester to filter your materials',
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Select Course Chips
                  Text(
                    'Course',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppConstants.courses.map((c) {
                      final isSelected = c == activeCourse;
                      return ChoiceChip(
                        label: Text(c, style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
                        selected: isSelected,
                        selectedColor: const Color(0xFF3B48F6),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF334155)),
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            prefs.setCourse(c);
                            setModalState(() {});
                          }
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // Select Semester Chips
                  Text(
                    'Semester',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(8, (i) => i + 1).map((s) {
                      final isSelected = s == activeSem;
                      return ChoiceChip(
                        label: Text('Sem $s', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                        selected: isSelected,
                        selectedColor: const Color(0xFF3B48F6),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF334155)),
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            prefs.setSemester(s);
                            setModalState(() {});
                          }
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF3B48F6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        'Apply & Save',
                        style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _RealtimeLectureScheduleHero extends StatefulWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> timeDocs;
  final String course;
  final int semester;
  final String teacherName;
  final String todayDay;
  final bool isWeekend;
  final bool isDark;
  final VoidCallback onTap;

  const _RealtimeLectureScheduleHero({
    required this.timeDocs,
    required this.course,
    required this.semester,
    required this.teacherName,
    required this.todayDay,
    required this.isWeekend,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_RealtimeLectureScheduleHero> createState() =>
      _RealtimeLectureScheduleHeroState();
}

class _RealtimeLectureScheduleHeroState
    extends State<_RealtimeLectureScheduleHero> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Live ticker every 15s so real-time countdown updates automatically on screen
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final nowMins = now.hour * 60 + now.minute;

    final allItems = widget.timeDocs
        .map((d) => TimeTableItem.fromFirestore(d))
        .toList();

    final batchMatches = allItems.where((i) {
      final matchBatch = (i.course.toLowerCase() == widget.course.toLowerCase()) &&
          (i.semester == widget.semester);
      final matchTeacher = widget.teacherName.isNotEmpty &&
          i.facultyName.isNotEmpty &&
          (i.facultyName.toLowerCase().contains(widget.teacherName.toLowerCase()) ||
           widget.teacherName.toLowerCase().contains(i.facultyName.toLowerCase()));
      return matchBatch || matchTeacher;
    }).toList();

    final activeItems = batchMatches.isNotEmpty ? batchMatches : allItems;

    activeItems.sort((a, b) {
      final aM = TimeTableItem.parseTimeToMinutes(a.startTime) ?? 9999;
      final bM = TimeTableItem.parseTimeToMinutes(b.startTime) ?? 9999;
      return aM.compareTo(bM);
    });

    // 1. Ongoing class check
    TimeTableItem? ongoing;
    int ongoingRemaining = 0;
    for (final item in activeItems) {
      final s = TimeTableItem.parseTimeToMinutes(item.startTime);
      final e = TimeTableItem.parseTimeToMinutes(item.endTime);
      if (s != null && e != null && nowMins >= s && nowMins < e) {
        ongoing = item;
        ongoingRemaining = e - nowMins;
        break;
      }
    }

    // 2. Next class check
    TimeTableItem? nextItem;
    int minsUntilNext = 0;
    if (ongoing == null) {
      for (final item in activeItems) {
        final s = TimeTableItem.parseTimeToMinutes(item.startTime);
        if (s != null && s > nowMins) {
          nextItem = item;
          minsUntilNext = s - nowMins;
          break;
        }
      }
    }

    // 3. All classes completed check
    final bool allDone = activeItems.isNotEmpty && ongoing == null && nextItem == null;

    final String badgeText;
    final Color badgeBg;
    final Color badgeBorder;
    final Color badgeTextColor;
    final IconData? badgeIcon;
    final String timeMeta;
    final String lectureTitle;
    final String subtitle;
    final IconData leadingIcon;
    final Color leadingIconColor;
    final List<Color> gradientColors;

    if (ongoing != null) {
      badgeText = 'HAPPENING NOW';
      badgeBg = const Color(0xFF7F1D1D).withValues(alpha: 0.85);
      badgeBorder = const Color(0xFFEF4444).withValues(alpha: 0.5);
      badgeTextColor = const Color(0xFFFCA5A5);
      badgeIcon = Icons.circle;
      timeMeta = ongoingRemaining > 0
          ? 'Left ${ongoingRemaining}m • Room ${ongoing.room.isNotEmpty ? ongoing.room : "TBD"}'
          : 'Ending soon • Room ${ongoing.room}';
      lectureTitle = ongoing.subjectName;
      subtitle = '${ongoing.course} Sem ${ongoing.semester} • Until ${ongoing.endTime}';
      leadingIcon = Icons.sensors_rounded;
      leadingIconColor = const Color(0xFFF87171);
      gradientColors = const [
        Color(0xFF1E1B4B),
        Color(0xFF18182E),
        Color(0xFF0F172A),
      ];
    } else if (nextItem != null) {
      badgeText = minsUntilNext <= 15 ? 'STARTING SOON' : 'NEXT UP';
      badgeBg = const Color(0xFF065F46).withValues(alpha: 0.85);
      badgeBorder = const Color(0xFF10B981).withValues(alpha: 0.4);
      badgeTextColor = const Color(0xFF34D399);
      badgeIcon = null;

      if (minsUntilNext <= 60) {
        timeMeta = 'Left ${minsUntilNext}m • Room ${nextItem.room.isNotEmpty ? nextItem.room : "TBD"}';
      } else {
        final hours = minsUntilNext ~/ 60;
        final mins = minsUntilNext % 60;
        timeMeta = 'In ${hours}h ${mins}m (${nextItem.startTime}) • Room ${nextItem.room.isNotEmpty ? nextItem.room : "TBD"}';
      }

      lectureTitle = nextItem.subjectName;
      subtitle = '${nextItem.course} Sem ${nextItem.semester} • ${nextItem.startTime} - ${nextItem.endTime}';
      leadingIcon = Icons.access_time_rounded;
      leadingIconColor = const Color(0xFF818CF8);
      gradientColors = const [
        Color(0xFF0F172A),
        Color(0xFF1E1B4B),
        Color(0xFF15193B),
      ];
    } else if (allDone) {
      badgeText = 'ALL DONE TODAY 🎓';
      badgeBg = const Color(0xFF451A03).withValues(alpha: 0.9);
      badgeBorder = const Color(0xFFF59E0B).withValues(alpha: 0.4);
      badgeTextColor = const Color(0xFFFCD34D);
      badgeIcon = Icons.check_circle_outline_rounded;
      timeMeta = '${activeItems.length} lectures completed today';
      lectureTitle = 'All Done for Today! Great Job! 👏';
      subtitle = 'You are all caught up • Have a restful evening ✨';
      leadingIcon = Icons.task_alt_rounded;
      leadingIconColor = const Color(0xFFF59E0B);
      gradientColors = const [
        Color(0xFF1E1B4B),
        Color(0xFF2E1065),
        Color(0xFF1A1A3A),
      ];
    } else {
      badgeText = widget.isWeekend ? 'WEEKEND OFF 🌟' : 'NO CLASSES TODAY ✨';
      badgeBg = const Color(0xFF064E3B).withValues(alpha: 0.85);
      badgeBorder = const Color(0xFF10B981).withValues(alpha: 0.4);
      badgeTextColor = const Color(0xFF34D399);
      badgeIcon = Icons.wb_sunny_rounded;
      timeMeta = widget.isWeekend ? 'Relax & Recharge' : 'All Clear Today';
      lectureTitle = widget.isWeekend
          ? 'Happy Weekend! Time to Recharge ☕'
          : 'No Lectures Today! Prep or Relax 📚';
      subtitle = 'No classes scheduled • Enjoy your well-deserved break!';
      leadingIcon = widget.isWeekend ? Icons.beach_access_rounded : Icons.wb_sunny_rounded;
      leadingIconColor = const Color(0xFF38BDF8);
      gradientColors = const [
        Color(0xFF0F172A),
        Color(0xFF132A3B),
        Color(0xFF1E1B4B),
      ];
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: gradientColors.first.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Left Circular Icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  leadingIcon,
                  color: leadingIconColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),

              // Title & Meta Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Dynamic Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: badgeBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (badgeIcon != null) ...[
                                Icon(badgeIcon, size: 8, color: badgeTextColor),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                badgeText,
                                style: GoogleFonts.outfit(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: badgeTextColor,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            timeMeta,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      lectureTitle,
                      style: GoogleFonts.outfit(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.68),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Right Arrow Button
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
