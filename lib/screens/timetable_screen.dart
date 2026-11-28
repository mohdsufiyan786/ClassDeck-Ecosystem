import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/constants/app_constants.dart';
import '../models/note_doc.dart';
import '../models/timetable_item.dart';
import '../providers/theme_provider.dart';
import '../utils/app_haptics.dart';
import 'note_pdf_screen.dart';

class TimeTableScreen extends StatefulWidget {
  final String course;
  final int semester;

  const TimeTableScreen({
    super.key,
    required this.course,
    required this.semester,
  });

  @override
  State<TimeTableScreen> createState() => _TimeTableScreenState();
}

class _TimeTableScreenState extends State<TimeTableScreen> {
  static const List<String> _weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  late String _selectedCourse;
  late int _selectedSemester;
  late String _selectedDay;
  late String _todayDayName;

  @override
  void initState() {
    super.initState();
    _selectedCourse = widget.course.trim().isNotEmpty
        ? widget.course.trim()
        : AppConstants.courses.first;
    _selectedSemester = widget.semester.clamp(1, 8);
    _todayDayName = _computeTodayDayName();

    // Default to today if it's Monday-Saturday; otherwise default to Monday
    if (_weekDays.contains(_todayDayName)) {
      _selectedDay = _todayDayName;
    } else {
      _selectedDay = 'Monday';
    }
  }

  String _computeTodayDayName() {
    final now = DateTime.now();
    switch (now.weekday) {
      case DateTime.monday:
        return 'Monday';
      case DateTime.tuesday:
        return 'Tuesday';
      case DateTime.wednesday:
        return 'Wednesday';
      case DateTime.thursday:
        return 'Thursday';
      case DateTime.friday:
        return 'Friday';
      case DateTime.saturday:
        return 'Saturday';
      default:
        return 'Sunday';
    }
  }

  int _daySortIndex(String day) {
    final clean = day.trim().toLowerCase();
    final index = _weekDays.indexWhere((d) => d.toLowerCase() == clean);
    return index == -1 ? 99 : index;
  }

