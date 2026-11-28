import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import 'package:provider/provider.dart';

import '../models/note_doc.dart';
import '../models/pyq_prediction.dart';
import '../models/subject_item.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/pyq_predictor_service.dart';
import '../services/subjects_repository.dart';
import '../services/supabase_storage_service.dart';
import '../utils/app_haptics.dart';
import '../utils/note_download_helper.dart';
import '../utils/string_normalize.dart';
import 'faculty/faculty_upload_screen.dart';
import 'note_pdf_screen.dart';

/// PYQs — subject list (same semester subjects as Notes), then papers per subject.
class PyqsScreen extends StatefulWidget {
  final String course;
  final int semester;

  const PyqsScreen({
    super.key,
    required this.course,
    required this.semester,
  });

  @override
  State<PyqsScreen> createState() => _PyqsScreenState();
}

class _PyqsScreenState extends State<PyqsScreen> {
  final _search = TextEditingController();
  final _repo = SubjectsRepository();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final q = normalizeSubjectKey(_search.text);
    final user = context.watch<UserProvider>().user;
    final isFaculty = user?.isFaculty ?? false;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'PYQs',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 22,
            color: cs.onSurface,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: cs.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (isFaculty)
            IconButton(
              tooltip: 'Upload PYQ Paper',
              icon: const Icon(Icons.upload_file_rounded, color: Color(0xFFD97706)),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FacultyUploadScreen(
                      initialType: FacultyUploadType.pyq,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      floatingActionButton: isFaculty
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FacultyUploadScreen(
                      initialType: FacultyUploadType.pyq,
                    ),
                  ),
                );
              },
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.cloud_upload_rounded),
              label: Text(
                'Upload PYQ Paper',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              '${widget.course} · Semester ${widget.semester}',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: cs.onSurface.withOpacity(0.58),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
              decoration: InputDecoration(
                hintText: 'Search subjects...',
                hintStyle: GoogleFonts.outfit(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface.withOpacity(0.45),
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: cs.onSurface.withOpacity(0.55),
                ),
                filled: true,
                fillColor: cs.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<SubjectItem>>(
              stream: _repo.watchSubjectItems(widget.course, widget.semester),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load subjects.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cs.onSurface.withOpacity(0.85)),
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const _SubjectShimmer();
                }
                var list = snapshot.data!;
                if (q.isNotEmpty) {
                  list = list
                      .where((s) => normalizeSubjectKey(s.name).contains(q))
                      .toList();
                }
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        q.isEmpty
                            ? 'No subjects for ${widget.course} · Sem ${widget.semester}.'
                            : 'No subjects match your search.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: cs.onSurface.withOpacity(0.65),
                        ),
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final item = list[i];
                    return _PyqSubjectCard(
                      item: item,
                      course: widget.course,
                      semester: widget.semester,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PyqsSubjectScreen(
                              course: widget.course,
                              semester: widget.semester,
                              subject: item,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class PyqsSubjectScreen extends StatefulWidget {
  final String course;
  final int semester;
  final SubjectItem subject;

  const PyqsSubjectScreen({
    super.key,
    required this.course,
    required this.semester,
    required this.subject,
  });

  @override
  State<PyqsSubjectScreen> createState() => _PyqsSubjectScreenState();
}

class _PyqsSubjectScreenState extends State<PyqsSubjectScreen> {
  final PyqPredictorService _predictor = PyqPredictorService();
  late SubjectExamForecast _forecast;
  int _activeTab = 0; // 0: AI Exam Predictor, 1: Question Papers
  bool _isLiveAnalyzing = false;
  bool _hasCustomGeminiForecast = false;
  int _lastAnalyzedPaperCount = -1;

  @override
  void initState() {
    super.initState();
    _forecast = _predictor.getSubjectForecast(
      subjectName: widget.subject.name,
      course: widget.course,
      semester: widget.semester,
      availablePaperCount: 0,
    );
  }

  Future<void> _runLiveGeminiAnalysis() async {
    if (_isLiveAnalyzing) return;
    AppHaptics.medium(context);
    setState(() => _isLiveAnalyzing = true);
    try {
      final updated = await _predictor.runLiveGeminiAnalysis(
        subjectName: widget.subject.name,
        course: widget.course,
        semester: widget.semester,
      );
      if (mounted) {
        if (updated != null) {
          setState(() {
            _hasCustomGeminiForecast = true;
            _forecast = updated;
          });
          AppHaptics.heavy(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✨ Gemini Live Analysis complete! Updated exam probabilities.',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              ),
              backgroundColor: const Color(0xFF10B981),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Showing verified university curriculum blueprint forecast.',
                style: GoogleFonts.outfit(),
              ),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLiveAnalyzing = false);
    }
  }

  void _showModelAnswerSheet(BuildContext context, PredictedQuestion q) {
    AppHaptics.light(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.50,
          maxChildSize: 0.94,
          expand: false,
          builder: (_, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: cs.outline.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Probability & Marks Bar
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Text(
                          '${q.probabilityPercent}% PROBABILITY',
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF059669),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Text(
                          '${q.marks} MARKS SECTION',
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2563EB),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        q.unit,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface.withOpacity(0.55),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Question Title
                  Text(
                    q.question,
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 10),
                  Text(
                    _lastAnalyzedPaperCount <= 0
                        ? '📌 University Blueprint: High-Yield Topic'
                        : '🔥 ${q.frequencyText}',
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFD97706),
                    ),
                  ),

                  const Divider(height: 28),

                  // Diagram / Formula Hint if present
                  if (q.formulaOrDiagramHint != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.draw_outlined, size: 20, color: Color(0xFFD97706)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mandatory Diagram / Formula in Answer',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF92400E),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  q.formulaOrDiagramHint!,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: const Color(0xFF78350F),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Key Answer Steps
                  Text(
                    'Key Model Points to Secure Full Marks:',
                    style: GoogleFonts.outfit(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ...q.keyPoints.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final pt = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF2563EB).withOpacity(0.12),
                            ),
                            child: Center(
                              child: Text(
                                '$idx',
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF2563EB),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              pt,
                              style: GoogleFonts.outfit(
                                fontSize: 13.5,
                                color: cs.onSurface.withOpacity(0.85),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: Text(
                        'Got it, add to Revision Plan',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14),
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

  bool _matchesSubject(Map<String, dynamic> data) {
    final subjKey = normalizeSubjectKey(widget.subject.name);
    final subjectId = (data['subjectId'] ?? '').toString().trim();
    if (subjectId.isNotEmpty && subjectId == widget.subject.id) return true;

    final subjectName = normalizeSubjectKey(
      (data['subjectName'] ?? data['subject'] ?? '').toString(),
    );
    return subjectName.isNotEmpty && subjectName == subjKey;
  }

  List<_PyqItem> _fromNotes(QuerySnapshot<Map<String, dynamic>> snap) {
    return snap.docs
        .map((d) => NoteDoc.fromMap(d.id, d.data()))
        .where((n) => n.isVisibleToStudents)
        .where((n) => n.semester == widget.semester)
        .where((n) => n.category.trim().toLowerCase() == 'pyq')
        .where((n) {
          if (!widget.subject.id.startsWith('local_') && n.subjectId.isNotEmpty) {
            return n.subjectId == widget.subject.id;
          }
          return normalizeSubjectKey(n.subject) == normalizeSubjectKey(widget.subject.name);
        })
        .map(
          (n) => _PyqItem(
            id: n.id,
            title: n.title,
            subtitle: n.unit.isNotEmpty ? 'Unit ${n.unit}' : null,
            note: n,
          ),
        )
        .toList();
  }

  List<_PyqItem> _fromPyqsCollection(QuerySnapshot<Map<String, dynamic>> snap) {
    return snap.docs
        .where((d) {
          final data = d.data();
          final semRaw = data['semester'];
          final sem = semRaw is int ? semRaw : int.tryParse('$semRaw');
          return sem == widget.semester && _matchesSubject(data);
        })
        .map((d) {
          final m = d.data();
          final title = (m['title'] ?? m['fileName'] ?? 'Untitled PYQ').toString().trim();
          final url = (m['pdfUrl'] ?? m['fileUrl'] ?? '').toString().trim();
          final unit = (m['unit'] ?? '').toString().trim();
          return _PyqItem(
            id: 'pyq_${d.id}',
            title: title.isEmpty ? 'Untitled PYQ' : title,
            subtitle: unit.isNotEmpty ? 'Unit $unit' : null,
            note: NoteDoc(
              id: d.id,
              title: title,
              subject: widget.subject.name,
              subjectId: widget.subject.id,
              unit: unit,
              category: 'pyq',
              course: widget.course,
              semester: widget.semester,
              uploaderUid: (m['uploaderUid'] ?? '') as String,
              uploaderName: (m['uploaderName'] ?? '') as String,
              pdfUrl: url,
              supabaseUrl: m['supabaseUrl'] as String?,
              createdAt: m['createdAt'] is Timestamp
                  ? (m['createdAt'] as Timestamp).toDate()
                  : DateTime.fromMillisecondsSinceEpoch(0),
              status: m['status'] as String?,
            ),
          );
        })
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final user = context.watch<UserProvider>().user;
    final isFaculty = user?.isFaculty ?? false;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.subject.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: cs.onSurface,
              ),
            ),
            Text(
              '${widget.course} • Sem ${widget.semester} • AI Exam Radar',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w500,
                fontSize: 12,
                color: cs.onSurface.withOpacity(0.55),
              ),
            ),
          ],
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: cs.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: isFaculty
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FacultyUploadScreen(
                      initialType: FacultyUploadType.pyq,
                    ),
                  ),
                );
              },
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.cloud_upload_rounded),
              label: Text(
                'Upload PYQ Paper',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: FutureBuilder<List<NoteDoc>>(
        future: SupabaseStorageService.listPyqsFromStorage(
          course: widget.course,
          semester: widget.semester,
          subject: widget.subject.name,
        ),
        builder: (context, storageSnap) {
          final storageItems = storageSnap.data ?? [];

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('notes')
                .where('course', isEqualTo: widget.course)
                .where('semester', isEqualTo: widget.semester)
                .snapshots(),
            builder: (context, notesSnap) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('pyqs')
                    .where('course', isEqualTo: widget.course)
                    .snapshots(),
                builder: (context, pyqsSnap) {
                  final items = <_PyqItem>[];
                  if (notesSnap.hasData) {
                    items.addAll(_fromNotes(notesSnap.data!));
                  }
                  if (pyqsSnap.hasData) {
                    items.addAll(_fromPyqsCollection(pyqsSnap.data!));
                  }

                  // Seamlessly merge any paper found in Supabase Storage
                  final existingUrls = items.map((e) => e.note.pdfUrl.trim()).toSet();
                  for (final sNote in storageItems) {
                    if (!existingUrls.contains(sNote.pdfUrl.trim())) {
                      items.add(_PyqItem(
                        id: sNote.id,
                        title: sNote.title,
                        subtitle: 'Scanned Paper',
                        note: sNote,
                      ));
                      existingUrls.add(sNote.pdfUrl.trim());
                    }
                  }

                  items.sort((a, b) => b.note.createdAt.compareTo(a.note.createdAt));
                  final paperCount = items.length;

              if (!_hasCustomGeminiForecast && _lastAnalyzedPaperCount != paperCount) {
                _forecast = _predictor.getSubjectForecast(
                  subjectName: widget.subject.name,
                  course: widget.course,
                  semester: widget.semester,
                  availablePaperCount: paperCount,
                );
                _lastAnalyzedPaperCount = paperCount;
              }

              return Column(
                children: [
                  // Segmented Tabs: [Question Papers] vs [AI Exam Predictor]
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cs.outline.withOpacity(0.08)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                if (_activeTab != 0) {
                                  AppHaptics.light(context);
                                  setState(() => _activeTab = 0);
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                decoration: BoxDecoration(
                                  color: _activeTab == 0
                                      ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: _activeTab == 0
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.06),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.description_outlined,
                                      size: 16,
                                      color: _activeTab == 0
                                          ? const Color(0xFF2563EB)
                                          : cs.onSurface.withOpacity(0.6),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      paperCount > 0 ? 'Papers ($paperCount)' : 'Question Papers',
                                      style: GoogleFonts.outfit(
                                        fontSize: 13,
                                        fontWeight: _activeTab == 0 ? FontWeight.w700 : FontWeight.w500,
                                        color: _activeTab == 0
                                            ? const Color(0xFF2563EB)
                                            : cs.onSurface.withOpacity(0.65),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                if (_activeTab != 1) {
                                  AppHaptics.light(context);
                                  setState(() => _activeTab = 1);
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                decoration: BoxDecoration(
                                  color: _activeTab == 1
                                      ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: _activeTab == 1
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.06),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 16,
                                      color: _activeTab == 1
                                          ? const Color(0xFF2563EB)
                                          : cs.onSurface.withOpacity(0.6),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'AI Exam Predictor',
                                      style: GoogleFonts.outfit(
                                        fontSize: 13,
                                        fontWeight: _activeTab == 1 ? FontWeight.w700 : FontWeight.w500,
                                        color: _activeTab == 1
                                            ? const Color(0xFF2563EB)
                                            : cs.onSurface.withOpacity(0.65),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Tab Content Area
                  Expanded(
                    child: _activeTab == 0
                        ? _buildQuestionPapersView(theme, cs, items)
                        : _buildAiPredictorView(theme, cs, isDark, paperCount),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  ),
);
  }

  /// View A: AI Exam Predictor (Weightage & Probability Score)
  Widget _buildAiPredictorView(
    ThemeData theme,
    ColorScheme cs,
    bool isDark,
    int paperCount,
  ) {
    if (paperCount == 0) {
      return _buildNoDataPredictorView(theme, cs, isDark);
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        // 1. Hero Predictive Radar Card (Spacious, Airy, Elegant)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                  : [Colors.white, const Color(0xFFF8FAFC)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withOpacity(0.3)
                    : const Color(0xFF64748B).withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top status row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF064E3B).withOpacity(0.4) : const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.insights_rounded,
                          size: 13,
                          color: Color(0xFF047857),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'AI EXAM RADAR ($paperCount PAPERS)',
                          style: GoogleFonts.outfit(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: const Color(0xFF047857),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: Text(
                      '${_forecast.overallConfidence}% Pattern Confidence',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Title
              Text(
                'Predicted Exam Radar',
                style: GoogleFonts.outfit(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                  letterSpacing: -0.3,
                ),
              ),

              const SizedBox(height: 8),

              // Summary
              Text(
                'Pattern analysis derived from $paperCount uploaded question paper(s) for ${widget.subject.name}.',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: cs.onSurface.withOpacity(0.72),
                  height: 1.45,
                ),
              ),

              const SizedBox(height: 16),

              // Data Source Transparency Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF064E3B).withOpacity(0.25) : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      size: 18,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Verified Empirical Calibration: Analysis computed directly from $paperCount uploaded question paper(s) in database.',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 2 Spacious Metric Cards
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.description_outlined, size: 14, color: Color(0xFF2563EB)),
                              const SizedBox(width: 6),
                              Text(
                                'Source Papers',
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurface.withOpacity(0.55),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$paperCount Analyzed',
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.auto_awesome_rounded, size: 14, color: Color(0xFF10B981)),
                              const SizedBox(width: 6),
                              Text(
                                'High-Yield',
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurface.withOpacity(0.55),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_forecast.predictedQuestions.length} Questions',
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Re-Analyze Button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _isLiveAnalyzing ? null : _runLiveGeminiAnalysis,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: _isLiveAnalyzing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.bolt_rounded, size: 18, color: Color(0xFFFDE047)),
                  label: Text(
                    _isLiveAnalyzing
                        ? 'Gemini is evaluating paper patterns...'
                        : '✨ Re-Analyze Papers with Gemini AI',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // 2. Topic & Unit Weightage Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Topic Weightage Breakdown',
              style: GoogleFonts.outfit(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
            ),
            Text(
              '$paperCount Papers Pattern',
              style: GoogleFonts.outfit(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: cs.onSurface.withOpacity(0.55),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.outline.withOpacity(0.12)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: _forecast.topicWeightages.map((tw) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            tw.unit,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF2563EB),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tw.topicName,
                            style: GoogleFonts.outfit(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          '${tw.weightagePercentage}%',
                          style: GoogleFonts.outfit(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: tw.weightagePercentage >= 25
                                ? const Color(0xFF10B981)
                                : const Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: tw.weightagePercentage / 100.0,
                        minHeight: 7,
                        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        color: tw.weightagePercentage >= 25
                            ? const Color(0xFF10B981)
                            : const Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 26),

        // 3. Predicted High-Yield Questions Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'High-Probability Questions',
              style: GoogleFonts.outfit(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Text(
                '80%+ Likelihood',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF059669),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        ..._forecast.predictedQuestions.map((q) {
          final isVeryHigh = q.probabilityPercent >= 90;
          final probColor = isVeryHigh
              ? const Color(0xFF10B981)
              : (q.probabilityPercent >= 82 ? const Color(0xFF2563EB) : const Color(0xFFD97706));
          final probBg = isVeryHigh
              ? const Color(0xFFECFDF5)
              : (q.probabilityPercent >= 82 ? const Color(0xFFEFF6FF) : const Color(0xFFFFFBEB));

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isVeryHigh ? const Color(0xFF93C5FD) : cs.outline.withOpacity(0.12),
                width: isVeryHigh ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tag Header Row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: probBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${q.probabilityPercent}% CHANCE',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: probColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${q.marks} Marks',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        q.unit,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface.withOpacity(0.65),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Question Title
                Text(
                  q.question,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),

                // Repetition Indicator
                Row(
                  children: [
                    const Icon(
                      Icons.repeat_rounded,
                      size: 15,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      q.frequencyText,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Action: Model Answer
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton.icon(
                    onPressed: () => _showModelAnswerSheet(context, q),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB).withOpacity(0.08),
                      foregroundColor: const Color(0xFF2563EB),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.lightbulb_outline_rounded, size: 17),
                    label: Text(
                      'View Model Answer & Key Points',
                      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  /// Empty / Waiting state when 0 PYQ papers have been uploaded
  Widget _buildNoDataPredictorView(
    ThemeData theme,
    ColorScheme cs,
    bool isDark,
  ) {
    final user = context.watch<UserProvider>().user;
    final isFaculty = user?.isFaculty ?? false;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // 1. Status Empty Hero Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cs.outline.withOpacity(0.12)),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 32,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'No PYQ Papers Uploaded Yet',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'AI Exam Prediction activates only when past year examination papers are uploaded for ${widget.subject.name}. We analyze actual paper frequency rather than showing speculative data.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: cs.onSurface.withOpacity(0.65),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              if (isFaculty)
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const FacultyUploadScreen(
                          initialType: FacultyUploadType.pyq,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                  label: Text(
                    'Upload PYQ Paper',
                    style: GoogleFonts.outfit(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: () {
                    AppHaptics.light(context);
                    setState(() => _activeTab = 0);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2563EB),
                    side: const BorderSide(color: Color(0xFF93C5FD)),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: Text(
                    'View Question Papers Tab',
                    style: GoogleFonts.outfit(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // 2. "How AI Prediction Works" Pipeline Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.outline.withOpacity(0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.insights_rounded, size: 18, color: Color(0xFF2563EB)),
                  const SizedBox(width: 8),
                  Text(
                    'How AI Exam Prediction Works',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildHowItWorksStep(
                stepNumber: '1',
                title: 'Upload Scanned Papers',
                desc: 'Faculty or students upload past semester examination paper PDFs.',
                cs: cs,
              ),
              const SizedBox(height: 14),
              _buildHowItWorksStep(
                stepNumber: '2',
                title: 'AI Pattern & Frequency Extraction',
                desc: 'Gemini AI extracts questions, section distributions, and counts topic repetition.',
                cs: cs,
              ),
              const SizedBox(height: 14),
              _buildHowItWorksStep(
                stepNumber: '3',
                title: 'Exam Probability Radar Generated',
                desc: 'Calculates unit topic weightages and high-probability predicted questions with model answers.',
                cs: cs,
                isLast: true,
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // 3. Real-Data Integrity Assurance
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.outline.withOpacity(0.08)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFF10B981)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Real-Data Guarantee: ClassDeck only predicts exam patterns when verified papers exist for your specific subject.',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: cs.onSurface.withOpacity(0.65),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHowItWorksStep({
    required String stepNumber,
    required String title,
    required String desc,
    required ColorScheme cs,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB).withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              stepNumber,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF2563EB),
              ),
            ),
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
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: cs.onSurface.withOpacity(0.6),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// View B: Raw Question Papers (PDFs from Firestore)
  Widget _buildQuestionPapersView(
    ThemeData theme,
    ColorScheme cs,
    List<_PyqItem> items,
  ) {
    if (items.isEmpty) {
      final user = context.watch<UserProvider>().user;
      final isFaculty = user?.isFaculty ?? false;

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFD97706).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.quiz_outlined,
                  size: 32,
                  color: Color(0xFFD97706),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'No Question Papers Yet',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Past year examination papers have not been uploaded for ${widget.subject.name} yet.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  color: cs.onSurface.withOpacity(0.6),
                  height: 1.4,
                ),
              ),
              if (isFaculty) ...[
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const FacultyUploadScreen(
                          initialType: FacultyUploadType.pyq,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD97706),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                  label: Text(
                    'Upload PYQ Paper',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final item = items[i];
        final hasUrl = NoteDownloadHelper.effectiveUrl(item.note).isNotEmpty;
        return Material(
          color: cs.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: hasUrl
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => NotePdfScreen(
                          note: item.note,
                          autoDownload: true,
                        ),
                      ),
                    );
                  }
                : null,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cs.outline.withOpacity(0.12)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFB8C00).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.quiz_outlined,
                      color: Color(0xFFFB8C00),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (item.subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurface.withOpacity(0.62),
                            ),
                          ),
                        ],
                        if (hasUrl) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Tap to open PDF',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: ThemeProvider.brandPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (hasUrl)
                    Icon(
                      Icons.chevron_right_rounded,
                      color: cs.onSurface.withOpacity(0.35),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PyqItem {
  final String id;
  final String title;
  final String? subtitle;
  final NoteDoc note;

  _PyqItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.note,
  });
}

class _PyqSubjectCard extends StatelessWidget {
  final SubjectItem item;
  final String course;
  final int semester;
  final VoidCallback onTap;

  const _PyqSubjectCard({
    required this.item,
    required this.course,
    required this.semester,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final subline = '$course · Semester $semester';

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () {
          AppHaptics.selection(context);
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withOpacity(0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: cs.outline.withOpacity(0.12)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFD97706).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.quiz_outlined,
                  color: Color(0xFFD97706),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        fontSize: 16.5,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subline,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w500,
                        fontSize: 12.5,
                        color: cs.onSurface.withOpacity(0.55),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: cs.onSurface.withOpacity(0.35),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubjectShimmer extends StatelessWidget {
  const _SubjectShimmer();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = cs.surfaceContainerHighest;
    final hi = Color.lerp(cs.surface, cs.surfaceContainerHighest, 0.65)!;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 8,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) {
        return Shimmer.fromColors(
          baseColor: base,
          highlightColor: hi,
          child: Container(
            height: 88,
            decoration: BoxDecoration(
              color: base,
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        );
      },
    );
  }
}
