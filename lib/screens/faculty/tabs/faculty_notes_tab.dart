import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/noteverse_theme.dart';
import '../../../models/note_doc.dart';
import '../../../models/subject_item.dart';
import '../../../providers/user_provider.dart';
import '../../../services/subjects_repository.dart';
import '../../note_pdf_screen.dart';
import '../../../services/supabase_storage_service.dart';

class FacultyNotesTab extends StatefulWidget {
  const FacultyNotesTab({super.key, required this.onUploadTap});

  final VoidCallback onUploadTap;

  @override
  State<FacultyNotesTab> createState() => _FacultyNotesTabState();
}

class _FacultyNotesTabState extends State<FacultyNotesTab> {
  String? _selectedCourse;
  int _semester = 1;
  SubjectItem? _selectedSubject;

  Future<void> _deleteNote(String docId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Note',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w800)),
        content: Text(
          'Are you sure you want to remove this note? This action cannot be undone.',
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: NoteverseTheme.rose),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final docSnap = await FirebaseFirestore.instance.collection('notes').doc(docId).get();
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
      await FirebaseFirestore.instance.collection('notes').doc(docId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Note deleted')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete note: $e')));
      }
    }
  }

  void _openPdf(String docId, Map<String, dynamic> data) {
    final pdfUrl =
        ((data['pdfUrl'] ?? data['fileUrl'] ?? data['supabaseUrl']) ?? '')
            .toString()
            .trim();
    if (pdfUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No PDF attached to this note.')),
      );
      return;
    }
    final note = NoteDoc.fromMap(docId, {
      ...data,
      'title': (data['title'] ?? 'Note').toString(),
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
    final user = context.watch<UserProvider>().user;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final profileCourse = (user?.course ?? '').trim();
    final course = _selectedCourse ??
        (profileCourse.isNotEmpty ? profileCourse : AppConstants.courses.first);
    final college = (user?.college ?? '').trim().isNotEmpty
        ? user!.college.trim()
        : AppConstants.collegeName;

    final subjectsStream =
        SubjectsRepository().watchSubjectItems(course, _semester);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Notes Command',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Upload PDF',
            onPressed: widget.onUploadTap,
            icon: const Icon(Icons.upload_file_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: widget.onUploadTap,
        backgroundColor: NoteverseTheme.brandPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.note_add_rounded),
        label: Text(
          'Upload Note',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Executive Filter Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131D31) : cs.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color:
                    isDark ? const Color(0x2EFFFFFF) : const Color(0x180F172A),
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
                        color:
                            NoteverseTheme.brandPrimary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: NoteverseTheme.brandPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$course • Semester $_semester',
                            style: GoogleFonts.outfit(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (college.isNotEmpty)
                            Text(
                              college,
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: AppConstants.courses.contains(course)
                            ? course
                            : AppConstants.courses.first,
                        decoration: InputDecoration(
                          labelText: 'Course',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14)),
                          filled: true,
                          fillColor: isDark
                              ? const Color(0x0FFFFFFF)
                              : cs.surfaceContainerLowest,
                        ),
                        items: AppConstants.courses
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit()),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _selectedCourse = v;
                              _selectedSubject = null;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        value: _semester,
                        decoration: InputDecoration(
                          labelText: 'Semester',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14)),
                          filled: true,
                          fillColor: isDark
                              ? const Color(0x0FFFFFFF)
                              : cs.surfaceContainerLowest,
                        ),
                        items: List.generate(
                          8,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('Sem ${i + 1}',
                                style: GoogleFonts.outfit()),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _semester = v;
                              _selectedSubject = null;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                StreamBuilder<List<SubjectItem>>(
                  stream: subjectsStream,
                  builder: (context, snap) {
                    final subjects = snap.data ?? const <SubjectItem>[];
                    if (subjects.isEmpty) {
                      return DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Subject',
                          hintText: 'No subjects in Sem $_semester',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        items: const [],
                        onChanged: null,
                      );
                    }

                    final selected = (_selectedSubject != null &&
                            subjects.any((s) => s.id == _selectedSubject!.id))
                        ? subjects
                            .firstWhere((s) => s.id == _selectedSubject!.id)
                        : subjects.first;

                    if (_selectedSubject != selected) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && _selectedSubject != selected) {
                          setState(() => _selectedSubject = selected);
                        }
                      });
                    }

                    return DropdownButtonFormField<SubjectItem>(
                      isExpanded: true,
                      key: ValueKey(
                          'fac_notes_${course}_${_semester}_${subjects.length}_${selected.id}'),
                      value: selected,
                      decoration: InputDecoration(
                        labelText: 'Active Subject',
                        prefixIcon:
                            const Icon(Icons.menu_book_rounded, size: 20),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0x0FFFFFFF)
                            : cs.surfaceContainerLowest,
                      ),
                      items: subjects
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w600),
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedSubject = v);
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 2. Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Curated Notes Feed',
                style: GoogleFonts.outfit(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Sem $_semester',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3. Notes Stream
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('notes')
                .where('course', isEqualTo: course)
                .where('semester', isEqualTo: _semester)
                .snapshots(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.errorContainer.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text('Error loading notes: ${snap.error}',
                      style: GoogleFonts.outfit()),
                );
              }
              if (!snap.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              var docs = snap.data!.docs.where((d) {
                final m = d.data();
                final category =
                    (m['category'] ?? '').toString().toLowerCase().trim();
                if (category == 'assignment') return false;
                if (_selectedSubject != null) {
                  final subId = (m['subjectId'] ?? '').toString();
                  final subName = (m['subject'] ?? m['subjectName'] ?? '')
                      .toString()
                      .trim()
                      .toLowerCase();
                  if (subId.isNotEmpty && subId == _selectedSubject!.id) {
                    return true;
                  }
                  if (subName ==
                      _selectedSubject!.name.trim().toLowerCase()) {
                    return true;
                  }
                  return false;
                }
                return true;
              }).toList();

              // Fallback if empty with selected subject
              if (docs.isEmpty && _selectedSubject != null) {
                docs = snap.data!.docs.where((d) {
                  final m = d.data();
                  final category =
                      (m['category'] ?? '').toString().toLowerCase().trim();
                  return category != 'assignment';
                }).toList();
              }

              if (docs.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF131D31) : cs.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? const Color(0x2EFFFFFF)
                          : const Color(0x180F172A),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.description_outlined,
                          size: 48,
                          color: cs.primary.withValues(alpha: 0.6)),
                      const SizedBox(height: 12),
                      Text(
                        'No notes uploaded yet',
                        style: GoogleFonts.outfit(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Use the "Upload Note" button below to share materials with students.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: cs.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: docs.map((doc) {
                  final data = doc.data();
                  final title =
                      (data['title'] ?? 'Untitled Note').toString();
                  final subjectName =
                      (data['subject'] ?? data['subjectName'] ?? '')
                          .toString();
                  final unit = data['unit']?.toString() ?? '1';
                  final uploader =
                      (data['uploaderName'] ?? 'Faculty').toString();
                  final status =
                      (data['status'] ?? 'published').toString().toLowerCase();
                  final isPublished =
                      status == 'published' || status.isEmpty;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF131D31) : cs.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark
                            ? const Color(0x2EFFFFFF)
                            : const Color(0x180F172A),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.25 : 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _openPdf(doc.id, data),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: NoteverseTheme.brandPrimary
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Unit $unit',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: NoteverseTheme.brandPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: (isPublished
                                              ? NoteverseTheme.emerald
                                              : NoteverseTheme.brandAccent)
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isPublished
                                          ? 'Published'
                                          : 'Under Review',
                                      style: GoogleFonts.outfit(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isPublished
                                            ? NoteverseTheme.emerald
                                            : NoteverseTheme.brandAccent,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  PopupMenuButton<String>(
                                    icon: Icon(Icons.more_vert_rounded,
                                        size: 20,
                                        color: cs.onSurface
                                            .withValues(alpha: 0.6)),
                                    onSelected: (val) {
                                      if (val == 'view') {
                                        _openPdf(doc.id, data);
                                      }
                                      if (val == 'delete') {
                                        _deleteNote(doc.id);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      const PopupMenuItem(
                                          value: 'view',
                                          child: Text('View PDF')),
                                      const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete Note')),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                title,
                                style: GoogleFonts.outfit(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$subjectName • By $uploader',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  color: cs.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12)),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                    ),
                                    onPressed: () => _openPdf(doc.id, data),
                                    icon: const Icon(
                                        Icons.picture_as_pdf_rounded,
                                        size: 16),
                                    label: Text('Preview PDF',
                                        style: GoogleFonts.outfit(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
