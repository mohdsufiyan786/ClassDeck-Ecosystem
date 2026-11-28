import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../models/note_doc.dart';
import '../providers/theme_provider.dart';
import '../services/supabase_storage_service.dart';
import '../utils/note_download_helper.dart';
import '../utils/string_normalize.dart';
import 'note_pdf_screen.dart';

/// Step 3 — PDF list for subject + unit (Firestore `notes` & Supabase Storage).
class NotesFilesScreen extends StatelessWidget {
  final String course;
  final int semester;
  final String subjectId;
  final String subjectName;
  final int unit;

  const NotesFilesScreen({
    super.key,
    required this.course,
    required this.semester,
    required this.subjectId,
    required this.subjectName,
    required this.unit,
  });

  String get _unitStr => '$unit';

  Stream<QuerySnapshot<Map<String, dynamic>>> _stream() {
    final col = FirebaseFirestore.instance.collection('notes');
    return col
        .where('course', isEqualTo: course)
        .where('semester', isEqualTo: semester)
        .snapshots();
  }

  bool _categoryOk(NoteDoc n) {
    final c = n.category.trim().toLowerCase();
    return c.isEmpty || c == 'notes';
  }

  List<NoteDoc> _filterDocs(QuerySnapshot<Map<String, dynamic>> snap) {
    final subjKey = normalizeSubjectKey(subjectName);
    return snap.docs
        .map((d) => NoteDoc.fromMap(d.id, d.data()))
        .where((n) => n.isVisibleToStudents)
        .where(_categoryOk)
        .where((n) {
          final matchSubject = (!subjectId.startsWith('local_') && n.subjectId.isNotEmpty)
              ? (n.subjectId == subjectId || normalizeSubjectKey(n.subject) == subjKey)
              : (normalizeSubjectKey(n.subject) == subjKey);

          final u = normalizeUnitKey(n.unit);
          final matchUnit = n.unitAsInt == unit ||
              u == _unitStr ||
              u == 'unit $_unitStr' ||
              u == 'Unit $_unitStr';

          return matchSubject && matchUnit;
        })
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Unit $unit · PDFs',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: cs.onSurface,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: cs.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: FutureBuilder<List<NoteDoc>>(
        future: SupabaseStorageService.listNotesFromStorage(
          course: course,
          semester: semester,
          subject: subjectName,
          unit: unit,
        ),
        builder: (context, storageSnap) {
          final storageNotes = storageSnap.data ?? [];

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _stream(),
            builder: (context, snapshot) {
              if (snapshot.hasError && storageNotes.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('${snapshot.error}', textAlign: TextAlign.center),
                  ),
                );
              }
              if (!snapshot.hasData && storageSnap.connectionState == ConnectionState.waiting) {
                return _FilesShimmer();
              }

              final notes = <NoteDoc>[];
              if (snapshot.hasData) {
                notes.addAll(_filterDocs(snapshot.data!));
              }

              // Merge Supabase Storage discovered notes (deduplicate by URL)
              final existingUrls = notes.map((e) => e.pdfUrl.trim()).toSet();
              for (final sNote in storageNotes) {
                if (!existingUrls.contains(sNote.pdfUrl.trim())) {
                  notes.add(sNote);
                  existingUrls.add(sNote.pdfUrl.trim());
                }
              }
              notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));

              if (notes.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No PDFs for this unit yet.\n'
                      'Upload from the Upload tab or add to Supabase Storage.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: cs.onSurface.withOpacity(0.65),
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: notes.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final note = notes[i];
                  return _NoteFileCard(note: note);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _NoteFileCard extends StatelessWidget {
  final NoteDoc note;

  const _NoteFileCard({required this.note});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasUrl = NoteDownloadHelper.effectiveUrl(note).isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: cs.outline.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ThemeProvider.brandPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: ThemeProvider.brandPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title.isEmpty ? 'Untitled' : note.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      note.uploaderName.isEmpty
                          ? 'Community upload'
                          : note.uploaderName,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: cs.onSurface.withValues(alpha: 0.55),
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
                child: FilledButton.icon(
                  onPressed: hasUrl
                      ? () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => NotePdfScreen(note: note),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: Text('Read', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
                  style: FilledButton.styleFrom(
                    backgroundColor: ThemeProvider.brandPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: hasUrl
                      ? () {
                          NoteDownloadHelper.downloadToCache(context, note);
                        }
                      : null,
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text('Download', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilesShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = cs.surfaceContainerHighest;
    final hi = Color.lerp(cs.surface, cs.surfaceContainerHighest, 0.65)!;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) {
        return Shimmer.fromColors(
          baseColor: base,
          highlightColor: hi,
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: base,
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        );
      },
    );
  }
}
