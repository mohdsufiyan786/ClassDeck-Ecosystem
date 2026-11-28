import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../models/subject_item.dart';
import '../../providers/user_provider.dart';
import '../../services/notification_dispatch_service.dart';
import '../../services/subjects_repository.dart';
import '../../services/supabase_storage_service.dart';

enum FacultyUploadType { notes, assignment, syllabus, pyq, elearning }

/// Executive Faculty Upload Screen for Notes, Assignments, Syllabi, PYQs, and E-Learning.
/// Provides rich, interactive forms, quick deadline presets, PDF preview box,
/// and smooth publish flow.
class FacultyUploadScreen extends StatefulWidget {
  const FacultyUploadScreen({
    super.key,
    this.initialType = FacultyUploadType.notes,
  });

  final FacultyUploadType initialType;

  @override
  State<FacultyUploadScreen> createState() => _FacultyUploadScreenState();
}

class _FacultyUploadScreenState extends State<FacultyUploadScreen> {
  final _unit = TextEditingController(text: '1');
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _url = TextEditingController();
  final _creator = TextEditingController();
  DateTime _deadline = DateTime.now().add(const Duration(days: 7));
  FacultyUploadType _type = FacultyUploadType.notes;
  bool _busy = false;
  String? _pickedPath;
  String? _selectedCourse;
  int _semester = 1;
  SubjectItem? _subject;

  @override
  void dispose() {
    _unit.dispose();
    _title.dispose();
    _description.dispose();
    _url.dispose();
    _creator.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    final authUser = FirebaseAuth.instance.currentUser;
    _creator.text = authUser?.displayName ?? 'Faculty';
  }

  Future<void> _upload() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final path = _pickedPath;
    final needsFile = _type != FacultyUploadType.elearning;
    final user = Provider.of<UserProvider>(context, listen: false).user;
    final profileCourse = (user?.course ?? '').trim();
    final course = _selectedCourse ??
        (profileCourse.isNotEmpty ? profileCourse : AppConstants.courses.first);
    final profileCollege = (user?.college ?? '').trim();
    final college = profileCollege.isNotEmpty
        ? profileCollege
        : AppConstants.collegeName;
    final subject = _subject;

