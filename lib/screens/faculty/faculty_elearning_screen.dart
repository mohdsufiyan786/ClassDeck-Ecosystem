import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../models/subject_item.dart';
import '../../providers/faculty_prefs_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/notification_dispatch_service.dart';
import '../../services/subjects_repository.dart';
import '../e_learning_screen.dart';

/// Dedicated Faculty E-Learning & Virtual Labs screen.
/// Allows faculty to upload YouTube links, virtual labs, and video modules,
/// manage published materials, copy links, and preview student view.
class FacultyELearningScreen extends StatefulWidget {
  const FacultyELearningScreen({super.key});

  @override
  State<FacultyELearningScreen> createState() => _FacultyELearningScreenState();
}

class _FacultyELearningScreenState extends State<FacultyELearningScreen> {
  final SubjectsRepository _subjectsRepo = SubjectsRepository();

  void _openAddModal(BuildContext context, String course, int semester) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddELearningSheet(
        course: course,
        semester: semester,
        subjectsRepo: _subjectsRepo,
      ),
    );
  }

  void _deleteResource(String docId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Resource', style: GoogleFonts.outfit(fontWeight: FontWeight.w800)),
        content: Text(
          'Are you sure you want to remove "$title"? Students will no longer see this resource.',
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
        await FirebaseFirestore.instance.collection('e_learning').doc(docId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Resource deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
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
    final isDark = theme.brightness == Brightness.dark;
    final facultyPrefs = context.watch<FacultyPrefsProvider>();
    final course = facultyPrefs.selectedCourse;
    final semester = facultyPrefs.selectedSemester;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF8FAFD),
      appBar: AppBar(
        title: Text(
          'E-Learning Hub',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          // Student catalog preview button
          IconButton(
            tooltip: 'View Student Catalog',
            icon: const Icon(Icons.preview_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ELearningScreen(),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _openAddModal(context, course, semester),
        backgroundColor: const Color(0xFFE11D48),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_link_rounded),
        label: Text(
          'Publish Lecture',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: [
          // ── Scope & Scope Selection Header ──────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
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
                              child: Text('Sem ${i + 1}',
                                  style: GoogleFonts.outfit()),
                            ),
                          ),
                          onChanged: (v) {
                            if (v != null) {
                              context
                                  .read<FacultyPrefsProvider>()
                                  .setSemester(v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Hero Action Banner
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFBE123C), Color(0xFFE11D48), Color(0xFFF43F5E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE11D48).withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.video_library_rounded,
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
                                'Publish for Students',
                                style: GoogleFonts.outfit(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Upload YouTube lecture links, virtual lab simulations, or web resources.',
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5,
                                  color: Colors.white.withValues(alpha: 0.9),
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Published Content Header ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE11D48),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Published Lectures & Labs',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Stream of Published E-Learning Content ───────────────────────
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('e_learning')
                .where('course', isEqualTo: course)
                .where('semester', isEqualTo: semester)
                .snapshots(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }

              final docs = snap.data?.docs ?? [];

              if (docs.isEmpty) {
                return SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFE4E6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.smart_display_rounded,
                            color: Color(0xFFE11D48),
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'No Lectures Published Yet',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Publish your first recorded lecture or virtual lab link for $course Semester $semester.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 12.5,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: () => _openAddModal(context, course, semester),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFE11D48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(
                            'Publish Now',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final doc = docs[index];
                      final data = doc.data();
                      final title = (data['title'] ?? 'Lecture').toString();
                      final url = (data['url'] ?? data['link'] ?? data['videoUrl'] ?? '').toString();
                      final subject = (data['subjectName'] ?? '').toString();
                      final creator = (data['creator'] ?? 'Faculty').toString();
                      final resourceType = (data['resourceType'] ?? 'Video Lecture').toString();
                      final youtubeId = YoutubePlayer.convertUrlToId(url);
                      final isYoutube = youtubeId != null;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Thumbnail Preview if YouTube, else Gradient Banner
                            if (isYoutube)
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: CachedNetworkImage(
                                        imageUrl: 'https://img.youtube.com/vi/$youtubeId/hqdefault.jpg',
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, _) => Container(
                                          color: const Color(0xFF1E1B4B),
                                          child: const Icon(Icons.play_circle_fill, color: Colors.white54, size: 48),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE11D48).withValues(alpha: 0.9),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                height: 72,
                                width: double.infinity,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                                  ),
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF06B6D4).withValues(alpha: 0.2),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.science_rounded,
                                        color: Color(0xFF22D3EE),
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Virtual Lab Simulator',
                                      style: GoogleFonts.outfit(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // Content Details
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFE4E6),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          resourceType.toUpperCase(),
                                          style: GoogleFonts.outfit(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFFE11D48),
                                          ),
                                        ),
                                      ),
                                      if (subject.isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            subject,
                                            style: GoogleFonts.outfit(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF64748B),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    title,
                                    style: GoogleFonts.outfit(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'By $creator',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11.5,
                                      color: const Color(0xFF94A3B8),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Divider(height: 1),
                                  const SizedBox(height: 8),

                                  // Action Row
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      // Copy link button
                                      TextButton.icon(
                                        onPressed: () {
                                          Clipboard.setData(ClipboardData(text: url));
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Link copied to clipboard')),
                                          );
                                        },
                                        icon: const Icon(Icons.copy_rounded, size: 16),
                                        label: Text(
                                          'Copy Link',
                                          style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
                                        ),
                                      ),

                                      // Delete button
                                      IconButton(
                                        tooltip: 'Delete Resource',
                                        icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFEF4444)),
                                        onPressed: () => _deleteResource(doc.id, title),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    childCount: docs.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Bottom Sheet for Uploading/Publishing Lecture Link ─────────────────────
class _AddELearningSheet extends StatefulWidget {
  final String course;
  final int semester;
  final SubjectsRepository subjectsRepo;

  const _AddELearningSheet({
    required this.course,
    required this.semester,
    required this.subjectsRepo,
  });

  @override
  State<_AddELearningSheet> createState() => _AddELearningSheetState();
}

class _AddELearningSheetState extends State<_AddELearningSheet> {
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  final _creatorController = TextEditingController();

  late String _selectedCourse;
  late int _selectedSemester;
  String _resourceType = 'YouTube Lecture';
  SubjectItem? _selectedSubject;
  bool _isSaving = false;

  final List<String> _types = [
    'YouTube Lecture',
    'Virtual Lab',
    'Interactive Simulation',
    'Web Resource',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCourse = widget.course;
    _selectedSemester = widget.semester;
    final authUser = FirebaseAuth.instance.currentUser;
    _creatorController.text = authUser?.displayName ?? 'Faculty Member';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    _creatorController.dispose();
    super.dispose();
  }

  String _normalizeUrl(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '';
    final hasScheme = t.startsWith('http://') || t.startsWith('https://');
    return hasScheme ? t : 'https://$t';
  }

  Future<void> _publish() async {
    final title = _titleController.text.trim();
    final rawUrl = _urlController.text.trim();
    final subject = _selectedSubject;
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (title.isEmpty || rawUrl.isEmpty || subject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Title, valid URL, and choose Subject.')),
      );
      return;
    }

    final normalizedUrl = _normalizeUrl(rawUrl);

    setState(() => _isSaving = true);
    try {
      final user = Provider.of<UserProvider>(context, listen: false).user;
      final college = (user?.college ?? '').trim().isNotEmpty
          ? user!.college.trim()
          : AppConstants.collegeName;

      await FirebaseFirestore.instance.collection('e_learning').add({
        'title': title,
        'url': normalizedUrl,
        'link': normalizedUrl,
        'videoUrl': normalizedUrl,
        'creator': _creatorController.text.trim(),
        'college': college,
        'course': _selectedCourse,
        'semester': _selectedSemester,
        'subjectId': subject.id,
        'subjectName': subject.name,
        'resourceType': _resourceType,
        'createdBy': uid ?? '',
        'authorType': 'faculty',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Notify students
      try {
        await NotificationDispatchService().notifyStudents(
          course: _selectedCourse,
          semester: _selectedSemester,
          title: 'E-Learning: $title',
          body: 'Prof. ${_creatorController.text.trim()} shared a new $_resourceType for ${subject.name}.',
          category: 'elearning',
          senderRole: 'faculty',
          senderName: _creatorController.text.trim(),
          senderUid: uid ?? '',
          subjectName: subject.name,
        );
      } catch (_) {}

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lecture / Lab link published successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to publish: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Publish E-Learning / Lab Link',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Share video lectures or virtual lab simulations for $_selectedCourse Sem $_selectedSemester',
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),

            // Course & Semester Selection Row
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _selectedCourse,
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
                    value: _selectedSemester,
                    decoration: InputDecoration(
                      labelText: 'Semester',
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
                            Text('Sem ${i + 1}', style: GoogleFonts.outfit()),
                      ),
                    ),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _selectedSemester = v;
                          _selectedSubject = null;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Resource Type Selector
            Text(
              'Resource Type',
              style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _types.map((type) {
                final isSelected = type == _resourceType;
                return ChoiceChip(
                  label: Text(type, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 12)),
                  selected: isSelected,
                  selectedColor: const Color(0xFFE11D48),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF334155)),
                  ),
                  onSelected: (selected) {
                    if (selected) setState(() => _resourceType = type);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Subject Selector Stream
            StreamBuilder<List<SubjectItem>>(
              stream: widget.subjectsRepo.watchSubjectItems(_selectedCourse, _selectedSemester),
              builder: (context, snap) {
                final subjects = snap.data ?? [];
                final currentVal = subjects.any((s) => s.id == _selectedSubject?.id)
                    ? _selectedSubject
                    : null;
                return DropdownButtonFormField<SubjectItem>(
                  isExpanded: true,
                  value: currentVal,
                  decoration: InputDecoration(
                    labelText: 'Subject',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: subjects
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s.name, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit()),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSubject = v),
                );
              },
            ),
            const SizedBox(height: 14),

            // Title Input
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Lecture / Simulation Title',
                hintText: 'e.g. DSA: Binary Search Trees Visualizer',
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 14),

            // URL Input
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                labelText: 'URL (YouTube / Virtual Lab link)',
                hintText: 'https://youtube.com/watch?v=... or lab URL',
                prefixIcon: const Icon(Icons.link_rounded),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 14),

            // Creator Name Input
            TextField(
              controller: _creatorController,
              decoration: InputDecoration(
                labelText: 'Instructor / Creator Name',
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 22),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE11D48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isSaving ? null : _publish,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        'Publish to Class',
                        style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
