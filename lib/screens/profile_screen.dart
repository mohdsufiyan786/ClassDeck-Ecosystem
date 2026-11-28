import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../providers/haptic_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/auth_service.dart';
import '../services/file_cache_service.dart';
import '../utils/app_haptics.dart';
import 'admin_feedbacks_screen.dart';
import 'login_screen.dart';

/// Student Profile Screen matching the exact modern design with verified badge,
/// university branding, editable course/semester, and grouped preferences.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _downloadCount = 0;
  String _cacheSizeStr = '0 MB';

  @override
  void initState() {
    super.initState();
    _loadCacheInfo();
  }

  Future<void> _loadCacheInfo() async {
    if (!mounted) return;
    try {
      final files = await FileCacheService().listCachedPdfFiles();
      final size = await FileCacheService().getFormattedCacheSize();
      if (mounted) {
        setState(() {
          _downloadCount = files.length;
          _cacheSizeStr = size;
        });
      }
    } catch (_) {}
  }

  static String _initials(String s) {
    final parts = s.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  void _onSignOut() async {
    await AppHaptics.medium(context);
    if (!mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Log out?',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Are you sure you want to sign out of SDGI portal account?',
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(color: const Color(0xFF64748B)),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Log out',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _showClearCacheDialog() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Clear offline cache?',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'This removes downloaded PDFs used for offline reading.',
          style: GoogleFonts.outfit(
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(color: const Color(0xFF64748B)),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Clear',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await FileCacheService().clearCache();
      await _loadCacheInfo();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Text(
              'Cache cleared successfully',
              style: GoogleFonts.outfit(),
            ),
          ),
        );
      }
    }
  }

  Future<void> _showDownloadsSheet() async {
    final files = await FileCacheService().listCachedPdfFiles();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final localFiles = List<File>.from(files);

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.download_rounded,
                          color: Color(0xFF10B981),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Downloads (${localFiles.length})',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (localFiles.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'No offline PDFs yet. Download notes to see them here.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.5,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: localFiles.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final file = localFiles[i];
                          final name = file.uri.pathSegments.isNotEmpty
                              ? file.uri.pathSegments.last
                              : file.path;

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.picture_as_pdf_rounded,
                                color: Color(0xFF2563EB),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Saved for offline reading',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFEF4444),
                                size: 20,
                              ),
                              onPressed: () async {
                                if (await file.exists()) {
                                  await file.delete();
                                }
                                setSheetState(() {
                                  localFiles.removeAt(i);
                                });
                                await _loadCacheInfo();
                              },
                            ),
                            onTap: () {
                              Navigator.of(ctx).push(
                                MaterialPageRoute(
                                  builder: (_) => _OfflinePdfViewerScreen(
                                    file: file,
                                    title: name,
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
            );
          },
        );
      },
    );
  }

  Future<void> _showEditProfileSheet(AppUser? user) async {
    final uid = user?.uid ?? FirebaseAuth.instance.currentUser?.uid ?? '';
    final nameCtrl = TextEditingController(text: user?.name ?? '');
    final collegeCtrl = TextEditingController(
      text: user?.college.isNotEmpty == true
          ? user!.college
          : AppConstants.collegeName,
    );

    String selectedCourse = (user?.course.isNotEmpty == true &&
            AppConstants.courses.contains(user!.course))
        ? user.course
        : AppConstants.courses.first;

    int selectedSemester = (user?.semester != null && user!.semester >= 1 && user.semester <= 8)
        ? user.semester
        : 3;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Edit Profile',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: collegeCtrl,
                    decoration: InputDecoration(
                      labelText: 'University / College',
                      prefixIcon: const Icon(Icons.school_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedCourse,
                          decoration: InputDecoration(
                            labelText: 'Course',
                            prefixIcon: const Icon(Icons.menu_book_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          items: AppConstants.courses.map((c) {
                            return DropdownMenuItem<String>(
                              value: c,
                              child: Text(c, style: GoogleFonts.outfit()),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setSheetState(() => selectedCourse = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: selectedSemester,
                          decoration: InputDecoration(
                            labelText: 'Semester',
                            prefixIcon: const Icon(Icons.calendar_month_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          items: List.generate(8, (i) => i + 1).map((sem) {
                            return DropdownMenuItem<int>(
                              value: sem,
                              child: Text('Sem $sem', style: GoogleFonts.outfit()),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setSheetState(() => selectedSemester = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () async {
                      if (uid.isEmpty) return;
                      try {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(uid)
                            .set({
                          'name': nameCtrl.text.trim(),
                          'college': collegeCtrl.text.trim(),
                          'course': selectedCourse,
                          'semester': selectedSemester,
                        }, SetOptions(merge: true));

                        if (mounted) {
                          await context.read<UserProvider>().refresh();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                content: Text(
                                  'Profile updated successfully!',
                                  style: GoogleFonts.outfit(),
                                ),
                              ),
                            );
                          }
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Failed to update: $e')),
                          );
                        }
                      }
                    },
                    child: Text(
                      'Save Changes',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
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

  Future<void> _showFeedbackDialog() async {
    final textCtrl = TextEditingController();
    int rating = 5;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Text(
                'Send Feedback',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w800),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rate your experience with NoteVerse Portal:',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(5, (index) {
                            final starIndex = index + 1;
                            return IconButton(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                              constraints: const BoxConstraints(),
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                starIndex <= rating
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                color: const Color(0xFFF59E0B),
                                size: 30,
                              ),
                              onPressed: () {
                                setDialogState(() => rating = starIndex);
                              },
                            );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textCtrl,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText:
                            'Tell us what you liked or how we can improve...',
                        hintStyle: GoogleFonts.outfit(fontSize: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.outfit(color: const Color(0xFF64748B)),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async {
                    final text = textCtrl.text.trim();
                    if (text.isEmpty) {
                      Navigator.of(ctx).pop();
                      return;
                    }
                    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                    final email = FirebaseAuth.instance.currentUser?.email ?? '';
                    try {
                      await FirebaseFirestore.instance.collection('feedback').add({
                        'uid': uid,
                        'email': email,
                        'rating': rating,
                        'message': text,
                        'role': 'student',
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                    } catch (_) {}

                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          content: Text(
                            'Thank you for your valuable feedback! 🙏',
                            style: GoogleFonts.outfit(),
                          ),
                        ),
                      );
                    }
                  },
                  child: Text(
                    'Submit',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            );
          },
        ),
      );
    } finally {
      textCtrl.dispose();
    }
  }

  Future<void> _showContactUsSheet() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDFA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.headset_mic_outlined,
                    color: Color(0xFF0D9488),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contact Support',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Get help & support for SDGI portal',
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            _ContactTile(
              icon: Icons.email_outlined,
              color: const Color(0xFF2563EB),
              title: 'Email Helpdesk',
              value: 'support@sdgi.ac.in',
              onTap: () {
                Clipboard.setData(
                  const ClipboardData(text: 'support@sdgi.ac.in'),
                );
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Email copied to clipboard!')),
                );
              },
            ),
            const SizedBox(height: 10),
            _ContactTile(
              icon: Icons.phone_outlined,
              color: const Color(0xFF10B981),
              title: 'Helpline Number',
              value: '+91 1800 120 1200 (Toll Free)',
              onTap: () {
                Clipboard.setData(
                  const ClipboardData(text: '+9118001201200'),
                );
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Helpline copied to clipboard!')),
                );
              },
            ),
            const SizedBox(height: 10),
            const _ContactTile(
              icon: Icons.access_time_rounded,
              color: Color(0xFFF59E0B),
              title: 'Support Timings',
              value: 'Monday – Saturday: 9:00 AM – 5:00 PM',
              onTap: null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final authUser = FirebaseAuth.instance.currentUser;
    final themeProvider = context.watch<ThemeProvider>();
    final hapticsEnabled = context.watch<HapticProvider>().enabled;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final name = (user?.name ?? authUser?.displayName ?? 'Student').trim();
    final email = (user?.email ?? authUser?.email ?? '').trim();
    final college = (user?.college ?? '').trim().isNotEmpty
        ? user!.college.trim()
        : 'Student';
    final photoUrl = user?.profilePic.isNotEmpty == true
        ? user!.profilePic
        : authUser?.photoURL;
    final initials = _initials(name.isNotEmpty ? name : 'ST');

    // Course & Semester Line
    final course = (user?.course ?? '').trim().isNotEmpty ? user!.course : 'BCA';
    final sem = (user?.semester != null && user!.semester >= 1 && user.semester <= 8)
        ? user.semester
        : 3;
    final courseLine = '$course · Semester $sem';

    final isDarkMode = themeProvider.themeMode == ThemeMode.dark;
    void toggleTheme() {
      context.read<ThemeProvider>().toggleDarkMode();
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF8FAFD),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header Title ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Settings',
                      style: GoogleFonts.outfit(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                        letterSpacing: -0.4,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: Color(0xFF2563EB),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Student Account',
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF2563EB),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Top Profile Card ──────────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Avatar with Green Status Dot
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFEEF2FF),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white24
                                      : const Color(0xFFE2E8F0),
                                  width: 1.5,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: photoUrl != null && photoUrl.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: photoUrl,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) => Center(
                                          child: Text(
                                            initials,
                                            style: GoogleFonts.outfit(
                                              color: const Color(0xFF2563EB),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 24,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Center(
                                        child: Text(
                                          initials,
                                          style: GoogleFonts.outfit(
                                            color: const Color(0xFF2563EB),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 24,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            // Green Online Dot
                            Positioned(
                              bottom: -2,
                              right: -2,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF10B981),
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF1E293B)
                                        : Colors.white,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        // Profile Info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Name & Verified Badge
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      style: GoogleFonts.outfit(
                                        fontSize: 18.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                        letterSpacing: -0.3,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.verified,
                                    color: Color(0xFF2563EB),
                                    size: 18,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              // University
                              Row(
                                children: [
                                  Icon(
                                    Icons.school_outlined,
                                    size: 14.5,
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      college,
                                      style: GoogleFonts.outfit(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              // Course & Semester Line
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      courseLine,
                                      style: GoogleFonts.outfit(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              // Email
                              Text(
                                email,
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w400,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Edit Profile Button
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: OutlinedButton.icon(
                        onPressed: () => _showEditProfileSheet(user),
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              isDark ? Colors.white : const Color(0xFF1E293B),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                        ),
                        label: Text(
                          'Edit profile',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color:
                                isDark ? Colors.white : const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Two Stat Chips Row (0 Uploads & Free Tier)
                    Row(
                      children: [
                        // Uploads Chip
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 9,
                              horizontal: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.cloud_upload_outlined,
                                  size: 16,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF475569),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${user?.uploadCount ?? 0} Uploads',
                                    style: GoogleFonts.outfit(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF1E293B),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Tier Chip
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 9,
                              horizontal: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF3B2506)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF78350F)
                                    : const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.auto_awesome,
                                  size: 15,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    user?.isPremium == true
                                        ? 'Premium'
                                        : 'Free Tier',
                                    style: GoogleFonts.outfit(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? const Color(0xFFFDE68A)
                                          : const Color(0xFFB45309),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Settings Section Header ───────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Settings',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'PREFERENCES',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: isDark
                            ? const Color(0xFF64748B)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ── Settings Card (7 tiles) ───────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Column(
                    children: [
                      // 1. Dark Mode
                      _SettingsTileItem(
                        icon: Icons.nightlight_round,
                        iconColor: const Color(0xFF6366F1),
                        iconBgColor: isDark
                            ? const Color(0xFF28254F)
                            : const Color(0xFFEEF2FF),
                        title: 'Dark mode',
                        subtitle: 'Easier reading at night',
                        trailing: _SunriseThemeSwitch(
                          isDark: isDarkMode,
                          onChanged: (_) => toggleTheme(),
                        ),
                        onTap: toggleTheme,
                      ),
                      _buildDivider(isDark),

                      // 2. Haptic Feedback
                      _SettingsTileItem(
                        icon: Icons.vibration_rounded,
                        iconColor: const Color(0xFF3B82F6),
                        iconBgColor: isDark
                            ? const Color(0xFF1E3A5F)
                            : const Color(0xFFEFF6FF),
                        title: 'Haptic feedback',
                        subtitle: 'Enable vibration across the app',
                        trailing: Switch.adaptive(
                          value: hapticsEnabled,
                          activeTrackColor: const Color(0xFF2563EB),
                          onChanged: (v) {
                            context.read<HapticProvider>().setEnabled(v);
                          },
                        ),
                        onTap: () {
                          context.read<HapticProvider>().toggle();
                        },
                      ),
                      _buildDivider(isDark),

                      // 3. Downloads
                      _SettingsTileItem(
                        icon: Icons.download_rounded,
                        iconColor: const Color(0xFF10B981),
                        iconBgColor: isDark
                            ? const Color(0xFF064E3B)
                            : const Color(0xFFECFDF5),
                        title: 'Downloads',
                        subtitle: 'View PDFs saved for offline reading',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$_downloadCount files',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: isDark
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                        onTap: _showDownloadsSheet,
                      ),
                      _buildDivider(isDark),

                      // 4. Clear Offline Cache
                      _SettingsTileItem(
                        icon: Icons.storage_rounded,
                        iconColor: const Color(0xFF8B5CF6),
                        iconBgColor: isDark
                            ? const Color(0xFF3B1E54)
                            : const Color(0xFFF5F3FF),
                        title: 'Clear offline cache',
                        subtitle: 'Remove downloaded PDFs from this device',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _cacheSizeStr,
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: isDark
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                        onTap: _showClearCacheDialog,
                      ),
                      _buildDivider(isDark),

                      // 5. Send Feedback
                      _SettingsTileItem(
                        icon: Icons.chat_bubble_outline_rounded,
                        iconColor: const Color(0xFF0284C7),
                        iconBgColor: isDark
                            ? const Color(0xFF0C4A6E)
                            : const Color(0xFFF0F9FF),
                        title: 'Send Feedback',
                        subtitle: 'Help us improve the app',
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: isDark
                              ? const Color(0xFF64748B)
                              : const Color(0xFF94A3B8),
                        ),
                        onTap: _showFeedbackDialog,
                        onLongPress: () {
                          AppHaptics.heavy(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AdminFeedbacksScreen()),
                          );
                        },
                      ),
                      if (user?.role == 'admin') ...[
                        _buildDivider(isDark),
                        _SettingsTileItem(
                          icon: Icons.rate_review_outlined,
                          iconColor: const Color(0xFFF59E0B),
                          iconBgColor: isDark
                              ? const Color(0xFF78350F)
                              : const Color(0xFFFEF3C7),
                          title: 'User Feedbacks',
                          subtitle: 'View ratings & reviews (Admin)',
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: isDark
                                ? const Color(0xFF64748B)
                                : const Color(0xFF94A3B8),
                          ),
                          onTap: () {
                            AppHaptics.light(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AdminFeedbacksScreen()),
                            );
                          },
                        ),
                      ],
                      _buildDivider(isDark),

                      // 6. Contact Us
                      _SettingsTileItem(
                        icon: Icons.headset_mic_outlined,
                        iconColor: const Color(0xFF0D9488),
                        iconBgColor: isDark
                            ? const Color(0xFF134E4A)
                            : const Color(0xFFF0FDFA),
                        title: 'Contact Us',
                        subtitle: 'Get help & student support',
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: isDark
                              ? const Color(0xFF64748B)
                              : const Color(0xFF94A3B8),
                        ),
                        onTap: _showContactUsSheet,
                      ),
                      _buildDivider(isDark),

                      // 7. Log out
                      _SettingsTileItem(
                        icon: Icons.logout_rounded,
                        iconColor: const Color(0xFFEF4444),
                        iconBgColor: isDark
                            ? const Color(0xFF450A0A)
                            : const Color(0xFFFEF2F2),
                        title: 'Log out',
                        titleColor: const Color(0xFFEF4444),
                        subtitle: 'Sign out of SDGI portal account',
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Color(0xFFEF4444),
                        ),
                        onTap: _onSignOut,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
    );
  }
}

class _SettingsTileItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? titleColor;

  const _SettingsTileItem({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: titleColor ??
                            (isDark ? Colors.white : const Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _SunriseThemeSwitch extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _SunriseThemeSwitch({required this.isDark, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => onChanged(!isDark),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
        width: 64,
        height: 34,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: isDark
                ? const [Color(0xFF0E1535), Color(0xFF263B7A)]
                : const [Color(0xFFFFCC66), Color(0xFFFFE39B)],
          ),
          boxShadow: [
            BoxShadow(
              color:
                  (isDark ? const Color(0xFF0E1535) : const Color(0xFFFFC107))
                      .withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeInOutCubic,
              alignment: isDark ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 360),
                  transitionBuilder: (child, animation) =>
                      RotationTransition(turns: animation, child: child),
                  child: Icon(
                    isDark ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                    key: ValueKey<bool>(isDark),
                    size: 18,
                    color: isDark
                        ? const Color(0xFF60A5FA)
                        : const Color(0xFFFF8F00),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final VoidCallback? onTap;

  const _ContactTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
        subtitle: Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        trailing: onTap != null
            ? Icon(
                Icons.copy_rounded,
                size: 18,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              )
            : null,
      ),
    );
  }
}

class _OfflinePdfViewerScreen extends StatelessWidget {
  final File file;
  final String title;

  const _OfflinePdfViewerScreen({required this.file, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: SfPdfViewer.file(file),
    );
  }
}
