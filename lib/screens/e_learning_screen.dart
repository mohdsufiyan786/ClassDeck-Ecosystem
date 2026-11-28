import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../data/e_learning_catalog.dart';
import '../providers/user_provider.dart';
import '../utils/app_haptics.dart';
import 'cognexa/cognexa_tracks_screen.dart';

/// Redesigned E-Learning Lab Screen matching Figma/Dribbble modern education styling:
/// - Custom App Bar with "Learn • Practice • Grow" & Bookmark action
/// - Hero Banner with 3D illustration, gradient, and "Continue Learning"
/// - Search Bar with real-time topic & channel search
/// - Category Filter Chips (All, C++, DSA, Python, Web Dev, AI/ML, Maths)
/// - Course Cards with dynamic YouTube thumbnails fetched directly from YouTube
/// - Full-featured YouTube Player with controls, creator bar, and Up Next playlist
class ELearningScreen extends StatefulWidget {
  final String? course;
  final int? semester;

  const ELearningScreen({
    super.key,
    this.course,
    this.semester,
  });

  @override
  State<ELearningScreen> createState() => _ELearningScreenState();
}

class _ELearningScreenState extends State<ELearningScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _searchQuery = '';
  String _selectedCategory = 'All'; // All | C++ | DSA | Python | Web Dev | AI/ML | Maths
  final Set<String> _bookmarkedVideoIds = {};
  bool _showBookmarksOnly = false;

  final List<String> _categories = [
    'All',
    'C++',
    'DSA',
    'Python',
    'Web Dev',
    'AI/ML',
    'Maths',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<ELearningVideo> _getFilteredVideos({
    required List<ELearningVideo> source,
    required String courseKey,
    required int semester,
  }) {
    // Base semester videos
    var videos = source
        .where((v) => v.visibleFor(course: courseKey, semester: semester))
        .toList();

    // If filtered by course/sem is sparse, include all catalog videos so students always have content
    if (videos.length < 4) {
      videos = List<ELearningVideo>.from(source);
    }

    // Category filter
    if (_selectedCategory != 'All') {
      final targetTrack = _mapCategoryToTrack(_selectedCategory);
      videos = videos.where((v) => v.track == targetTrack).toList();
    }

    // Bookmarks only filter
    if (_showBookmarksOnly) {
      videos = videos
          .where((v) => _bookmarkedVideoIds.contains(v.videoId))
          .toList();
    }

    // Search query filter
    if (_searchQuery.isNotEmpty) {
      videos = videos.where((v) {
        final title = v.title.toLowerCase();
        final creator = (v.creator ?? '').toLowerCase();
        final track = v.track.toLowerCase();
        final desc = (v.description ?? '').toLowerCase();
        return title.contains(_searchQuery) ||
            creator.contains(_searchQuery) ||
            track.contains(_searchQuery) ||
            desc.contains(_searchQuery);
      }).toList();
    }

    return videos;
  }

  String _mapCategoryToTrack(String cat) {
    switch (cat) {
      case 'C++':
        return 'cpp';
      case 'DSA':
        return 'dsa';
      case 'Python':
        return 'py';
      case 'Web Dev':
        return 'web';
      case 'AI/ML':
        return 'aiml';
      case 'Maths':
        return 'maths';
      default:
        return 'all';
    }
  }

  void _toggleBookmark(String videoId) {
    AppHaptics.light(context);
    setState(() {
      if (_bookmarkedVideoIds.contains(videoId)) {
        _bookmarkedVideoIds.remove(videoId);
      } else {
        _bookmarkedVideoIds.add(videoId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final profileUser = context.watch<UserProvider>().user;
    final effectiveCourse =
        (profileUser != null && profileUser.course.trim().isNotEmpty)
            ? profileUser.course.trim()
            : ((widget.course != null && widget.course!.trim().isNotEmpty)
                ? widget.course!.trim()
                : 'BCA');
    final effectiveSemester =
        (profileUser != null && profileUser.semester > 0)
            ? profileUser.semester
            : ((widget.semester != null && widget.semester! > 0)
                ? widget.semester!
                : 1);

    final courseKey = normalizeCourseForELearning(effectiveCourse);

    return StreamBuilder<List<ELearningVideo>>(
      stream: watchFirestoreELearningVideos(),
      builder: (context, snapshot) {
        final firestoreVideos = snapshot.data ?? const <ELearningVideo>[];
        final seen = <String>{};
        final mergedSource = <ELearningVideo>[];
        for (final v in firestoreVideos) {
          if (seen.add(v.videoId)) mergedSource.add(v);
        }
        for (final v in kCuratedVideos) {
          if (seen.add(v.videoId)) mergedSource.add(v);
        }

        final displayedVideos = _getFilteredVideos(
          source: mergedSource,
          courseKey: courseKey,
          semester: effectiveSemester,
        );

        return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: _buildAppBar(context),
      body: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        slivers: [
          // 1. Hero Banner
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
              child: _buildHeroBanner(
                context,
                effectiveCourse,
                effectiveSemester,
                displayedVideos,
              ),
            ),
          ),

          // 1b. COGNEXA AI DIAGNOSTIC LAB CARD
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: _buildCognexaBanner(context),
            ),
          ),

          // 2. Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: _buildSearchBar(),
            ),
          ),

          // 3. Category Filter Pills
          SliverToBoxAdapter(
            child: SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _categories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = _selectedCategory == cat;
                  return _buildCategoryPill(cat, isSelected);
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 18)),

          // 4. Section Header: "Popular Courses"
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _showBookmarksOnly ? 'Saved Courses' : 'Popular Courses',
                        style: GoogleFonts.outfit(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F1E4A),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _showBookmarksOnly
                            ? '${displayedVideos.length} bookmarked video${displayedVideos.length == 1 ? '' : 's'}'
                            : 'Handpicked for your curriculum',
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  if (!_showBookmarksOnly)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategory = 'All';
                          _searchController.clear();
                        });
                      },
                      child: Row(
                        children: [
                          Text(
                            'See all',
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: Color(0xFF2563EB),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // 5. Video List Items
          if (displayedVideos.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                child: Column(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEEF2F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.smart_display_rounded,
                        size: 32,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _showBookmarksOnly
                          ? 'No bookmarked videos yet'
                          : 'No lectures match your filter',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F1E4A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _showBookmarksOnly
                          ? 'Tap the bookmark icon on any video to save it here for quick access.'
                          : 'Try changing category or searching for another keyword.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final video = displayedVideos[index];
                    final isBookmarked =
                        _bookmarkedVideoIds.contains(video.videoId);
                    return _buildCourseCard(video, isBookmarked);
                  },
                  childCount: displayedVideos.length,
                ),
              ),
            ),
        ],
      ),
    );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFFF8F9FD),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_rounded,
          color: Color(0xFF0F1E4A),
          size: 22,
        ),
        onPressed: () => Navigator.of(context).pop(),
      ),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'E-Learning Lab',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F1E4A),
              letterSpacing: -0.3,
            ),
          ),
          Text(
            'Learn • Practice • Grow',
            style: GoogleFonts.outfit(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 18),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _showBookmarksOnly
                  ? const Color(0xFFEFF6FF)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _showBookmarksOnly
                    ? const Color(0xFFBFDBFE)
                    : const Color(0xFFE2E8F0),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: Icon(
                _showBookmarksOnly
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                size: 20,
                color: _showBookmarksOnly
                    ? const Color(0xFF2563EB)
                    : const Color(0xFF334155),
              ),
              onPressed: () {
                AppHaptics.light(context);
                setState(() {
                  _showBookmarksOnly = !_showBookmarksOnly;
                });
              },
              tooltip: 'Saved videos',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    String displayCourse,
    int effectiveSemester,
    List<ELearningVideo> videos,
  ) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 168),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1B368A), // Deep Navy Indigo
            Color(0xFF2563EB), // Rich Modern Blue
            Color(0xFF3B82F6), // Sky Accent
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E40AF).withValues(alpha: 0.32),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Background ambient light orbs
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left Column: Typography & Action Button
                  Expanded(
                    flex: 13,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            'LEARN ANYTIME',
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Skills for\na Brighter Future',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.2,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Curated for $displayCourse • Semester $effectiveSemester',
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.95),
                          ),
                        ),
                        Text(
                          'CodeWithHarry, Apna College & more',
                          style: GoogleFonts.outfit(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () {
                            if (videos.isNotEmpty) {
                              _openVideoPlayer(context, videos.first, videos);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Continue Learning',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0F1E4A),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 13,
                                  color: Color(0xFF0F1E4A),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 6),

                  // Right Column: 3D Cap & Books illustration with Soft Ambient Glow & Text
                  Expanded(
                    flex: 9,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Soft Radial Glow
                        Container(
                          width: 125,
                          height: 125,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.22),
                                const Color(0xFF60A5FA).withValues(alpha: 0.25),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                        // Sparkles
                        Positioned(
                          top: 4,
                          left: 6,
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 13,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
                        // Decorative side text
                        Positioned(
                          right: 0,
                          top: 18,
                          child: Text(
                            'Learn\nPractice\nGrow',
                            textAlign: TextAlign.right,
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              fontStyle: FontStyle.italic,
                              color: Colors.white.withValues(alpha: 0.65),
                              height: 1.25,
                            ),
                          ),
                        ),
                        // 3D Graduation Cap on Stacked Books (Transparent PNG)
                        Image.asset(
                          'assets/images/banner_cap_transparent.png',
                          height: 124,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.school_rounded,
                            size: 64,
                            color: Colors.white,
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
    );
  }

  Widget _buildCognexaBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0F172A), // Dark slate
            Color(0xFF1E293B), // Slate 800
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            AppHaptics.medium(context);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const CognexaTracksScreen(),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Brand & USP Badge
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Color(0xFF38BDF8),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'COGNEXA AI DIAGNOSTICS',
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: const Color(0xFF38BDF8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '⚡ Adaptive Probes',
                        style: GoogleFonts.outfit(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Title & Subtitle
                Text(
                  'Find the gap. Build the skill.',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Stop studying scores. Our engine uses adaptive follow-up probes to verify genuine conceptual blockers vs accidental misclicks.',
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    color: const Color(0xFF94A3B8),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),

                // Bottom Action Bar
                Row(
                  children: [
                    // Track Pill chips
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildTrackChip('Python', const Color(0xFF38BDF8)),
                          _buildTrackChip('C / DSA', const Color(0xFF818CF8)),
                          _buildTrackChip('Web', const Color(0xFF34D399)),
                          _buildTrackChip('SQL', const Color(0xFFFBBF24)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Launch Button
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: const Color(0xFF38BDF8),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Launch',
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: Color(0xFF0F172A),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrackChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: const Color(0xFF0F1E4A),
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Search courses, topics, channels...',
                hintStyle: GoogleFonts.outfit(
                  fontSize: 14,
                  color: const Color(0xFF94A3B8),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () => _searchController.clear(),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.tune_rounded,
              size: 16,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPill(String category, bool isSelected) {
    return GestureDetector(
      onTap: () {
        AppHaptics.selection(context);
        setState(() {
          _selectedCategory = category;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFEEF2F6),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            category,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCourseCard(ELearningVideo video, bool isBookmarked) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openVideoPlayer(context, video),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. YouTube Cover Photo / Thumbnail (fetched directly from YouTube)
                Stack(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: CachedNetworkImage(
                          imageUrl: video.thumbnailUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: const Color(0xFFEEF2F6),
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: const Color(0xFFFEE2E2),
                            child: const Icon(
                              Icons.play_circle_filled_rounded,
                              color: Color(0xFFEF4444),
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Translucent Play Icon Overlay
                    Positioned.fill(
                      child: Center(
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(width: 12),

                // 2. Middle Column: Title, Channel, Duration & Tag
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F1E4A),
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${video.creator ?? 'NoteVerse'} • ${video.duration} • ${video.level}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _buildTrackBadge(video.track),
                          if (video.isFacultyUpload) _buildFacultyBadge(),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // 3. Right Column: Three Dots & Chevron
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => _showVideoOptions(context, video),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrackBadge(String track) {
    Color bg;
    Color fg;
    String label;

    switch (track) {
      case 'cpp':
        bg = const Color(0xFFEEF2FF);
        fg = const Color(0xFF4F46E5);
        label = 'C++';
        break;
      case 'dsa':
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF2563EB);
        label = 'DSA';
        break;
      case 'py':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        label = 'Python';
        break;
      case 'web':
        bg = const Color(0xFFECFDF5);
        fg = const Color(0xFF059669);
        label = 'Web Dev';
        break;
      case 'aiml':
        bg = const Color(0xFFFAF5FF);
        fg = const Color(0xFF9333EA);
        label = 'AI/ML';
        break;
      case 'maths':
        bg = const Color(0xFFFFF1F2);
        fg = const Color(0xFFE11D48);
        label = 'Maths';
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
        label = track.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildFacultyBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFBFDBFE), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_rounded,
            size: 11,
            color: Color(0xFF2563EB),
          ),
          const SizedBox(width: 3.5),
          Text(
            'Faculty',
            style: GoogleFonts.outfit(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E40AF),
            ),
          ),
        ],
      ),
    );
  }

  void _showVideoOptions(BuildContext context, ELearningVideo video) {
    final isBookmarked = _bookmarkedVideoIds.contains(video.videoId);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(
                  isBookmarked
                      ? Icons.bookmark_remove_rounded
                      : Icons.bookmark_add_rounded,
                  color: const Color(0xFF2563EB),
                ),
                title: Text(
                  isBookmarked ? 'Remove from Saved' : 'Save to Bookmarks',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleBookmark(video.videoId);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.play_circle_fill_rounded,
                  color: Color(0xFF2563EB),
                ),
                title: Text(
                  'Play Lecture Now',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _openVideoPlayer(context, video);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openVideoPlayer(
    BuildContext context,
    ELearningVideo video, [
    List<ELearningVideo>? allList,
  ]) {
    final profileUser = context.read<UserProvider>().user;
    final effectiveCourse =
        (profileUser != null && profileUser.course.trim().isNotEmpty)
            ? profileUser.course.trim()
            : ((widget.course != null && widget.course!.trim().isNotEmpty)
                ? widget.course!.trim()
                : 'BCA');
    final effectiveSemester =
        (profileUser != null && profileUser.semester > 0)
            ? profileUser.semester
            : ((widget.semester != null && widget.semester! > 0)
                ? widget.semester!
                : 1);
    final courseKey = normalizeCourseForELearning(effectiveCourse);
    final list = allList ??
        _getFilteredVideos(
          source: kCuratedVideos,
          courseKey: courseKey,
          semester: effectiveSemester,
        );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ELearningPlayPage(
          video: video,
          allVideos: list,
          isBookmarked: _bookmarkedVideoIds.contains(video.videoId),
          onBookmarkToggle: () => _toggleBookmark(video.videoId),
        ),
      ),
    );
  }
}

/// Dedicated, full-featured YouTube Video Player Screen:
/// - Smooth 16:9 YouTube Player with all controls
/// - Fullscreen & landscape orientation handling
/// - Video Title, Creator details & verified badge
/// - Action Pills (Like, Bookmark, Share, Fullscreen)
/// - Course Description & Curriculum tags
/// - Up Next / Related Lectures playlist to continue watching
class _ELearningPlayPage extends StatefulWidget {
  final ELearningVideo video;
  final List<ELearningVideo> allVideos;
  final bool isBookmarked;
  final VoidCallback onBookmarkToggle;

  const _ELearningPlayPage({
    required this.video,
    required this.allVideos,
    required this.isBookmarked,
    required this.onBookmarkToggle,
  });

  @override
  State<_ELearningPlayPage> createState() => _ELearningPlayPageState();
}

class _ELearningPlayPageState extends State<_ELearningPlayPage> {
  late YoutubePlayerController _controller;
  late ELearningVideo _currentVideo;
  late bool _bookmarked;
  bool _isLiked = false;
  bool _isPlayerReady = false;
  bool _isManualLandscape = false;

  @override
  void initState() {
    super.initState();
    _currentVideo = widget.video;
    _bookmarked = widget.isBookmarked;
    _initController(_currentVideo.videoId);

    // Allow user to freely rotate device between portrait and landscape
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  void _initController(String videoId) {
    _controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: false,
        controlsVisibleAtStart: true,
        showLiveFullscreenButton: false, // We use custom rock-solid fullscreen toggle
        useHybridComposition: true,
        disableDragSeek: false,
      ),
    )..addListener(_onPlayerStateChange);
  }

  void _onPlayerStateChange() {
    if (_isPlayerReady && mounted) {
      setState(() {});
    }
  }

  void _switchVideo(ELearningVideo newVideo) {
    AppHaptics.light(context);
    setState(() {
      _currentVideo = newVideo;
      _controller.load(newVideo.videoId);
    });
  }

  void _toggleFullscreen(bool currentlyLandscape) {
    AppHaptics.light(context);
    if (currentlyLandscape) {
      _isManualLandscape = false;
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else {
      _isManualLandscape = true;
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    setState(() {});
  }

  void _seekRelative(int seconds) {
    AppHaptics.light(context);
    final current = _controller.value.position;
    final target = current + Duration(seconds: seconds);
    _controller.seekTo(target < Duration.zero ? Duration.zero : target);
  }

  @override
  void dispose() {
    _controller.removeListener(_onPlayerStateChange);
    _controller.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        final isLandscape =
            orientation == Orientation.landscape || _isManualLandscape;

        final playerWidget = YoutubePlayer(
          controller: _controller,
          showVideoProgressIndicator: true,
          progressIndicatorColor: const Color(0xFF2563EB),
          progressColors: const ProgressBarColors(
            playedColor: Color(0xFF2563EB),
            handleColor: Color(0xFF1D4ED8),
            bufferedColor: Color(0x662563EB),
            backgroundColor: Color(0x33000000),
          ),
          onReady: () {
            _isPlayerReady = true;
          },
          topActions: [
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () {
                if (isLandscape) {
                  _toggleFullscreen(true);
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _currentVideo.title,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          bottomActions: [
            const SizedBox(width: 8),
            CurrentPosition(),
            const SizedBox(width: 8),
            ProgressBar(
              isExpanded: true,
              colors: const ProgressBarColors(
                playedColor: Color(0xFF2563EB),
                handleColor: Color(0xFF1D4ED8),
                bufferedColor: Color(0x662563EB),
                backgroundColor: Color(0x33000000),
              ),
            ),
            const SizedBox(width: 8),
            RemainingDuration(),
            const SizedBox(width: 4),
            PlaybackSpeedButton(),
            IconButton(
              icon: Icon(
                isLandscape
                    ? Icons.fullscreen_exit_rounded
                    : Icons.fullscreen_rounded,
                color: Colors.white,
                size: 24,
              ),
              tooltip: isLandscape ? 'Exit Fullscreen' : 'Fullscreen',
              onPressed: () => _toggleFullscreen(isLandscape),
            ),
          ],
        );

        // A. FULLSCREEN LANDSCAPE VIEW (Edge-to-Edge immersion, zero portrait drop)
        if (isLandscape) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) {
                _toggleFullscreen(true);
              }
            },
            child: Scaffold(
              backgroundColor: Colors.black,
              body: SafeArea(
                top: false,
                bottom: false,
                left: false,
                right: false,
                child: Center(
                  child: playerWidget,
                ),
              ),
            ),
          );
        }

        // B. PORTRAIT VIEW WITH CONTROLS & CURRICULUM
        final screenWidth = MediaQuery.sizeOf(context).width;
        final playerHeight = screenWidth * 9 / 16;
        final relatedVideos = widget.allVideos
            .where((v) => v.videoId != _currentVideo.videoId)
            .toList();

        final isDark = Theme.of(context).brightness == Brightness.dark;

        return PopScope(
          canPop: true,
          child: Scaffold(
            backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8F9FD),
            appBar: AppBar(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              titleSpacing: 0,
              title: Text(
                _currentVideo.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    _bookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: _bookmarked
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF64748B),
                  ),
                  onPressed: () {
                    widget.onBookmarkToggle();
                    setState(() {
                      _bookmarked = !_bookmarked;
                    });
                  },
                ),
              ],
            ),
            body: Column(
              children: [
                // 1. YouTube Player Box
                Container(
                  color: Colors.black,
                  height: playerHeight,
                  width: double.infinity,
                  child: playerWidget,
                ),

                // 2. Playback Control Toolbar (-10s, Play/Pause, +10s, Fullscreen)
                _buildPlaybackToolbar(context, isLandscape),

                // 3. Video Details & Up Next Playlist
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Video Title
                      Text(
                        _currentVideo.title,
                        style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                          height: 1.3,
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Badges row
                      Row(
                        children: [
                          _buildPlayerBadge(
                            _currentVideo.duration,
                            Icons.schedule_rounded,
                            const Color(0xFF0284C7),
                            isDark ? const Color(0xFF0284C7).withValues(alpha: 0.18) : const Color(0xFFE0F2FE),
                          ),
                          const SizedBox(width: 8),
                          _buildPlayerBadge(
                            _currentVideo.level,
                            Icons.signal_cellular_alt_rounded,
                            const Color(0xFF059669),
                            isDark ? const Color(0xFF059669).withValues(alpha: 0.18) : const Color(0xFFD1FAE5),
                          ),
                          const SizedBox(width: 8),
                          _buildPlayerBadge(
                            _currentVideo.track.toUpperCase(),
                            Icons.code_rounded,
                            const Color(0xFF7C3AED),
                            isDark ? const Color(0xFF7C3AED).withValues(alpha: 0.18) : const Color(0xFFEDE9FE),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Creator / Channel Info Bar
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: const Color(0xFF2563EB),
                              child: Text(
                                (_currentVideo.creator ?? 'N')[0].toUpperCase(),
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        _currentVideo.creator ??
                                            'NoteVerse Educator',
                                        style: GoogleFonts.outfit(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 15,
                                        color: Color(0xFF2563EB),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Curated YouTube Course',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Like button
                            GestureDetector(
                              onTap: () {
                                AppHaptics.light(context);
                                setState(() => _isLiked = !_isLiked);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _isLiked
                                      ? (isDark ? const Color(0xFF1E3A8A) : const Color(0xFFEFF6FF))
                                      : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _isLiked
                                          ? Icons.thumb_up_rounded
                                          : Icons.thumb_up_outlined,
                                      size: 15,
                                      color: _isLiked
                                          ? const Color(0xFF2563EB)
                                          : const Color(0xFF64748B),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _isLiked ? 'Liked' : 'Like',
                                      style: GoogleFonts.outfit(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _isLiked
                                            ? (isDark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB))
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Description Box
                      if (_currentVideo.description != null &&
                          _currentVideo.description!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'About this lecture',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F1E4A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _currentVideo.description!,
                                style: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  color: const Color(0xFF475569),
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 20),

                      // Up Next Section
                      Text(
                        'Up Next in Curriculum',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F1E4A),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Up Next Video list
                      ...relatedVideos.map((v) => _buildUpNextItem(v)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlaybackToolbar(BuildContext context, bool isLandscape) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isPlaying = _controller.value.isPlaying;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // -10s Rewind
          _buildQuickActionBtn(
            icon: Icons.replay_10_rounded,
            label: '-10s',
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
            onTap: () => _seekRelative(-10),
          ),
          // Play / Pause
          _buildQuickActionBtn(
            icon: isPlaying
                ? Icons.pause_circle_filled_rounded
                : Icons.play_circle_fill_rounded,
            label: isPlaying ? 'Pause' : 'Play',
            color: const Color(0xFF2563EB),
            onTap: () {
              AppHaptics.light(context);
              if (isPlaying) {
                _controller.pause();
              } else {
                _controller.play();
              }
              setState(() {});
            },
          ),
          // +10s Forward
          _buildQuickActionBtn(
            icon: Icons.forward_10_rounded,
            label: '+10s',
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
            onTap: () => _seekRelative(10),
          ),
          // Fullscreen Toggle
          _buildQuickActionBtn(
            icon: Icons.fullscreen_rounded,
            label: 'Fullscreen',
            color: isDark ? Colors.white : const Color(0xFF0F1E4A),
            onTap: () => _toggleFullscreen(isLandscape),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color color = const Color(0xFF334155),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 23, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerBadge(
    String label,
    IconData icon,
    Color fg,
    Color bg,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpNextItem(ELearningVideo video) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _switchVideo(video),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: video.thumbnailUrl,
                    width: 70,
                    height: 52,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 70,
                      height: 52,
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFEEF2F6),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 70,
                      height: 52,
                      color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFEE2E2),
                      child: const Icon(
                        Icons.play_circle_fill_rounded,
                        color: Colors.red,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${video.creator ?? 'ClassDeck'} • ${video.duration}',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.play_arrow_rounded,
                  size: 22,
                  color: Color(0xFF2563EB),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