  void _openPdfIfPresent(TimeTableItem item) {
    if (item.fileUrl == null || item.fileUrl!.isEmpty) return;
    AppHaptics.light(context);
    final note = NoteDoc(
      id: item.id,
      title: '${item.subjectName} - Schedule',
      subject: item.subjectName,
      subjectId: item.subjectId,
      unit: '0',
      category: 'timetable',
      course: item.course,
      semester: item.semester,
      uploaderUid: item.createdBy,
      uploaderName: item.facultyName.isNotEmpty ? item.facultyName : 'Admin',
      pdfUrl: item.fileUrl!,
      supabaseUrl: item.fileUrl!,
      createdAt: item.createdAt ?? DateTime.now(),
      status: 'published',
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotePdfScreen(note: note),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: isDark ? Colors.white : const Color(0xFF0F1E4A),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Class Timetable',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF0F1E4A),
              ),
            ),
            Text(
              '$_selectedCourse · Semester $_selectedSemester',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
        actions: [
          _buildFilterChip(isDark),
          const SizedBox(width: 12),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('time_table')
            .where('course', isEqualTo: _selectedCourse)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString(), isDark);
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: ThemeProvider.brandPrimary,
              ),
            );
          }

          // Parse and filter all items for current semester
          final allDocs = snapshot.data?.docs ?? [];
          final allItems = allDocs
              .map((d) => TimeTableItem.fromFirestore(d))
              .where((item) => item.semester == _selectedSemester)
              .toList()
            ..sort((a, b) {
              final dayCmp = _daySortIndex(a.day).compareTo(_daySortIndex(b.day));
              if (dayCmp != 0) return dayCmp;
              final aMins = TimeTableItem.parseTimeToMinutes(a.startTime) ?? 9999;
              final bMins = TimeTableItem.parseTimeToMinutes(b.startTime) ?? 9999;
              return aMins.compareTo(bMins);
            });

          // Filter by selected day if not 'All Days'
          final displayItems = _selectedDay == 'All Days'
              ? allItems
              : allItems
                  .where((item) =>
                      item.day.trim().toLowerCase() ==
                      _selectedDay.trim().toLowerCase())
                  .toList();

          return Column(
            children: [
              // Top Day Navigation Bar
              _buildDaySelector(allItems, isDark),

              // Timetable content or empty state
              Expanded(
                child: displayItems.isEmpty
                    ? _buildEmptyState(isDark)
                    : _buildTimetableList(displayItems, now, isDark),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Day selection bar with "Today" indicator and lecture count pills
  Widget _buildDaySelector(List<TimeTableItem> allItems, bool isDark) {
    final days = [..._weekDays, 'All Days'];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: days.map((day) {
            final isSelected = _selectedDay == day;
            final isToday = day == _todayDayName;
            final dayCount = day == 'All Days'
                ? allItems.length
                : allItems
                    .where((i) =>
                        i.day.trim().toLowerCase() == day.trim().toLowerCase())
                    .length;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () {
                  AppHaptics.selection(context);
                  setState(() => _selectedDay = day);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF2563EB)
                        : (isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF2563EB)
                          : (isToday
                              ? const Color(0xFF10B981)
                              : Colors.transparent),
                      width: 1.2,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF2563EB)
                                  .withValues(alpha: 0.28),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isToday) ...[
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? const Color(0xFF6EE7B7)
                                : const Color(0xFF10B981),
                          ),
                        ),
                      ],
                      Text(
                        day == 'All Days' ? 'All Days' : day.substring(0, 3),
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : (isDark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFF334155)),
                        ),
                      ),
                      if (dayCount > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.22)
                                : (isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFE2E8F0)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$dayCount',
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B)),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  /// Timetable cards list with status highlights
  Widget _buildTimetableList(
    List<TimeTableItem> items,
    DateTime now,
    bool isDark,
  ) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isOngoing = item.isOngoingNow(now, _todayDayName);
        final isUpcoming = item.isUpcomingToday(now, _todayDayName);
        final isFinished = item.isFinishedToday(now, _todayDayName);

        return _buildLectureCard(
          item: item,
          isOngoing: isOngoing,
          isUpcoming: isUpcoming,
          isFinished: isFinished,
          isDark: isDark,
          showDayBadge: _selectedDay == 'All Days',
        );
      },
    );
  }

  Widget _buildLectureCard({
    required TimeTableItem item,
    required bool isOngoing,
    required bool isUpcoming,
    required bool isFinished,
    required bool isDark,
    required bool showDayBadge,
  }) {
    Color cardBg;
    Color borderColor;
    if (isOngoing) {
      cardBg = isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5);
      borderColor = const Color(0xFF10B981);
    } else {
      cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
      borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
          width: isOngoing ? 1.5 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: isOngoing
                ? const Color(0xFF10B981).withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: item.fileUrl != null ? () => _openPdfIfPresent(item) : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Timing pill & Status badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Time range
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: Color(0xFF4F46E5),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            item.startTime.isNotEmpty && item.endTime.isNotEmpty
                                ? '${item.startTime} - ${item.endTime}'
                                : (item.startTime.isNotEmpty
                                    ? item.startTime
                                    : 'Schedule pending'),
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFF818CF8)
                                  : const Color(0xFF4F46E5),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Status Pill (Live / Upcoming / Finished / Day name)
                    if (isOngoing)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'ONGOING NOW',
                              style: GoogleFonts.outfit(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (showDayBadge)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.day,
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFFCBD5E1)
                                : const Color(0xFF475569),
                          ),
                        ),
                      )
                    else if (isUpcoming && item.day == _todayDayName)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Upcoming',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1D4ED8),
                          ),
                        ),
                      )
                    else if (isFinished && item.day == _todayDayName)
                      Text(
                        'Completed',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 12),

                // Subject Name
                Text(
                  item.subjectName,
                  style: GoogleFonts.outfit(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                    height: 1.25,
                  ),
                ),

                const SizedBox(height: 10),

                // Details Row: Room, Teacher, Attachment
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Room badge
                    if (item.room.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF475569)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.meeting_room_outlined,
                              size: 13,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.room,
                              style: GoogleFonts.outfit(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Faculty badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF475569)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            item.facultyName.isNotEmpty
                                ? item.facultyName
                                : (item.authorType == 'faculty'
                                    ? 'Faculty'
                                    : 'Admin Verified'),
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // PDF attachment indicator
                    if (item.fileUrl != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 12,
                              color: Color(0xFFDC2626),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'View PDF',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFDC2626),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),

                if (item.note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    item.note,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Empty state when no classes are scheduled
  Widget _buildEmptyState(bool isDark) {
    final isSunday = _selectedDay == 'Sunday';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSunday
                    ? Icons.weekend_rounded
                    : Icons.event_available_rounded,
                size: 38,
                color: const Color(0xFF8E24AA),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isSunday
                  ? 'Happy Weekend! 🎉'
                  : (_selectedDay == 'All Days'
                      ? 'No Timetable Published'
                      : 'No Classes on $_selectedDay'),
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF0F1E4A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isSunday
                  ? 'No classes scheduled for Sunday. Recharge and get ready for the upcoming week!'
                  : 'Classes updated by your college admin will appear here automatically in real time.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 13.5,
                height: 1.4,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            if (_selectedDay != 'All Days')
              OutlinedButton.icon(
                onPressed: () {
                  AppHaptics.light(context);
                  setState(() => _selectedDay = 'All Days');
                },
                icon: const Icon(Icons.calendar_view_week_rounded, size: 16),
                label: const Text('View All Days'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  side: const BorderSide(color: Color(0xFF2563EB)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Error state
  Widget _buildErrorState(String error, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(height: 12),
            Text(
              'Could not load timetable',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF0F1E4A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              error,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Filter chip in AppBar to quickly toggle Course or Semester
  Widget _buildFilterChip(bool isDark) {
    return PopupMenuButton<int>(
      tooltip: 'Change Semester',
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      onSelected: (sem) {
        AppHaptics.selection(context);
        setState(() => _selectedSemester = sem);
      },
      itemBuilder: (context) => List.generate(
        8,
        (i) => PopupMenuItem<int>(
          value: i + 1,
          child: Row(
            children: [
              Icon(
                _selectedSemester == i + 1
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 16,
                color: _selectedSemester == i + 1
                    ? const Color(0xFF2563EB)
                    : Colors.grey,
              ),
              const SizedBox(width: 8),
              Text(
                'Semester ${i + 1}',
                style: GoogleFonts.outfit(
                  fontWeight: _selectedSemester == i + 1
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.tune_rounded,
              size: 14,
              color: Color(0xFF2563EB),
            ),
            const SizedBox(width: 5),
            Text(
              'Sem $_selectedSemester',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF0F1E4A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
