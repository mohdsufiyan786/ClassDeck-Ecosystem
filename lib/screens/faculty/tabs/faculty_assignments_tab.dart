import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/noteverse_theme.dart';
import '../../../models/note_doc.dart';
import '../../../providers/faculty_prefs_provider.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/cd_empty_state.dart';
import '../../note_pdf_screen.dart';
import '../faculty_upload_screen.dart';
import '../../../services/supabase_storage_service.dart';
import '../../../services/assignment_cleanup_service.dart';

class FacultyAssignmentsTab extends StatefulWidget {
  final VoidCallback? onBack;

  const FacultyAssignmentsTab({super.key, this.onBack});

  @override
  State<FacultyAssignmentsTab> createState() => _FacultyAssignmentsTabState();
}

class _FacultyAssignmentsTabState extends State<FacultyAssignmentsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    AssignmentCleanupService.cleanupExpiredAssignments();
  }

  String _fmt(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    return '$d/$m/$y';
  }

  void _openPdf(String docId, Map<String, dynamic> data) {
    final pdfUrl =
        ((data['pdfUrl'] ?? data['fileUrl'] ?? data['supabaseUrl']) ?? '')
            .toString()
            .trim();
    if (pdfUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No PDF attached to this assignment.')),
      );
      return;
    }
    final note = NoteDoc.fromMap(docId, {
      ...data,
      'title': (data['title'] ?? 'Assignment').toString(),
      'subject': (data['subjectName'] ?? data['subject'] ?? '').toString(),
      'pdfUrl': pdfUrl,
    });
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotePdfScreen(note: note),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final user = context.watch<UserProvider>().user;
    final facultyPrefs = context.watch<FacultyPrefsProvider>();
    final selectedCourse = facultyPrefs.selectedCourse;
    final semester = facultyPrefs.selectedSemester;
    final profileCourse = (user?.course ?? '').trim();
    final activeCourse =
        profileCourse.isNotEmpty ? profileCourse : selectedCourse;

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
                  Text(
                    'Assignments',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const FacultyUploadScreen(
                            initialType: FacultyUploadType.assignment,
                          ),
                        ),
                      );
                    },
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
                      'New Assignment',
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: activeCourse,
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
                            child: Text('Sem ${i + 1}',
                                style: GoogleFonts.outfit())),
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
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('assignments')
                    .where('course', isEqualTo: activeCourse)
                    .where('semester', isEqualTo: semester)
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
                  final now = DateTime.now();
                  final docs = (snap.data?.docs ?? []).where((d) {
                    final data = d.data();
                    final sem = data['semester'];
                    if (sem != semester) return false;
                    final deadline = data['deadlineAt'] ?? data['deadline'];
                    if (deadline is! Timestamp) return true;
                    return deadline.toDate().isAfter(now);
                  }).toList()
                    ..sort((a, b) {
                      final aRaw =
                          a.data()['deadlineAt'] ?? a.data()['deadline'];
                      final bRaw =
                          b.data()['deadlineAt'] ?? b.data()['deadline'];
                      if (aRaw is! Timestamp && bRaw is! Timestamp) return 0;
                      if (aRaw is! Timestamp) return 1;
                      if (bRaw is! Timestamp) return -1;
                      return aRaw.compareTo(bRaw);
                    });

                  if (docs.isEmpty) {
                    return CdEmptyState(
                      icon: Icons.assignment_turned_in_rounded,
                      iconColor: const Color(0xFF0284C7),
                      title: 'No Active Assignments',
                      subtitle:
                          'No pending assignments for $activeCourse Sem $semester.\nTap "New Assignment" above to create one.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final d = docs[i];
                      final m = d.data();
                      final title = (m['title'] ?? 'Assignment').toString();
                      final subject =
                          (m['subjectName'] ?? m['subject'] ?? '').toString();
                      final deadlineRaw = m['deadlineAt'] ?? m['deadline'];
                      final deadline = deadlineRaw is Timestamp
                          ? deadlineRaw.toDate()
                          : null;
                      final hasPdf = ((m['pdfUrl'] ??
                                  m['fileUrl'] ??
                                  m['supabaseUrl']) ??
                              '')
                          .toString()
                          .trim()
                          .isNotEmpty;

                      return Container(
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark
                                ? const Color(0x22FFFFFF)
                                : const Color(0x140F172A),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: isDark ? 0.2 : 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: hasPdf ? () => _openPdf(d.id, m) : null,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0284C7)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: const Icon(
                                      Icons.assignment_turned_in_rounded,
                                      color: Color(0xFF0284C7),
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          style: GoogleFonts.outfit(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        if (subject.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            subject,
                                            style: GoogleFonts.outfit(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: cs.onSurface
                                                  .withValues(alpha: 0.75),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Icon(Icons.timer_outlined,
                                                size: 13,
                                                color: NoteverseTheme.rose),
                                            const SizedBox(width: 4),
                                            Text(
                                              deadline != null
                                                  ? 'Due: ${_fmt(deadline)}'
                                                  : 'No deadline',
                                              style: GoogleFonts.outfit(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: NoteverseTheme.rose,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (hasPdf)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: NoteverseTheme.brandPrimary
                                                .withValues(alpha: 0.10),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'View PDF',
                                            style: GoogleFonts.outfit(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: NoteverseTheme.brandPrimary,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFEF4444)),
                                        tooltip: 'Delete Assignment',
                                        onPressed: () async {
                                          final ok = await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: Text('Delete Assignment', style: GoogleFonts.outfit(fontWeight: FontWeight.w800)),
                                              content: Text('Are you sure you want to remove "$title"?', style: GoogleFonts.outfit()),
                                              actions: [
                                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                                FilledButton(
                                                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
                                                  onPressed: () => Navigator.pop(ctx, true),
                                                  child: const Text('Delete'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (ok == true) {
                                            final data = d.data();
                                            final storagePath = (data['storagePath'] ?? '').toString();
                                            final fileUrl = (data['pdfUrl'] ?? data['fileUrl'] ?? '').toString();
                                            if (storagePath.isNotEmpty || fileUrl.isNotEmpty) {
                                              await SupabaseStorageService.deleteFile(
                                                storagePath: storagePath,
                                                publicUrl: fileUrl,
                                              );
                                            }
                                            await FirebaseFirestore.instance.collection('assignments').doc(d.id).delete();
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Assignment deleted')));
                                            }
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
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
      ),
    );
  }
}
