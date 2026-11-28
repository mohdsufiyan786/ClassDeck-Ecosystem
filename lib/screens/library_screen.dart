import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/shell_navigation_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/notifications_repository.dart';
import '../utils/app_haptics.dart';
import 'developer_menu_screen.dart';
import 'e_learning_screen.dart';
import 'notification_screen.dart';
import 'notes_subject_screen.dart';
import 'assignments_screen.dart';
import 'pyqs_screen.dart';
import 'syllabus_screen.dart';
import 'timetable_screen.dart';

/// NoteVerse Library home: fully structured dashboard-like home screen.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _notifRepo = NotificationsRepository();
  int _secretTaps = 0;
  DateTime? _lastSecretTap;

  void _onHeaderSecretTap() {
    final now = DateTime.now();
    if (_lastSecretTap != null &&
        now.difference(_lastSecretTap!) > const Duration(seconds: 2)) {
      _secretTaps = 0;
    }
    _lastSecretTap = now;
    _secretTaps++;
    if (_secretTaps >= 7) {
      _secretTaps = 0;
      AppHaptics.heavy(context);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const DeveloperMenuScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final user = context.watch<UserProvider>().user;
    final profileOk = context.watch<UserProvider>().isProfileComplete;

    if (user == null || !profileOk) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Complete your profile to use the Library.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: cs.onSurface.withOpacity(0.72),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final name = user.name.trim().isNotEmpty ? user.name : 'Student';
    final course = user.course.trim().isNotEmpty ? user.course : 'Course';
    final sem = user.semester.clamp(1, 8);
    final authUser = FirebaseAuth.instance.currentUser;
    final photoUrl = authUser?.photoURL;
    final uid = authUser?.uid ?? '';

    final tiles = <_GridTile>[
      _GridTile(
        label: 'Notes',
        subtitle: 'By subject & unit',
        icon: Icons.note_alt_rounded,
        accent: ThemeProvider.brandPrimary,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => NotesSubjectScreen(course: course, semester: sem),
            ),
          );
        },
      ),
      _GridTile(
        label: 'Assignment',
        subtitle: 'Tasks & deadlines',
        icon: Icons.assignment_turned_in_rounded,
        accent: const Color(0xFF5C6BC0),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AssignmentsScreen(course: course, semester: sem),
            ),
          );
        },
      ),
      _GridTile(
        label: 'Syllabus',
        subtitle: 'Course outline',
        icon: Icons.list_alt_rounded,
        accent: const Color(0xFF00897B),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SyllabusScreen(course: course, semester: sem),
            ),
          );
        },
      ),
      _GridTile(
        label: 'E-Learning',
        subtitle: 'YouTube lab',
        icon: Icons.play_circle_outline_rounded,
        accent: const Color(0xFFE53935),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ELearningScreen(course: course, semester: sem),
            ),
          );
        },
      ),
      _GridTile(
        label: 'PYQs',
        subtitle: 'Previous year papers',
        icon: Icons.quiz_outlined,
        accent: const Color(0xFFFB8C00),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PyqsScreen(course: course, semester: sem),
            ),
          );
        },
      ),
      _GridTile(
        label: 'Time Table',
        subtitle: 'Weekly schedule',
        icon: Icons.schedule_rounded,
        accent: const Color(0xFF8E24AA),
        onTap: () {
          AppHaptics.light(context);
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TimeTableScreen(course: course, semester: sem),
            ),
          );
        },
      ),
    ];

    final unreadStream = uid.isEmpty
        ? Stream<int>.value(0)
        : _notifRepo.watchUnreadCount(uid);

    final quickActions = <_QuickActionTile>[
      _QuickActionTile(
        label: 'Notes',
        subtitle: 'Open subjects',
        icon: Icons.note_alt_rounded,
        accent: ThemeProvider.brandPrimary,
        onTap: tiles[0].onTap,
      ),
      _QuickActionTile(
        label: 'AI Lab',
        subtitle: 'Smart revision',
        icon: Icons.auto_awesome_rounded,
        accent: const Color(0xFF7E57C2),
        onTap: () => context.read<ShellNavigationProvider>().goToTab(1),
      ),
      _QuickActionTile(
        label: 'Upload',
        subtitle: 'Share files',
        icon: Icons.file_upload_outlined,
        accent: const Color(0xFF00897B),
        onTap: () => context.read<ShellNavigationProvider>().goToTab(2),
      ),
      _QuickActionTile(
        label: 'Alerts',
        subtitle: 'Check updates',
        icon: Icons.notifications_active_outlined,
        accent: const Color(0xFFE53935),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const NotificationScreen()),
          );
        },
      ),
    ];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: GestureDetector(
                  onTap: _onHeaderSecretTap,
                  behavior: HitTestBehavior.translucent,
                  child: _HeaderCard(
                    userName: name,
                    courseLine: '$course · Sem $sem',
                    subtitle: 'Your learning dashboard',
                    photoUrl: photoUrl,
                    unreadStream: unreadStream,
                    onNotificationsTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NotificationScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: _SearchAndActionBar(
                  onPrimaryTap: quickActions[0].onTap,
                  onSecondaryTap: () =>
                      context.read<ShellNavigationProvider>().goToTab(1),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: StreamBuilder<int>(
                  stream: unreadStream,
                  builder: (context, snapshot) {
                    final unread = snapshot.data ?? 0;
                    return _TodayOverview(
                      semester: sem,
                      unreadCount: unread,
                      moduleCount: tiles.length,
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                child: _SectionHeader(
                  title: 'Quick actions',
                  subtitle: 'Most used shortcuts',
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _QuickActionsGrid(actions: quickActions),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: _SectionHeader(
                  title: 'Resources',
                  subtitle: '$course · Semester $sem',
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.95,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _HomeGridCard(tile: tiles[index]),
                  childCount: tiles.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurface.withOpacity(0.56),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _SearchAndActionBar extends StatelessWidget {
  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;

  const _SearchAndActionBar({
    required this.onPrimaryTap,
    required this.onSecondaryTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outline.withOpacity(0.1)),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onPrimaryTap,
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Icon(
                      Icons.search_rounded,
                      size: 21,
                      color: cs.onSurface.withOpacity(0.55),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Open notes quickly',
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurface.withOpacity(0.58),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onSecondaryTap,
            borderRadius: BorderRadius.circular(14),
            child: Ink(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: ThemeProvider.brandPrimary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: ThemeProvider.brandPrimary,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TodayOverview extends StatelessWidget {
  final int semester;
  final int unreadCount;
  final int moduleCount;

  const _TodayOverview({
    required this.semester,
    required this.unreadCount,
    required this.moduleCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            icon: Icons.school_rounded,
            label: 'Semester',
            value: '$semester',
            accent: ThemeProvider.brandPrimary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            icon: Icons.dashboard_customize_rounded,
            label: 'Modules',
            value: '$moduleCount',
            accent: const Color(0xFF00897B),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            icon: Icons.notifications_active_outlined,
            label: 'Alerts',
            value: unreadCount > 99 ? '99+' : '$unreadCount',
            accent: const Color(0xFFE53935),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outline.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: cs.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: cs.onSurface.withOpacity(0.58),
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String userName;
  final String courseLine;
  final String subtitle;
  final String? photoUrl;
  final Stream<int> unreadStream;
  final VoidCallback onNotificationsTap;

  const _HeaderCard({
    required this.userName,
    required this.courseLine,
    required this.subtitle,
    required this.photoUrl,
    required this.unreadStream,
    required this.onNotificationsTap,
  });

  String get _initial {
    final t = userName.trim();
    if (t.isEmpty) return '?';
    return t[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ThemeProvider.brandPrimary.withOpacity(0.92),
            const Color(0xFF3B82F6),
            ThemeProvider.brandPrimary.withOpacity(0.88),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: ThemeProvider.brandPrimary.withOpacity(0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -18,
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ),
          Positioned(
            right: 34,
            bottom: -28,
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ),
          Positioned(
            right: 14,
            top: 56,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.white.withOpacity(0.16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bolt_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    'AI ready',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.92),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: Colors.white.withOpacity(0.22),
                foregroundImage: photoUrl != null && photoUrl!.trim().isNotEmpty
                    ? CachedNetworkImageProvider(photoUrl!.trim())
                    : null,
                child: photoUrl == null || photoUrl!.trim().isEmpty
                    ? Text(
                        _initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 22,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF7CFFB2),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Welcome back',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.88),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                        letterSpacing: 0.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      courseLine,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                    color: Colors.white.withOpacity(0.78),
                    fontWeight: FontWeight.w400,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: onNotificationsTap,
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 46,
                    height: 46,
                    child: StreamBuilder<int>(
                      stream: unreadStream,
                      builder: (context, snapshot) {
                        final unread = snapshot.data ?? 0;
                        return Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            const Icon(
                              Icons.notifications_outlined,
                              color: Colors.white,
                              size: 24,
                            ),
                            if (unread > 0)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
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

class _GridTile {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  _GridTile({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });
}

class _QuickActionTile {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  _QuickActionTile({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });
}

class _QuickActionCard extends StatelessWidget {
  final _QuickActionTile tile;

  const _QuickActionCard({required this.tile});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: tile.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: 92,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tile.accent.withOpacity(0.22)),
            boxShadow: [
              BoxShadow(
                color: tile.accent.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tile.accent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(tile.icon, color: tile.accent, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tile.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tile.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cs.onSurface.withOpacity(0.52),
                        fontWeight: FontWeight.w500,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  final List<_QuickActionTile> actions;

  const _QuickActionsGrid({required this.actions});

  @override
  Widget build(BuildContext context) {
    if (actions.length < 4) {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _QuickActionCard(tile: actions[0])),
            const SizedBox(width: 10),
            Expanded(child: _QuickActionCard(tile: actions[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _QuickActionCard(tile: actions[2])),
            const SizedBox(width: 10),
            Expanded(child: _QuickActionCard(tile: actions[3])),
          ],
        ),
      ],
    );
  }
}

class _HomeGridCard extends StatelessWidget {
  final _GridTile tile;

  const _HomeGridCard({required this.tile});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: tile.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tile.accent.withOpacity(0.045),
                cs.surface,
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(color: cs.outline.withOpacity(0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tile.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(tile.icon, color: tile.accent, size: 26),
              ),
              const Spacer(),
              Text(
                tile.label,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  letterSpacing: 0.1,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tile.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurface.withOpacity(0.52),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Text(
                    'Open',
                    style: TextStyle(
                      fontSize: 12,
                      color: tile.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: tile.accent,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
