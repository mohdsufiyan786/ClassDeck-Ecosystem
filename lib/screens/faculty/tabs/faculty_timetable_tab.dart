import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/noteverse_theme.dart';
import '../../../models/subject_item.dart';
import '../../../providers/faculty_prefs_provider.dart';
import '../../../services/subjects_repository.dart';
import '../../../widgets/cd_empty_state.dart';

class FacultyTimetableTab extends StatefulWidget {
  final VoidCallback? onBack;

  const FacultyTimetableTab({super.key, this.onBack});

  @override
  State<FacultyTimetableTab> createState() => _FacultyTimetableTabState();
}

class _FacultyTimetableTabState extends State<FacultyTimetableTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  String _selectedDay =
      _days[DateTime.now().weekday <= 6 ? DateTime.now().weekday - 1 : 0];

  Future<void> _openAddLecture(String course, int semester) async {
    final subjects =
        await SubjectsRepository().watchSubjectItems(course, semester).first;
    if (!mounted) return;
    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No subjects for this course/semester')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AddLectureScreen(
          initialCourse: course,
          initialSemester: semester,
          initialSubjects: subjects,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final facultyPrefs = context.watch<FacultyPrefsProvider>();
    final course = facultyPrefs.selectedCourse;
    final semester = facultyPrefs.selectedSemester;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  if (widget.onBack != null || Navigator.of(context).canPop()) ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () {
                        if (widget.onBack != null) {
                          widget.onBack!();
                        } else if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Text('Timetable',
                      style: GoogleFonts.outfit(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5)),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _openAddLecture(course, semester),
                    style: FilledButton.styleFrom(
                      backgroundColor: NoteverseTheme.brandPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      'Add Lecture',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: course,
                      decoration: InputDecoration(
                        labelText: 'Course',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      items: AppConstants.courses
                          .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c, style: GoogleFonts.outfit())))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          context.read<FacultyPrefsProvider>().setCourse(v);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      value: semester,
                      decoration: InputDecoration(
                        labelText: 'Sem',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      items: List.generate(
                        8,
                        (i) => DropdownMenuItem(
                            value: i + 1,
                            child:
                                Text('Sem ${i + 1}', style: GoogleFonts.outfit())),
                      ),
                      onChanged: (v) {
                        if (v != null) {
                          context.read<FacultyPrefsProvider>().setSemester(v);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemCount: _days.length,
                itemBuilder: (context, i) {
                  final day = _days[i];
                  final selected = _selectedDay == day;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedDay = day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? NoteverseTheme.brandPrimary
                            : cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        day.substring(0, 3),
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : cs.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('time_table')
                    .where('course', isEqualTo: course)
                    .where('semester', isEqualTo: semester)
                    .where('day', isEqualTo: _selectedDay)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(strokeWidth: 2.5));
                  }
                  if (snap.hasError) {
                    return CdEmptyState(
                      icon: Icons.error_outline_rounded,
                      iconColor: NoteverseTheme.rose,
                      title: 'Failed to load',
                      subtitle: snap.error.toString(),
                    );
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return CdEmptyState(
                      icon: Icons.schedule_outlined,
                      title: 'No Classes on $_selectedDay',
                      subtitle:
                          'No lectures for $course Sem $semester on $_selectedDay.\nTap "Add Lecture" above to create one.',
                    );
                  }
                  final sorted = [...docs]
                    ..sort((a, b) {
                      final aS = a.data()['startTime'] as String? ?? '';
                      final bS = b.data()['startTime'] as String? ?? '';
                      return aS.compareTo(bS);
                    });
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: sorted.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final data = sorted[i].data();
                      final subject = (data['subjectName'] ?? '').toString();
                      final start = (data['startTime'] ?? '').toString();
                      final end = (data['endTime'] ?? '').toString();
                      final room = (data['room'] ?? '').toString();
                      final facName = (data['facultyName'] ?? '').toString();
                      return _TimetableCard(
                        subject: subject,
                        start: start,
                        end: end,
                        room: room,
                        faculty: facName,
                        isDark: isDark,
                        cs: cs,
                        onDelete: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete lecture?'),
                              content: Text(
                                  'Remove $subject from $_selectedDay timetable?'),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancel')),
                                TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Delete',
                                        style: TextStyle(
                                            color: NoteverseTheme.rose))),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await sorted[i].reference.delete();
                          }
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimetableCard extends StatelessWidget {
  const _TimetableCard({
    required this.subject,
    required this.start,
    required this.end,
    required this.room,
    required this.faculty,
    required this.isDark,
    required this.cs,
    required this.onDelete,
  });
  final String subject, start, end, room, faculty;
  final bool isDark;
  final ColorScheme cs;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0x22FFFFFF) : const Color(0x140F172A),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 68,
              child: Column(
                children: [
                  Text(start,
                      style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: NoteverseTheme.brandPrimary)),
                  Container(
                      width: 1.5,
                      height: 24,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color:
                          NoteverseTheme.brandPrimary.withValues(alpha: 0.3)),
                  Text(end,
                      style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface.withValues(alpha: 0.6))),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(subject,
                      style: GoogleFonts.outfit(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  if (room.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(children: [
                      Icon(Icons.room_outlined,
                          size: 13,
                          color: cs.onSurface.withValues(alpha: 0.55)),
                      const SizedBox(width: 4),
                      Text(room,
                          style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              color: cs.onSurface.withValues(alpha: 0.65))),
                    ]),
                  ],
                  if (faculty.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Row(children: [
                      Icon(Icons.person_outline_rounded,
                          size: 13,
                          color: cs.onSurface.withValues(alpha: 0.55)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(faculty,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                                fontSize: 12.5,
                                color: cs.onSurface.withValues(alpha: 0.65))),
                      ),
                    ]),
                  ],
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline_rounded,
                  size: 20,
                  color: NoteverseTheme.rose.withValues(alpha: 0.7)),
              onPressed: onDelete,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddLectureScreen extends StatefulWidget {
  const _AddLectureScreen({
    required this.initialCourse,
    required this.initialSemester,
    required this.initialSubjects,
  });
  final String initialCourse;
  final int initialSemester;
  final List<SubjectItem> initialSubjects;

  @override
  State<_AddLectureScreen> createState() => _AddLectureScreenState();
}

