import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/note_doc.dart';
import '../providers/user_provider.dart';
import 'faculty/faculty_upload_screen.dart';
import 'note_pdf_screen.dart';
import '../services/supabase_storage_service.dart';

class SyllabusScreen extends StatelessWidget {
  final String course;
  final int semester;

  const SyllabusScreen({
    super.key,
    required this.course,
    required this.semester,
  });

  void _openSyllabusPdf(BuildContext context, Map<String, dynamic> data, String docId) {
    final fileUrl = (data['pdfUrl'] ?? data['fileUrl'] ?? data['supabaseUrl'] ?? '').toString().trim();
    if (fileUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No PDF URL found for this syllabus.')),
      );
      return;
    }
    final subject = (data['subjectName'] ?? data['subject'] ?? '').toString().trim();
    final fileName = (data['fileName'] ?? '').toString().trim();
    final displayTitle = subject.isNotEmpty ? '$subject - Syllabus' : (fileName.isNotEmpty ? fileName : 'Syllabus');

    final note = NoteDoc(
      id: docId,
      title: displayTitle,
      subject: subject.isEmpty ? 'Syllabus' : subject,
      subjectId: (data['subjectId'] ?? '').toString(),
      unit: '0',
      category: 'syllabus',
      course: course,
      semester: semester,
      uploaderUid: (data['createdBy'] ?? data['uploaderUid'] ?? '').toString(),
      uploaderName: (data['uploaderName'] ?? (data['authorType'] == 'faculty' ? 'Faculty' : 'Admin')).toString(),
      pdfUrl: fileUrl,
      supabaseUrl: fileUrl,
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

  void _deleteSyllabus(BuildContext context, String docId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Syllabus', style: GoogleFonts.outfit(fontWeight: FontWeight.w800)),
        content: Text(
          'Are you sure you want to delete "$title"?',
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final docSnap = await FirebaseFirestore.instance.collection('syllabus').doc(docId).get();
        if (docSnap.exists) {
          final data = docSnap.data() ?? {};
          final storagePath = (data['storagePath'] ?? '').toString();
          final fileUrl = (data['pdfUrl'] ?? data['fileUrl'] ?? '').toString();
          if (storagePath.isNotEmpty || fileUrl.isNotEmpty) {
            await SupabaseStorageService.deleteFile(
              storagePath: storagePath,
              publicUrl: fileUrl,
            );
          }
        }
        await FirebaseFirestore.instance.collection('syllabus').doc(docId).delete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Syllabus deleted successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final user = context.watch<UserProvider>().user;
    final isFaculty = user?.isFaculty ?? false;
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF8FAFD),
      appBar: AppBar(
        title: Text(
          'Syllabus',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: cs.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (isFaculty)
            IconButton(
              tooltip: 'Upload Syllabus PDF',
              icon: const Icon(Icons.upload_file_rounded, color: Color(0xFF059669)),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FacultyUploadScreen(
                      initialType: FacultyUploadType.syllabus,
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
                      initialType: FacultyUploadType.syllabus,
                    ),
                  ),
                );
              },
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(
                'Upload Syllabus',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('syllabus')
            .where('course', isEqualTo: course)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load syllabus.\n${snap.error}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(),
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }

          final docs = snap.data!.docs
              .where((d) => d.data()['semester'] == semester)
              .toList()
            ..sort((a, b) {
              final aRaw = a.data()['createdAt'];
              final bRaw = b.data()['createdAt'];
              if (aRaw is! Timestamp && bRaw is! Timestamp) return 0;
              if (aRaw is! Timestamp) return 1;
              if (bRaw is! Timestamp) return -1;
              return bRaw.compareTo(aRaw);
            });

          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: Color(0xFF059669),
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No Syllabus Uploaded Yet',
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'No syllabus items found for $course · Semester $semester.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    if (isFaculty) ...[
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const FacultyUploadScreen(
                                initialType: FacultyUploadType.syllabus,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: Text(
                          'Upload Syllabus PDF',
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final m = docs[i].data();
              final docId = docs[i].id;
              final subject = (m['subjectName'] ?? '').toString().trim();
              final fileName = (m['fileName'] ?? '').toString().trim();
              final fileUrl =
                  (m['pdfUrl'] ?? m['fileUrl'] ?? m['supabaseUrl'] ?? '').toString().trim();
              final hasUrl = fileUrl.isNotEmpty;
              final creatorUid = (m['createdBy'] ?? m['uploaderUid'] ?? '').toString();
              final canDelete = isFaculty && (creatorUid == currentUid || user?.isAdmin == true);

              return Container(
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
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: hasUrl ? () => _openSyllabusPdf(context, m, docId) : null,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF059669).withValues(alpha: 0.2)
                                      : const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.menu_book_rounded,
                                  color: Color(0xFF059669),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      subject.isEmpty ? 'Syllabus' : subject,
                                      style: GoogleFonts.outfit(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                    ),
                                    if (fileName.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        fileName,
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          color: const Color(0xFF64748B),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (canDelete)
                                IconButton(
                                  tooltip: 'Delete Syllabus',
                                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFEF4444)),
                                  onPressed: () => _deleteSyllabus(context, docId, subject.isNotEmpty ? subject : fileName),
                                ),
                            ],
                          ),
                          if (hasUrl) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () => _openSyllabusPdf(context, m, docId),
                                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                                label: Text(
                                  'View Syllabus PDF',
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
}
