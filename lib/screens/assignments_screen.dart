import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/note_doc.dart';
import '../providers/theme_provider.dart';
import '../services/assignment_cleanup_service.dart';
import 'note_pdf_screen.dart';

class AssignmentsScreen extends StatelessWidget {
  final String course;
  final int semester;

  const AssignmentsScreen({
    super.key,
    required this.course,
    required this.semester,
  });

  void _openAssignmentPdf(BuildContext context, Map<String, dynamic> data, String docId) {
    final pdfUrl = (data['pdfUrl'] ?? data['fileUrl'] ?? data['supabaseUrl'] ?? '').toString().trim();
    if (pdfUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No PDF attached to this assignment.')),
      );
      return;
    }
    final title = (data['title'] ?? '').toString().trim();
    final subject = (data['subjectName'] ?? data['subject'] ?? '').toString().trim();
    final note = NoteDoc(
      id: docId,
      title: title.isEmpty ? 'Assignment' : title,
      subject: subject,
      subjectId: (data['subjectId'] ?? '').toString(),
      unit: '0',
      category: 'assignment',
      course: course,
      semester: semester,
      uploaderUid: (data['createdBy'] ?? data['uploaderUid'] ?? '').toString(),
      uploaderName: (data['uploaderName'] ?? (data['authorType'] == 'faculty' ? 'Faculty' : 'Admin')).toString(),
      pdfUrl: pdfUrl,
      supabaseUrl: pdfUrl,
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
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
    AssignmentCleanupService.cleanupExpiredAssignments();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Assignments',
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
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('assignments')
            .where('course', isEqualTo: course)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load assignments.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(color: cs.onSurface.withValues(alpha: 0.8)),
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: ThemeProvider.brandPrimary,
              ),
            );
          }

          final now = DateTime.now();
          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data();
            final semRaw = data['semester'];
            final sem = semRaw is int ? semRaw : int.tryParse('$semRaw');
            if (sem != semester) return false;

            final deadlineRaw = data['deadlineAt'] ?? data['deadline'];
            if (deadlineRaw is Timestamp) {
              return deadlineRaw.toDate().isAfter(now);
            }
            return true;
          }).toList()
            ..sort((a, b) {
              final aDeadline = a.data()['deadlineAt'] ?? a.data()['deadline'];
              final bDeadline = b.data()['deadlineAt'] ?? b.data()['deadline'];
              if (aDeadline is! Timestamp && bDeadline is! Timestamp) return 0;
              if (aDeadline is! Timestamp) return 1;
              if (bDeadline is! Timestamp) return -1;
              return (aDeadline as Timestamp).compareTo(bDeadline as Timestamp);
            });

          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 48,
                      color: cs.onSurface.withValues(alpha: 0.35),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No active assignments',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$course · Semester $semester',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: cs.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final docId = docs[index].id;
              final title = (data['title'] ?? '').toString().trim();
              final subject = (data['subjectName'] ?? data['subject'] ?? '')
                  .toString()
                  .trim();
              final description = (data['description'] ?? '').toString().trim();
              final deadlineRaw = data['deadlineAt'] ?? data['deadline'];
              final deadline = deadlineRaw is Timestamp ? deadlineRaw.toDate() : null;
              final isPastDue = deadline != null && deadline.isBefore(now);
              final hasAttachment = ((data['pdfUrl'] ?? data['fileUrl'] ?? data['supabaseUrl'] ?? '')
                      .toString()
                      .trim())
                  .isNotEmpty;

              return Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: hasAttachment ? () => _openAssignmentPdf(context, data, docId) : null,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  title.isEmpty ? 'Untitled Assignment' : title,
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                    color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                                  ),
                                ),
                              ),
                              if (hasAttachment)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: ThemeProvider.brandPrimary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'PDF',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: ThemeProvider.brandPrimary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (subject.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              subject,
                              style: GoogleFonts.outfit(
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              description,
                              style: GoogleFonts.outfit(
                                color: cs.onSurface.withValues(alpha: 0.72),
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                          ],
                          if (deadline != null) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 15,
                                  color: isPastDue ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  isPastDue
                                      ? 'Due passed: ${_formatDate(deadline)}'
                                      : 'Deadline: ${_formatDate(deadline)}',
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: isPastDue ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (hasAttachment) ...[
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.tonalIcon(
                                onPressed: () => _openAssignmentPdf(context, data, docId),
                                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                                label: Text(
                                  'Open PDF Assignment',
                                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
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
    );
  }

  static String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $hh:$mm';
  }
}