class _AddLectureScreenState extends State<_AddLectureScreen> {
  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];
  late String _course = widget.initialCourse;
  late int _semester = widget.initialSemester;
  SubjectItem? _subject;
  List<SubjectItem> _subjects = const [];
  String _day = _days.first;
  final _start = TextEditingController(text: '09:30 AM');
  final _end = TextEditingController(text: '10:30 AM');
  final _room = TextEditingController(text: 'Room 302');
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _subjects = widget.initialSubjects;
    _subject = _subjects.isEmpty ? null : _subjects.first;
  }

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _reloadSubjects() async {
    final list =
        await SubjectsRepository().watchSubjectItems(_course, _semester).first;
    if (!mounted) return;
    setState(() {
      _subjects = list;
      _subject = _subjects.isEmpty ? null : _subjects.first;
    });
  }

  Future<void> _save() async {
    final subject = _subject;
    final start = _start.text.trim();
    final end = _end.text.trim();
    if (subject == null || start.isEmpty || end.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Subject, start and end time are required')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      await FirebaseFirestore.instance.collection('time_table').add({
        'course': _course,
        'semester': _semester,
        'subjectId': subject.id,
        'subjectName': subject.name,
        'day': _day,
        'startTime': start,
        'endTime': end,
        'room': _room.text.trim(),
        'createdBy': user?.uid ?? '',
        'authorType': 'faculty',
        'facultyName': user?.displayName ?? 'Faculty',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lecture added successfully!')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  TimeOfDay _parseTime(String s) {
    try {
      final parts = s.split(' ');
      final timeParts = parts[0].split(':');
      int h = int.parse(timeParts[0]);
      final m = int.parse(timeParts[1]);
      if (parts.length > 1 && parts[1].toUpperCase() == 'PM' && h < 12) {
        h += 12;
      } else if (parts.length > 1 && parts[1].toUpperCase() == 'AM' && h == 12) {
        h = 0;
      }
      return TimeOfDay(hour: h, minute: m);
    } catch (_) {
      return const TimeOfDay(hour: 9, minute: 30);
    }
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final initial = _parseTime(controller.text);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null && mounted) {
      setState(() {
        controller.text = picked.format(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final quickSlots = [
      {'label': '09:00 - 10:00 AM', 'start': '09:00 AM', 'end': '10:00 AM'},
      {'label': '10:00 - 11:00 AM', 'start': '10:00 AM', 'end': '11:00 AM'},
      {'label': '11:15 - 12:15 PM', 'start': '11:15 AM', 'end': '12:15 PM'},
      {'label': '01:00 - 02:00 PM', 'start': '01:00 PM', 'end': '02:00 PM'},
      {'label': '02:00 - 03:00 PM', 'start': '02:00 PM', 'end': '03:00 PM'},
      {'label': '03:00 - 04:00 PM', 'start': '03:00 PM', 'end': '04:00 PM'},
    ];

    final quickRooms = [
      'Room 101',
      'Room 202',
      'Room 303',
      'Lab 1',
      'Lab 2',
      'Seminar Hall',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Add Lecture Schedule',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  cs.primary.withOpacity(isDark ? 0.25 : 0.1),
                  cs.tertiary.withOpacity(isDark ? 0.15 : 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: cs.primary.withOpacity(isDark ? 0.3 : 0.2),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Class Timetable Entry',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Classes instantly reflect on student timetables and faculty schedules.',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Course & Sem
          Text(
            'Target Batch',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _course,
                  decoration: InputDecoration(
                    labelText: 'Course',
                    prefixIcon: const Icon(Icons.school_outlined, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: AppConstants.courses
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c, style: GoogleFonts.outfit()),
                          ))
                      .toList(),
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _course = v);
                    await _reloadSubjects();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  value: _semester,
                  decoration: InputDecoration(
                    labelText: 'Semester',
                    prefixIcon:
                        const Icon(Icons.format_list_numbered, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: List.generate(
                    8,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text('Sem ${i + 1}', style: GoogleFonts.outfit()),
                    ),
                  ),
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _semester = v);
                    await _reloadSubjects();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Subject
          Text(
            'Subject',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<SubjectItem>(
            isExpanded: true,
            value: _subject,
            decoration: InputDecoration(
              labelText: 'Select Subject',
              prefixIcon: const Icon(Icons.menu_book_outlined, size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            items: _subjects
                .map((s) => DropdownMenuItem(
                      value: s,
                      child: Text(
                        s.name,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(),
                      ),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _subject = v),
          ),
          const SizedBox(height: 20),

          // Day Selection
          Text(
            'Day of Week',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _days.map((day) {
                final isSel = _day == day;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      day.substring(0, 3),
                      style: GoogleFonts.outfit(
                        fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
                        color: isSel ? Colors.white : cs.onSurface,
                      ),
                    ),
                    selected: isSel,
                    selectedColor: cs.primary,
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _day = day);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),

          // Timings with picker & presets
          Text(
            'Class Timings',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _start,
                  readOnly: true,
                  onTap: () => _pickTime(_start),
                  decoration: InputDecoration(
                    labelText: 'Start Time',
                    suffixIcon: const Icon(Icons.access_time_rounded, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _end,
                  readOnly: true,
                  onTap: () => _pickTime(_end),
                  decoration: InputDecoration(
                    labelText: 'End Time',
                    suffixIcon: const Icon(Icons.access_time_rounded, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Quick Time Presets
          Text(
            'Quick Period Slots:',
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: quickSlots.map((slot) {
              final isMatch = _start.text == slot['start'] &&
                  _end.text == slot['end'];
              return ActionChip(
                label: Text(
                  slot['label']!,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: isMatch ? FontWeight.w700 : FontWeight.w500,
                    color: isMatch ? cs.primary : cs.onSurface,
                  ),
                ),
                backgroundColor: isMatch
                    ? cs.primary.withOpacity(0.12)
                    : cs.surfaceVariant.withOpacity(0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isMatch ? cs.primary : Colors.transparent,
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _start.text = slot['start']!;
                    _end.text = slot['end']!;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Room / Lab
          Text(
            'Classroom / Venue',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _room,
            decoration: InputDecoration(
              labelText: 'Room / Lab',
              hintText: 'e.g., Room 302, Lab 4',
              prefixIcon: const Icon(Icons.meeting_room_outlined, size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: quickRooms.map((r) {
              return ActionChip(
                label: Text(
                  r,
                  style: GoogleFonts.outfit(fontSize: 11),
                ),
                backgroundColor: _room.text == r
                    ? cs.secondaryContainer
                    : cs.surfaceVariant.withOpacity(0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                onPressed: () {
                  setState(() => _room.text = r);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 28),

          // Submit Button
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                _saving ? 'Publishing Schedule...' : 'Publish Lecture Schedule',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
