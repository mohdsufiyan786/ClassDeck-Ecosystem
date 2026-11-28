import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/timetable_item.dart';

import '../providers/shell_navigation_provider.dart';
import '../providers/user_provider.dart';
import '../services/notifications_repository.dart';
import '../services/subjects_repository.dart';
import '../utils/app_haptics.dart';
import 'assignments_screen.dart';
import 'developer_menu_screen.dart';
import 'e_learning_screen.dart';
import 'notes_subject_screen.dart';
import 'notification_screen.dart';
import 'pyqs_screen.dart';
import 'syllabus_screen.dart';
import 'timetable_screen.dart';

/// NoteVerse Home Dashboard: Premium, production-ready student learning platform.
/// Features a balanced, airy UI, zero text truncation, responsive hero banner,
/// and seamless integration of all library & academic tools.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SubjectsRepository _subjectsRepo = SubjectsRepository();
  final NotificationsRepository _notifRepo = NotificationsRepository();

  int _secretTaps = 0;
  DateTime? _lastSecretTap;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onHeaderSecretTap() {
    final now = DateTime.now();
    if (_lastSecretTap != null &&
        now.difference(_lastSecretTap!) > const Duration(seconds: 2)) {
      _secretTaps = 0;
    }
    _lastSecretTap = now;
    _secretTaps++;
    if (_secretTaps >= 7) {
      _secretTaps = 0;
      AppHaptics.heavy(context);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const DeveloperMenuScreen()),
      );
    }
  }

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning ☀️';
    if (hour < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final authUser = FirebaseAuth.instance.currentUser;
    final uid = authUser?.uid ?? '';

    final name = (user?.name ?? '').trim().isNotEmpty
        ? user!.name.trim()
        : ((authUser?.displayName ?? '').trim().isNotEmpty
            ? authUser!.displayName!.trim()
            : 'Student');
    final course = (user?.course ?? '').trim().isNotEmpty
        ? user!.course.trim()
        : 'BCA';
    final semester = user?.semester != null && user!.semester > 0
        ? user.semester.clamp(1, 8)
        : 2;
    final profilePic = (user?.profilePic ?? '').trim().isNotEmpty
        ? user!.profilePic.trim()
        : (authUser?.photoURL ?? '');

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final todayDay = const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][now.weekday - 1];
    final isWeekend =
        now.weekday == DateTime.saturday || now.weekday == DateTime.sunday;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8F9FD),
      body: SafeArea(
        child: StreamBuilder<int>(
          stream: uid.isEmpty
              ? Stream.value(0)
              : _notifRepo.watchUnreadCount(uid),
          builder: (context, alertSnap) {
            final unreadAlerts = alertSnap.data ?? 0;

            return StreamBuilder<List<dynamic>>(
              stream: _subjectsRepo.watchSubjectItems(course, semester),
              builder: (context, subjectSnap) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // A. Header Section
                      _buildHeader(
                        context: context,
                        name: name,
                        course: course,
                        semester: semester,
                        profilePic: profilePic,
                        unreadAlerts: unreadAlerts,
                      ),

                      const SizedBox(height: 18),

                      // B. Search Section
                      _buildSearchBar(
                        context: context,
                        course: course,
                        semester: semester,
                      ),

                      const SizedBox(height: 18),

                      // C. Dynamic Timetable Hero & Executive 3-Stat Metric Cards
                      _buildTimetableAndMetricCards(
                        context: context,
                        course: course,
                        semester: semester,
                        todayDay: todayDay,
                        isWeekend: isWeekend,
                        isDark: isDark,
                      ),

                      const SizedBox(height: 22),

                      // D. Hero Banner (Compact, Responsive, Zero Overlap)
                      _buildStudySmarterBanner(
                        context: context,
                        course: course,
                        semester: semester,
                      ),

                      const SizedBox(height: 24),

                      // F. Resources Section (Notes & Assignments)
                      _buildResourcesSection(
                        context: context,
                        course: course,
                        semester: semester,
                      ),

                      const SizedBox(height: 24),

                      // G. Study Tools Section (Syllabus, PYQs, E-Learning, Time Table)
                      _buildStudyToolsSection(
                        context: context,
                        course: course,
                        semester: semester,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// A. Header: Avatar, Name, Course, Quote, Search/Alerts & AI Ready Badge
  Widget _buildHeader({
    required BuildContext context,
    required String name,
    required String course,
    required int semester,
    required String profilePic,
    required int unreadAlerts,
  }) {
    return Row(
      children: [
        // Profile Avatar with Green Online Dot (7 taps triggers Dev Menu)
        GestureDetector(
          onTap: _onHeaderSecretTap,
          child: Stack(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: profilePic.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: profilePic,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) =>
                              _buildAvatarFallback(name),
                        )
                      : _buildAvatarFallback(name),
                ),
              ),
              Positioned(
                bottom: 1,
                right: 1,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF10B981),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // Greeting & Name Details
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getTimeGreeting(),
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F1E4A),
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                '$course • Semester $semester',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
              Text(
                '“Keep learning, keep growing”',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ),

        // Right Action Cluster: Search & Notification Buttons + AI Ready Badge
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildCircularIconButton(
                  icon: Icons.search_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NotesSubjectScreen(
                          course: course,
                          semester: semester,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                Stack(
                  children: [
                    _buildCircularIconButton(
                      icon: Icons.notifications_none_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotificationScreen(),
                          ),
                        );
                      },
                    ),
                    if (unreadAlerts > 0)
                      Positioned(
                        top: 6,
                        right: 8,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 7),
            GestureDetector(
              onTap: () {
                context.read<ShellNavigationProvider>().goToTab(1); // AI Lab
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'AI Ready',
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAvatarFallback(String name) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'S';
    return Container(
      color: const Color(0xFF2563EB),
      child: Center(
        child: Text(
          initial,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildCircularIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Icon(icon, size: 20, color: const Color(0xFF1E293B)),
        ),
      ),
    );
  }

  /// B. Search Bar
  Widget _buildSearchBar({
    required BuildContext context,
    required String course,
    required int semester,
  }) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F1E4A).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          const Icon(
            Icons.search_rounded,
            color: Color(0xFF64748B),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onSubmitted: (query) {
                if (query.trim().isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotesSubjectScreen(
                        course: course,
                        semester: semester,
                      ),
                    ),
                  );
                }
              },
              style: GoogleFonts.outfit(
                fontSize: 14.5,
                color: const Color(0xFF0F1E4A),
              ),
              decoration: InputDecoration(
                hintText: 'Search notes, subjects, topics...',
                hintStyle: GoogleFonts.outfit(
                  fontSize: 14,
                  color: const Color(0xFF94A3B8),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(17),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.tune_rounded,
                size: 18,
                color: Color(0xFF334155),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NotesSubjectScreen(
                      course: course,
                      semester: semester,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// C. Dynamic Realtime Timetable Hero & Executive 3-Stat Metric Cards
  Widget _buildTimetableAndMetricCards({
    required BuildContext context,
    required String course,
    required int semester,
    required String todayDay,
    required bool isWeekend,
    required bool isDark,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('time_table')
          .where('course', isEqualTo: course)
          .where('day', isEqualTo: todayDay)
          .snapshots(),
      builder: (context, timetableSnap) {
        final timeDocs = timetableSnap.data?.docs ?? [];
        final allItems = timeDocs
            .map((d) => TimeTableItem.fromFirestore(d))
            .where((i) => i.semester == semester)
            .toList();

        return Column(
          children: [
            _RealtimeStudentScheduleHero(
              timeDocs: timeDocs,
              course: course,
              semester: semester,
              todayDay: todayDay,
              isWeekend: isWeekend,
              isDark: isDark,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TimeTableScreen(
                      course: course,
                      semester: semester,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 13),
            // 3 Executive Metric Stat Cards (CLASSES, TASKS, LIBRARY)
            Row(
              children: [
                // Card 1: CLASSES
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final count = allItems.length;
                      final countStr = count < 10 ? '0$count' : '$count';
                      final subStr = isWeekend && count == 0
                          ? 'Weekend off'
                          : (count > 0 ? '$count scheduled' : 'No lectures');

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
                        progressFactor:
                            count > 0 ? (count / 6).clamp(0.2, 1.0) : 0.1,
                        progressColor: const Color(0xFF10B981),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TimeTableScreen(
                                course: course,
                                semester: semester,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),

                // Card 2: TASKS
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('assignments')
                        .where('course', isEqualTo: course)
                        .where('semester', isEqualTo: semester)
                        .snapshots(),
                    builder: (context, snap) {
                      final count = snap.data?.docs.length ?? 0;
                      final countStr = count < 10 ? '0$count' : '$count';
                      return _buildMetricCard(
                        context: context,
                        isDark: isDark,
                        label: 'TASKS',
                        isDotIndicator: true,
                        dotColor: const Color(0xFFF59E0B),
                        mainValue: countStr,
                        mainSuffix: ' Due',
                        subtitle:
                            count > 0 ? '$count active today' : 'All caught up',
                        subtitleColor: const Color(0xFFF59E0B),
                        progressFactor:
                            count > 0 ? (count / 6).clamp(0.2, 1.0) : 0.1,
                        progressColor: const Color(0xFFF59E0B),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AssignmentsScreen(
                                course: course,
                                semester: semester,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),

                // Card 3: LIBRARY
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('notes')
                        .where('course', isEqualTo: course)
                        .where('semester', isEqualTo: semester)
                        .snapshots(),
                    builder: (context, snap) {
                      final count = snap.data?.docs.length ?? 0;
                      return _buildMetricCard(
                        context: context,
                        isDark: isDark,
                        label: 'LIBRARY',
                        labelIcon: Icons.folder_rounded,
                        labelIconColor: const Color(0xFF6366F1),
                        mainValue: '$count',
                        mainSuffix: ' Files',
                        subtitle: count > 0
                            ? '+${count.clamp(1, 4)} added today'
                            : 'Available',
                        subtitleColor: const Color(0xFF6366F1),
                        progressFactor:
                            count > 0 ? (count / 20).clamp(0.2, 1.0) : 0.1,
                        progressColor: const Color(0xFF6366F1),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => NotesSubjectScreen(
                                course: course,
                                semester: semester,
                              ),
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
    );
  }

  Widget _buildMetricCard({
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

  /// E. Hero Banner: Professional Dribbble/Figma modern education styling
  /// Uses a pure transparent 3D graduation cap on stacked books with soft glow
  Widget _buildStudySmarterBanner({
    required BuildContext context,
    required String course,
    required int semester,
  }) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 164),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1B368A), // Deep Navy Indigo
            Color(0xFF2563EB), // Rich Cobalt Blue
            Color(0xFF3B82F6), // Vibrant Sky Accent
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E40AF).withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Background ambient light orbs
            Positioned(
              left: -30,
              top: -30,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),

            // Two-column layout guarantees text and image NEVER overlap
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left Column: Crisp Vector Typography & Pill Button
                  Expanded(
                    flex: 13,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            'STUDY SMARTER',
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your Learning Journey\nStarts Here',
                          style: GoogleFonts.outfit(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.2,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Access notes, assignments, AI tools & more — in one place.',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.90),
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 13),
                        // "Explore Now →" White Pill Button (completely visible)
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => NotesSubjectScreen(
                                  course: course,
                                  semester: semester,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Explore Now',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0F1E4A),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 13,
                                  color: Color(0xFF0F1E4A),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 6),

                  // Right Column: 3D Graduation Cap on Stacked Books with Glow & Sparkles
                  Expanded(
                    flex: 9,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Soft Radial Glow behind the books
                        Container(
                          width: 125,
                          height: 125,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.22),
                                const Color(0xFF60A5FA).withValues(alpha: 0.25),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                        // Sparkling stars
                        Positioned(
                          top: 4,
                          left: 4,
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 13,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        Positioned(
                          bottom: 6,
                          right: 4,
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 10,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                        // 3D Graduation Cap on Stack of Books (100% Transparent PNG, No dark rectangle!)
                        Image.asset(
                          'assets/images/banner_cap_transparent.png',
                          height: 128,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, _, _) => const SizedBox(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// F. Resources Section: Notes & Assignments cards
  Widget _buildResourcesSection({
    required BuildContext context,
    required String course,
    required int semester,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Resources',
                  style: GoogleFonts.outfit(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F1E4A),
                  ),
                ),
                Text(
                  '$course • Semester $semester',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NotesSubjectScreen(
                      course: course,
                      semester: semester,
                    ),
                  ),
                );
              },
              child: Row(
                children: [
                  Text(
                    'View all',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            // Notes Card
            Expanded(
              child: _buildResourceCard(
                bgColor: const Color(0xFFF0F6FE),
                borderColor: const Color(0xFFDBEAFE),
                icon: Icons.menu_book_rounded,
                iconColor: const Color(0xFF2563EB),
                iconBg: const Color(0xFFDBEAFE),
                title: 'Notes',
                subtitle: 'All subject notes',
                artImagePath: 'assets/images/res_notes_art.png',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotesSubjectScreen(
                        course: course,
                        semester: semester,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            // Assignments Card (full word, never truncated)
            Expanded(
              child: _buildResourceCard(
                bgColor: const Color(0xFFFFF8F1),
                borderColor: const Color(0xFFFED7AA),
                icon: Icons.assignment_turned_in_rounded,
                iconColor: const Color(0xFFEA580C),
                iconBg: const Color(0xFFFFEDD5),
                title: 'Assignments',
                subtitle: 'Tasks & submissions',
                artImagePath: 'assets/images/res_assignment_art.png',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AssignmentsScreen(
                        course: course,
                        semester: semester,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResourceCard({
    required Color bgColor,
    required Color borderColor,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String artImagePath,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 112,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Stack(
              children: [
                // 3D Art Graphic in background right
                Positioned(
                  top: 2,
                  right: 0,
                  child: Image.asset(
                    artImagePath,
                    height: 50,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),

                // Text & Icon on left (allocated width ensures zero collision)
                Padding(
                  padding: const EdgeInsets.only(right: 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: iconBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 17, color: iconColor),
                      ),
                      const Spacer(),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F1E4A),
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),

                // Chevron Arrow at bottom right
                Positioned(
                  bottom: 2,
                  right: 0,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      size: 15,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// G. Study Tools: Syllabus, PYQs, E-Learning, Time Table in 2-Column Grid
  Widget _buildStudyToolsSection({
    required BuildContext context,
    required String course,
    required int semester,
  }) {
    final studyTools = [
      _StudyToolItem(
        title: 'Syllabus',
        subtitle: 'Course outline',
        icon: Icons.list_alt_rounded,
        bgColor: const Color(0xFFE6F7F5),
        borderColor: const Color(0xFFB2DFDB),
        iconBg: const Color(0xFF80CBC4),
        iconColor: const Color(0xFF00695C),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SyllabusScreen(course: course, semester: semester),
            ),
          );
        },
      ),
      _StudyToolItem(
        title: 'PYQs',
        subtitle: 'Previous papers',
        icon: Icons.quiz_outlined,
        bgColor: const Color(0xFFFFF6EA),
        borderColor: const Color(0xFFFFE0B2),
        iconBg: const Color(0xFFFFCC80),
        iconColor: const Color(0xFFE65100),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PyqsScreen(course: course, semester: semester),
            ),
          );
        },
      ),
      _StudyToolItem(
        title: 'E-Learning',
        subtitle: 'YouTube lab',
        icon: Icons.play_circle_outline_rounded,
        bgColor: const Color(0xFFFFECEB),
        borderColor: const Color(0xFFFFCDD2),
        iconBg: const Color(0xFFEF9A9A),
        iconColor: const Color(0xFFC62828),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ELearningScreen(course: course, semester: semester),
            ),
          );
        },
      ),
      _StudyToolItem(
        title: 'Time Table',
        subtitle: 'Weekly schedule',
        icon: Icons.schedule_rounded,
        bgColor: const Color(0xFFF6EEFB),
        borderColor: const Color(0xFFE1BEE7),
        iconBg: const Color(0xFFCE93D8),
        iconColor: const Color(0xFF6A1B9A),
        onTap: () {
          AppHaptics.light(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TimeTableScreen(
                course: course,
                semester: semester,
              ),
            ),
          );
        },
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Study Tools',
          style: GoogleFonts.outfit(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F1E4A),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Syllabus, PYQs & Learning materials',
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 14),

        // 2-Column Grid with comfortable aspect ratio to avoid any text clipping
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 2.05,
          ),
          itemCount: studyTools.length,
          itemBuilder: (context, index) {
            final tool = studyTools[index];
            return Container(
              decoration: BoxDecoration(
                color: tool.bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tool.borderColor, width: 1.1),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: tool.onTap,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: tool.iconBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            tool.icon,
                            size: 20,
                            color: tool.iconColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tool.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F1E4A),
                                ),
                              ),
                              Text(
                                tool.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF64748B),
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
            );
          },
        ),
      ],
    );
  }
}

class _StudyToolItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color bgColor;
  final Color borderColor;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  _StudyToolItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bgColor,
    required this.borderColor,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });
}

class _RealtimeStudentScheduleHero extends StatefulWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> timeDocs;
  final String course;
  final int semester;
  final String todayDay;
  final bool isWeekend;
  final bool isDark;
  final VoidCallback onTap;

  const _RealtimeStudentScheduleHero({
    required this.timeDocs,
    required this.course,
    required this.semester,
    required this.todayDay,
    required this.isWeekend,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_RealtimeStudentScheduleHero> createState() =>
      _RealtimeStudentScheduleHeroState();
}

class _RealtimeStudentScheduleHeroState
    extends State<_RealtimeStudentScheduleHero> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _parseTimeMinutes(String timeStr) {
    try {
      final clean = timeStr.trim().toUpperCase();
      final isPm = clean.contains('PM');
      final isAm = clean.contains('AM');
      final parts =
          clean.replaceAll('AM', '').replaceAll('PM', '').trim().split(':');
      var h = int.parse(parts[0]);
      final m = parts.length > 1 ? int.parse(parts[1]) : 0;
      if (isPm && h < 12) h += 12;
      if (isAm && h == 12) h = 0;
      return h * 60 + m;
    } catch (_) {
      return -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. Filter items for student's course and semester
    final activeItems = widget.timeDocs
        .map((d) => TimeTableItem.fromFirestore(d))
        .where((i) => i.semester == widget.semester)
        .toList();

    // Sort by startTime
    activeItems.sort((a, b) {
      final mA = _parseTimeMinutes(a.startTime);
      final mB = _parseTimeMinutes(b.startTime);
      return mA.compareTo(mB);
    });

    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;

    TimeTableItem? currentItem;
    TimeTableItem? nextItem;
    int minsUntilNext = 9999;
    bool allDone = false;

    if (activeItems.isNotEmpty) {
      for (final item in activeItems) {
        final start = _parseTimeMinutes(item.startTime);
        final end = _parseTimeMinutes(item.endTime);
        if (start < 0 || end < 0) continue;

        if (currentMinutes >= start && currentMinutes <= end) {
          currentItem = item;
          break;
        } else if (start > currentMinutes) {
          final diff = start - currentMinutes;
          if (diff < minsUntilNext) {
            minsUntilNext = diff;
            nextItem = item;
          }
        }
      }

      if (currentItem == null && nextItem == null) {
        final maxEnd = activeItems
            .map((i) => _parseTimeMinutes(i.endTime))
            .fold<int>(0, (prev, elem) => elem > prev ? elem : prev);
        if (currentMinutes > maxEnd) {
          allDone = true;
        }
      }
    }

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

    if (currentItem != null) {
      final end = _parseTimeMinutes(currentItem.endTime);
      final left = (end - currentMinutes).clamp(0, 180);
      badgeText = 'LIVE NOW 🔴';
      badgeBg = const Color(0xFF450A0A).withValues(alpha: 0.9);
      badgeBorder = const Color(0xFFEF4444).withValues(alpha: 0.5);
      badgeTextColor = const Color(0xFFFCA5A5);
      badgeIcon = Icons.sensors_rounded;
      timeMeta = 'Ends in ${left}m${currentItem.room.isNotEmpty ? " • Room ${currentItem.room}" : ""}';
      lectureTitle = currentItem.subjectName;
      subtitle = '${currentItem.startTime} - ${currentItem.endTime}';
      leadingIcon = Icons.live_tv_rounded;
      leadingIconColor = const Color(0xFFF87171);
      gradientColors = const [
        Color(0xFF1E1B4B),
        Color(0xFF311042),
        Color(0xFF1E1035),
      ];
    } else if (nextItem != null) {
      badgeText = 'UPCOMING ⚡';
      badgeBg = const Color(0xFF064E3B).withValues(alpha: 0.85);
      badgeBorder = const Color(0xFF10B981).withValues(alpha: 0.4);
      badgeTextColor = const Color(0xFF34D399);
      badgeIcon = null;

      if (minsUntilNext <= 60) {
        timeMeta = 'Left ${minsUntilNext}m';
      } else {
        final hours = minsUntilNext ~/ 60;
        final mins = minsUntilNext % 60;
        timeMeta = 'In ${hours}h ${mins}m (${nextItem.startTime})';
      }

      lectureTitle = nextItem.subjectName;
      subtitle = 'Room ${nextItem.room.isNotEmpty ? nextItem.room : "TBD"} • Starts at ${nextItem.startTime}';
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
      timeMeta = 'All lectures done';
      lectureTitle = 'All Done for Today! Great Job 👏';
      subtitle = 'No more lectures scheduled today';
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
      timeMeta = widget.isWeekend ? 'Weekend break' : 'All clear today';
      lectureTitle = widget.isWeekend
          ? 'Happy Weekend! Relax & Recharge ☕'
          : 'No Classes Scheduled Today ✨';
      subtitle = widget.isWeekend
          ? 'No classes scheduled today'
          : 'Enjoy your free day or revise notes';
      leadingIcon =
          widget.isWeekend ? Icons.beach_access_rounded : Icons.wb_sunny_rounded;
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
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: gradientColors.first.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left Circular Icon
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  leadingIcon,
                  color: leadingIconColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),

              // Title & Meta Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Badge + Time meta info in one sleek row
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: badgeBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (badgeIcon != null) ...[
                                Icon(badgeIcon, size: 8, color: badgeTextColor),
                                const SizedBox(width: 3),
                              ],
                              Text(
                                badgeText,
                                style: GoogleFonts.outfit(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: badgeTextColor,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            timeMeta,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    // Lecture / Status Title
                    Text(
                      lectureTitle,
                      style: GoogleFonts.outfit(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1.5),
                    // Subtitle / Timing info
                    Text(
                      subtitle,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.7),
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
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