    if (uid == null || subject == null || (needsFile && path == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            needsFile
                ? 'Please select subject and pick a PDF document'
                : 'Please select subject and fill in the required fields',
          ),
        ),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'role': 'faculty',
          'facultyApproved': true,
        }, SetOptions(merge: true));
      } catch (err) {
        debugPrint('Sync user role err: $err');
      }
      final uploaderName =
          FirebaseAuth.instance.currentUser?.displayName ?? 'Faculty';
      final createdAt = FieldValue.serverTimestamp();
      final typeKey = _type.name;

      if (_type == FacultyUploadType.elearning) {
        final normalizedUrl = _normalizeUrl(_url.text);
        final finalTitle = _title.text.trim();
        if (finalTitle.isEmpty || normalizedUrl.isEmpty) {
          throw Exception('Title and URL are required for e-learning.');
        }
        await FirebaseFirestore.instance.collection('e_learning').add({
          'title': finalTitle,
          'url': normalizedUrl,
          'link': normalizedUrl,
          'videoUrl': normalizedUrl,
          'creator': _creator.text.trim(),
          'college': college,
          'course': course,
          'semester': _semester,
          'subjectId': subject.id,
          'subjectName': subject.name,
          'createdBy': uid,
          'authorType': 'faculty',
          'createdAt': createdAt,
        });
        try {
          await _logRecentUpload(
            uid: uid,
            kind: typeKey,
            title: finalTitle,
            college: college,
            course: course,
            semester: _semester,
            subjectId: subject.id,
            subjectName: subject.name,
            url: normalizedUrl,
          );
        } catch (logErr) {
          debugPrint('Recent upload log skipped: $logErr');
        }
      } else {
        final selectedPath = path!;
        final file = File(selectedPath);
        final fileName = selectedPath.split(Platform.pathSeparator).last;
        final titleFromFile = fileName.replaceAll(
          RegExp(r'\.pdf$', caseSensitive: false),
          '',
        );
        final manualTitle = _title.text.trim();
        final finalTitle = manualTitle.isEmpty ? titleFromFile : manualTitle;

        String storagePath;
        if (_type == FacultyUploadType.syllabus) {
          storagePath = SupabaseStorageService.buildSyllabusStoragePath(
            course: course,
            semester: _semester,
            subject: subject.name,
            fileName: fileName,
          );
        } else if (_type == FacultyUploadType.pyq) {
          storagePath = SupabaseStorageService.buildPyqsStoragePath(
            course: course,
            semester: _semester,
            subject: subject.name,
            fileName: fileName,
          );
        } else if (_type == FacultyUploadType.assignment) {
          storagePath = SupabaseStorageService.buildAssignmentStoragePath(
            course: course,
            semester: _semester,
            subject: subject.name,
            fileName: fileName,
          );
        } else {
          final unit = _unit.text.trim().isEmpty ? '1' : _unit.text.trim();
          storagePath = SupabaseStorageService.buildNoteStoragePath(
            course: course,
            semester: _semester,
            subject: subject.name,
            unit: unit,
          );
        }

        final url = await SupabaseStorageService().uploadPdfFile(
          file: file,
          storagePath: storagePath,
        );

        if (_type == FacultyUploadType.syllabus) {
          await FirebaseFirestore.instance.collection('syllabus').add({
            'fileName': fileName,
            'pdfUrl': url,
            'fileUrl': url,
            'storagePath': storagePath,
            'college': college,
            'course': course,
            'semester': _semester,
            'subjectId': subject.id,
            'subjectName': subject.name,
            'createdBy': uid,
            'authorType': 'faculty',
            'createdAt': createdAt,
          });
        } else if (_type == FacultyUploadType.pyq) {
          await FirebaseFirestore.instance.collection('pyqs').add({
            'title': finalTitle,
            'fileName': fileName,
            'pdfUrl': url,
            'fileUrl': url,
            'storagePath': storagePath,
            'college': college,
            'course': course,
            'semester': _semester,
            'subjectId': subject.id,
            'subjectName': subject.name,
            'createdBy': uid,
            'authorType': 'faculty',
            'uploaderName': uploaderName,
            'uploaderUid': uid,
            'createdAt': createdAt,
          });
        } else if (_type == FacultyUploadType.assignment) {
          await FirebaseFirestore.instance.collection('assignments').add({
            'title': finalTitle,
            'description': _description.text.trim(),
            'fileName': fileName,
            'pdfUrl': url,
            'fileUrl': url,
            'storagePath': storagePath,
            'college': college,
            'course': course,
            'semester': _semester,
            'subjectId': subject.id,
            'subjectName': subject.name,
            'deadline': Timestamp.fromDate(_deadline),
            'deadlineAt': Timestamp.fromDate(_deadline),
            'createdBy': uid,
            'authorType': 'faculty',
            'uploaderName': uploaderName,
            'uploaderUid': uid,
            'createdAt': createdAt,
          });
        } else {
          final unit = _unit.text.trim().isEmpty ? '1' : _unit.text.trim();
          await FirebaseFirestore.instance.collection('notes').add({
            'title': finalTitle,
            'subject': subject.name,
            'subjectId': subject.id,
            'unit': unit,
            'course': course,
            'semester': _semester,
            'college': college,
            'pdfUrl': url,
            'fileUrl': url,
            'storagePath': storagePath,
            'fileName': fileName,
            'uploaderUid': uid,
            'uploaderName': uploaderName,
            'authorType': 'faculty',
            'createdAt': createdAt,
            'status': 'approved',
          });
        }

        try {
          await _logRecentUpload(
            uid: uid,
            kind: typeKey,
            title: finalTitle,
            college: college,
            course: course,
            semester: _semester,
            subjectId: subject.id,
            subjectName: subject.name,
            url: url,
          );
        } catch (logErr) {
          debugPrint('Recent upload log skipped: $logErr');
        }
      }

      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {'uploadCount': FieldValue.increment(1)},
        SetOptions(merge: true),
      );

      try {
        final resourceTitle = _title.text.trim().isNotEmpty
            ? _title.text.trim()
            : subject.name;
        await NotificationDispatchService().notifyStudents(
          course: course,
          semester: _semester,
          title: '${_readableType(_type)}: $resourceTitle',
          body:
              'Prof. $uploaderName uploaded ${_readableType(_type)} for ${subject.name} (Sem $_semester).',
          category: _type.name,
          senderRole: 'faculty',
          senderName: uploaderName,
          senderUid: uid,
          subjectName: subject.name,
        );
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_readableType(_type)} published successfully!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logRecentUpload({
    required String uid,
    required String kind,
    required String title,
    required String college,
    required String course,
    required int semester,
    required String subjectId,
    required String subjectName,
    required String url,
  }) async {
    await FirebaseFirestore.instance.collection('faculty_recent_uploads').add({
      'uploaderUid': uid,
      'kind': kind,
      'title': title,
      'college': college,
      'course': course,
      'semester': semester,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'resourceUrl': url,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  String _normalizeUrl(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '';
    final hasScheme = t.startsWith('http://') || t.startsWith('https://');
    return hasScheme ? t : 'https://$t';
  }

  String _readableType(FacultyUploadType type) {
    switch (type) {
      case FacultyUploadType.notes:
        return 'Study Notes';
      case FacultyUploadType.assignment:
        return 'Assignment';
      case FacultyUploadType.syllabus:
        return 'Syllabus';
      case FacultyUploadType.pyq:
        return 'PYQ Paper';
      case FacultyUploadType.elearning:
        return 'E-Learning';
    }
  }

  Color _typeAccentColor(FacultyUploadType type) {
    switch (type) {
      case FacultyUploadType.notes:
        return const Color(0xFF3B48F6);
      case FacultyUploadType.assignment:
        return const Color(0xFF0284C7);
      case FacultyUploadType.syllabus:
        return const Color(0xFF059669);
      case FacultyUploadType.pyq:
        return const Color(0xFFD97706);
      case FacultyUploadType.elearning:
        return const Color(0xFFE11D48);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = context.watch<UserProvider>().user;
    final requiresFile = _type != FacultyUploadType.elearning;
    final showUnit = _type == FacultyUploadType.notes;
    final isAssignment = _type == FacultyUploadType.assignment;
    final accentColor = _typeAccentColor(_type);

    final profileCourse = (user?.course ?? '').trim();
    final course = _selectedCourse ??
        (profileCourse.isNotEmpty ? profileCourse : AppConstants.courses.first);
    final profileCollege = (user?.college ?? '').trim();
    final college =
        profileCollege.isNotEmpty ? profileCollege : AppConstants.collegeName;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF8FAFD),
      appBar: AppBar(
        title: Text(
          'Upload ${_readableType(_type)}',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Type Switcher Bar ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: FacultyUploadType.values.map((t) {
                    final isSel = t == _type;
                    return GestureDetector(
                      onTap: _busy ? null : () => setState(() => _type = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSel ? _typeAccentColor(t) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _readableType(t),
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isSel ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // ── Section 1: Course, Semester & Subject Card ────────────────
            _buildFormCard(
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.school_rounded, size: 18, color: accentColor),
                      const SizedBox(width: 8),
                      Text(
                        'Academic Scope',
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Text(
                        college,
                        style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Course & Semester Row
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: course,
                          decoration: InputDecoration(
                            labelText: 'Course',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          items: AppConstants.courses
                              .map((c) => DropdownMenuItem(value: c, child: Text(c, style: GoogleFonts.outfit())))
                              .toList(),
                          onChanged: _busy
                              ? null
                              : (v) {
                                  if (v != null) {
                                    setState(() {
                                      _selectedCourse = v;
                                      _subject = null;
                                    });
                                  }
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
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          items: List.generate(
                            8,
                            (i) => DropdownMenuItem(value: i + 1, child: Text('Sem ${i + 1}', style: GoogleFonts.outfit())),
                          ),
                          onChanged: _busy
                              ? null
                              : (v) {
                                  if (v != null) {
                                    setState(() {
                                      _semester = v;
                                      _subject = null;
                                    });
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Subject Selector
                  StreamBuilder<List<SubjectItem>>(
                    key: ValueKey('stream_subjects_${course}_$_semester'),
                    stream: SubjectsRepository().watchSubjectItems(course, _semester),
                    builder: (context, snap) {
                      final subjects = snap.data ?? const <SubjectItem>[];
                      if (subjects.isEmpty) {
                        return DropdownButtonFormField<SubjectItem>(
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Subject',
                            hintText: 'Loading subjects...',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          items: const [],
                          onChanged: null,
                        );
                      }

                      final hasValidSelection = _subject != null &&
                          subjects.any((s) => s.id == _subject!.id || s.name == _subject!.name);
                      final activeSubject = hasValidSelection
                          ? subjects.firstWhere((s) => s.id == _subject!.id || s.name == _subject!.name)
                          : subjects.first;

                      if (_subject != activeSubject) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && _subject != activeSubject) {
                            setState(() => _subject = activeSubject);
                          }
                        });
                      }

                      return DropdownButtonFormField<SubjectItem>(
                        isExpanded: true,
                        value: activeSubject,
                        decoration: InputDecoration(
                          labelText: 'Subject',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        items: subjects
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.name, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit()),
                                ))
                            .toList(),
                        onChanged: _busy ? null : (v) => setState(() => _subject = v),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Section 2: Details & Content Card ──────────────────────────
            _buildFormCard(
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.edit_note_rounded, size: 18, color: accentColor),
                      const SizedBox(width: 8),
                      Text(
                        'Resource Details',
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (showUnit) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _unit,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Unit Number',
                              hintText: '1',
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Wrap(
                          spacing: 6,
                          children: [1, 2, 3, 4, 5].map((u) {
                            final isSel = _unit.text == '$u';
                            return ChoiceChip(
                              label: Text('U$u', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w700)),
                              selected: isSel,
                              selectedColor: accentColor,
                              labelStyle: TextStyle(color: isSel ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF334155))),
                              onSelected: (_) => setState(() => _unit.text = '$u'),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Title field
                  TextField(
                    controller: _title,
                    decoration: InputDecoration(
                      labelText: isAssignment ? 'Assignment Title *' : 'Title (optional)',
                      hintText: isAssignment
                          ? 'e.g. C++ Pointer Lab & Dynamic Memory'
                          : 'Give a descriptive name',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),

                  // Assignment specific description & deadline
                  if (isAssignment) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _description,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Instructions / Problem Statement',
                        hintText: 'Describe key deliverables, format, and instructions...',
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Deadline Picker Box
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.event_available_rounded, size: 16, color: Color(0xFF0284C7)),
                              const SizedBox(width: 6),
                              Text(
                                'Submission Deadline',
                                style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_deadline.day.toString().padLeft(2, '0')}/${_deadline.month.toString().padLeft(2, '0')}/${_deadline.year}  at  '
                                '${_deadline.hour.toString().padLeft(2, '0')}:${_deadline.minute.toString().padLeft(2, '0')}',
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0284C7),
                                ),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: const Icon(Icons.edit_calendar_rounded, size: 16),
                                label: Text('Change', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700)),
                                onPressed: () async {
                                  final pickedDate = await showDatePicker(
                                    context: context,
                                    initialDate: _deadline,
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (pickedDate == null || !context.mounted) return;
                                  final pickedTime = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay.fromDateTime(_deadline),
                                  );
                                  final hour = pickedTime?.hour ?? 23;
                                  final minute = pickedTime?.minute ?? 59;
                                  setState(() {
                                    _deadline = DateTime(
                                      pickedDate.year,
                                      pickedDate.month,
                                      pickedDate.day,
                                      hour,
                                      minute,
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Quick presets
                          Wrap(
                            spacing: 8,
                            children: [
                              _buildDeadlinePresetChip('+3 Days', const Duration(days: 3)),
                              _buildDeadlinePresetChip('+1 Week', const Duration(days: 7)),
                              _buildDeadlinePresetChip('+2 Weeks', const Duration(days: 14)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  // E-Learning URL & Creator
                  if (_type == FacultyUploadType.elearning) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _url,
                      decoration: InputDecoration(
                        labelText: 'Resource URL (YouTube / Virtual Lab)',
                        hintText: 'https://youtube.com/watch?v=... or lab URL',
                        prefixIcon: const Icon(Icons.link_rounded),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _creator,
                      decoration: InputDecoration(
                        labelText: 'Creator / Instructor Name',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Section 3: Document Upload Zone (PDF) ──────────────────────
            if (requiresFile) ...[
              _buildFormCard(
                isDark: isDark,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.attach_file_rounded, size: 18, color: accentColor),
                        const SizedBox(width: 8),
                        Text(
                          'Attach PDF Document',
                          style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (_pickedPath == null)
                      GestureDetector(
                        onTap: _busy
                            ? null
                            : () async {
                                final pick = await FilePicker.platform.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: ['pdf'],
                                );
                                if (pick?.files.single.path != null) {
                                  setState(() => _pickedPath = pick!.files.single.path);
                                }
                              },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFD),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.cloud_upload_rounded, color: accentColor, size: 26),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Tap to choose PDF document',
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Supports verified semester study materials & PDF documents',
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFF10B981).withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFEF4444), size: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _pickedPath!.split(Platform.pathSeparator).last,
                                    style: GoogleFonts.outfit(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'PDF document ready to upload',
                                    style: GoogleFonts.outfit(fontSize: 11.5, color: const Color(0xFF10B981)),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, color: Color(0xFFEF4444)),
                              onPressed: () => setState(() => _pickedPath = null),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // ── Section 4: Publish Action Button ───────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  shadowColor: accentColor.withValues(alpha: 0.4),
                  elevation: 6,
                ),
                onPressed: _busy ? null : _upload,
                child: _busy
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.send_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Publish ${_readableType(_type)} to Students',
                            style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard({required bool isDark, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: child,
    );
  }

  Widget _buildDeadlinePresetChip(String label, Duration duration) {
    return ActionChip(
      label: Text(label, style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w700)),
      backgroundColor: const Color(0xFF0284C7).withValues(alpha: 0.1),
      labelStyle: const TextStyle(color: Color(0xFF0284C7)),
      onPressed: () {
        setState(() {
          _deadline = DateTime.now().add(duration);
        });
      },
    );
  }
}
