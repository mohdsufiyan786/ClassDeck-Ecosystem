import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../models/subject_item.dart';
import '../providers/user_provider.dart';
import '../services/subjects_repository.dart';
import '../services/supabase_storage_service.dart';
import '../utils/app_haptics.dart';

/// NoteVerse Upload Center:
/// Minimal, high-productivity study notes & PYQs submission portal.
/// Matches the exact design language of the Home Screen (Outfit typography, slate cards, clean rounded pills).
class UploadCenterScreen extends StatefulWidget {
  const UploadCenterScreen({super.key});

  @override
  State<UploadCenterScreen> createState() => _UploadCenterScreenState();
}

class _UploadCenterScreenState extends State<UploadCenterScreen> {
  final _subjectsRepo = SubjectsRepository();

  String _category = 'notes'; // 'notes' or 'pyq'
  int _selectedUnit = 1;
  SubjectItem? _selectedSubject;
  PlatformFile? _pickedPdf;

  bool _isUploading = false;

  SubjectItem? _matchedSelection(List<SubjectItem> items) {
    final sel = _selectedSubject;
    if (sel == null) return null;
    for (final s in items) {
      if (s.id == sel.id) return s;
    }
    return null;
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _pickPdf() async {
    AppHaptics.light(context);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (result == null || result.files.isEmpty) return;
    setState(() {
      _pickedPdf = result.files.single;
    });
  }

  Future<void> _submit() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final profileUser = context.read<UserProvider>().user;
    if (profileUser == null || !context.read<UserProvider>().isProfileComplete) {
      return;
    }

    final uploadCourse = profileUser.course.trim().isNotEmpty
        ? profileUser.course.trim()
        : AppConstants.courses.first;
    final uploadSemester = profileUser.semester.clamp(1, 8);

    final picked = _pickedPdf;
    if (picked == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            'Please select a PDF document first.',
            style: GoogleFonts.outfit(),
          ),
        ),
      );
      return;
    }

    final localPath = picked.path;
    if (localPath == null || localPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            'Could not access file. Please select again.',
            style: GoogleFonts.outfit(),
          ),
        ),
      );
      return;
    }

    final selected = _selectedSubject;
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            'Please select the subject for this document.',
            style: GoogleFonts.outfit(),
          ),
        ),
      );
      return;
    }

    final subject = selected.name;
    final unit = _selectedUnit.toString();
    final userProvider = context.read<UserProvider>();
    final uploaderName = profileUser.name.isNotEmpty ? profileUser.name : 'Student';

    setState(() {
      _isUploading = true;
    });

    try {
      final file = File(localPath);
      if (!await file.exists()) {
        throw FileSystemException('PDF not found', localPath);
      }

      final title = picked.name.replaceAll(
        RegExp(r'\.pdf$', caseSensitive: false),
        '',
      );

      final storagePath = SupabaseStorageService.buildNoteStoragePath(
        course: uploadCourse,
        semester: uploadSemester,
        subject: subject,
        unit: unit,
      );

      final supabaseService = SupabaseStorageService();
      final publicUrl = await supabaseService.uploadPdfFile(
        file: file,
        storagePath: storagePath,
      );

      final subjectId = selected.id;

      await FirebaseFirestore.instance.collection('notes').add({
        'title': title,
        'subject': subject,
        'subjectId': subjectId,
        'unit': _category == 'pyq' ? 0 : _selectedUnit,
        'category': _category,
        'course': uploadCourse,
        'semester': uploadSemester,
        'uploaderUid': uid,
        'uploaderName': uploaderName,
        'storagePath': storagePath,
        'pdfUrl': publicUrl,
        'supabaseUrl': publicUrl,
        'status': 'pending_review',
        'authorType': 'student',
        'timestamp': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'uploadCount': FieldValue.increment(1),
      });

      if (!mounted) return;
      await AppHaptics.heavy(context);
      _showSuccessDialog();
      await userProvider.refresh();

      if (mounted) {
        setState(() {
          _pickedPdf = null;
          _selectedSubject = null;
          _selectedUnit = 1;
          _category = 'notes';
        });
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString();
        final isRls = msg.contains('403') ||
            msg.contains('row-level security') ||
            msg.contains('Unauthorized');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text(
              isRls
                  ? 'Storage policy restriction (403). Contact admin or check Supabase policies.'
                  : 'Upload error: $e',
              style: GoogleFonts.outfit(),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  void _showSuccessDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF10B981),
                  size: 36,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Upload Submitted!',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Your PDF has been sent for faculty review. Once approved, it will be visible in your class library.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Done',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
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

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final profileOk = context.watch<UserProvider>().isProfileComplete;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null || !profileOk) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8F9FD),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Color(0xFF2563EB),
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user == null ? 'Sign in to Upload' : 'Complete Your Profile',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user == null
                        ? 'Please sign in with your student account to share notes.'
                        : 'Set your course and semester in Profile to upload relevant class materials.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final lockedCourse = user.course.trim().isNotEmpty
        ? user.course.trim()
        : AppConstants.courses.first;
    final lockedSemester = user.semester.clamp(1, 8);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8F9FD),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── A. HEADER (Matching Home Screen Header) ───────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Upload Center',
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Share study materials with your class',
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),

                  // Student Context Tag
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.school_rounded,
                          size: 14,
                          color: Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '$lockedCourse • Sem $lockedSemester',
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── B. STEP 1: PDF DOCUMENT SELECTION ─────────────────────────
              _buildSectionTitle('1. PDF Document', isDark),
              const SizedBox(height: 10),
              _buildFilePickerZone(isDark),

              const SizedBox(height: 22),

              // ── C. STEP 2: CATEGORY TOGGLE (NO BULKY DROPDOWNS!) ──────────
              _buildSectionTitle('2. Resource Category', isDark),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildCategoryPill(
                      label: 'Class Notes',
                      icon: Icons.notes_rounded,
                      isSelected: _category == 'notes',
                      isDark: isDark,
                      onTap: () {
                        AppHaptics.selection(context);
                        setState(() => _category = 'notes');
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildCategoryPill(
                      label: 'Previous Year (PYQ)',
                      icon: Icons.history_edu_rounded,
                      isSelected: _category == 'pyq',
                      isDark: isDark,
                      onTap: () {
                        AppHaptics.selection(context);
                        setState(() => _category = 'pyq');
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // ── D. STEP 3: SUBJECT DETAILS ────────────────────────────────
              _buildSectionTitle('3. Subject & Unit', isDark),
              const SizedBox(height: 10),

              // Subject Dropdown Card
              StreamBuilder<List<SubjectItem>>(
                stream: _subjectsRepo.watchSubjectItems(lockedCourse, lockedSemester),
                builder: (context, snap) {
                  final items = snap.data ?? [];
                  final selectedValue = _matchedSelection(items);

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<SubjectItem>(
                        value: selectedValue,
                        isExpanded: true,
                        hint: Row(
                          children: [
                            const Icon(
                              Icons.menu_book_rounded,
                              size: 18,
                              color: Color(0xFF2563EB),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              items.isEmpty
                                  ? (snap.connectionState == ConnectionState.waiting
                                      ? 'Loading subjects…'
                                      : 'No subjects found')
                                  : 'Select Subject',
                              style: GoogleFonts.outfit(
                                fontSize: 13.5,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF64748B),
                        ),
                        items: items
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s.name,
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isUploading
                            ? null
                            : (val) {
                                AppHaptics.selection(context);
                                setState(() => _selectedSubject = val);
                              },
                      ),
                    ),
                  );
                },
              ),

              // Unit Selector Pills (Only for Class Notes)
              if (_category == 'notes') ...[
                const SizedBox(height: 16),
                Text(
                  'Select Unit',
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(5, (index) {
                    final unitNum = index + 1;
                    final isSelected = _selectedUnit == unitNum;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: index < 4 ? 6 : 0),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _isUploading
                                ? null
                                : () {
                                    AppHaptics.selection(context);
                                    setState(() => _selectedUnit = unitNum);
                                  },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              height: 38,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF2563EB)
                                    : (isDark ? const Color(0xFF1E293B) : Colors.white),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF2563EB)
                                      : (isDark
                                          ? const Color(0xFF334155)
                                          : const Color(0xFFE2E8F0)),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  'Unit $unitNum',
                                  style: GoogleFonts.outfit(
                                    fontSize: 11.5,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark ? Colors.white70 : const Color(0xFF334155)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],

              const SizedBox(height: 24),

              // ── E. QUALITY & REVIEW NOTICE ─────────────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Uploads are verified by class moderators before being published to maintain study quality.',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: const Color(0xFF1E40AF),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── F. SUBMIT BUTTON ──────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    disabledBackgroundColor: Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                  onPressed: _isUploading ? null : _submit,
                  child: _isUploading
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Uploading to Class Library…',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.cloud_upload_rounded, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Submit for Review',
                              style: GoogleFonts.outfit(
                                fontSize: 14.5,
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
        ),
      ),
    );
  }

  // ── Helper Widgets ────────────────────────────────────────────────────────
  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: isDark ? Colors.white : const Color(0xFF0F1E4A),
      ),
    );
  }

  Widget _buildCategoryPill({
    required String label,
    required IconData icon,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isUploading ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF2563EB).withValues(alpha: 0.1)
                : (isDark ? const Color(0xFF1E293B) : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF2563EB)
                  : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
              width: isSelected ? 1.5 : 1.1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? const Color(0xFF2563EB)
                    : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? const Color(0xFF2563EB)
                      : (isDark ? Colors.white70 : const Color(0xFF334155)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilePickerZone(bool isDark) {
    final file = _pickedPdf;

    if (file == null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isUploading ? null : _pickPdf,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.upload_file_rounded,
                    color: Color(0xFF2563EB),
                    size: 26,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Select PDF Document',
                  style: GoogleFonts.outfit(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap to browse device files (.pdf up to 50MB)',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // When file picked: Sleek selected file card
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Color(0xFFEF4444),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      _formatFileSize(file.size),
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Ready',
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF059669),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _isUploading ? null : _pickPdf,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Change',
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2563EB),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
