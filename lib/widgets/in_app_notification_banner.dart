import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../models/app_notification.dart';
import '../models/note_doc.dart';
import '../providers/theme_provider.dart';
import '../screens/note_pdf_screen.dart';
import '../screens/notification_screen.dart';

/// Interactive, modern floating banner that displays at the top of the app
/// whenever a new note, assignment, or notice arrives in real-time.
class InAppNotificationBanner {
  static OverlayEntry? _currentEntry;
  static Timer? _dismissTimer;

  static void show({
    required AppNotification notification,
    String? senderName,
    String? course,
    int? semester,
  }) {
    final overlayState = rootNavigatorKey.currentState?.overlay;
    if (overlayState == null) return;

    // Dismiss existing banner before showing the new one
    dismiss();

    // Trigger subtle haptic buzz
    HapticFeedback.mediumImpact();

    _currentEntry = OverlayEntry(
      builder: (context) => _BannerWidget(
        notification: notification,
        senderName: senderName,
        course: course,
        semester: semester,
        onDismiss: dismiss,
        onTap: () {
          dismiss();
          _openNotificationTarget(notification);
        },
      ),
    );

    overlayState.insert(_currentEntry!);

    // Auto dismiss after 5.5 seconds
    _dismissTimer = Timer(const Duration(milliseconds: 5500), () {
      dismiss();
    });
  }

  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _currentEntry?.remove();
    _currentEntry = null;
  }

  static void _openNotificationTarget(AppNotification n) {
    final navContext = rootNavigatorKey.currentContext;
    if (navContext == null) return;

    if (n.pdfUrl != null && n.pdfUrl!.trim().isNotEmpty) {
      final note = NoteDoc(
        id: n.id,
        title: n.title,
        subject: n.subjectName ?? 'Material',
        subjectId: '',
        unit: '0',
        category: n.category ?? 'notes',
        course: '',
        semester: 0,
        uploaderUid: '',
        uploaderName: 'Faculty / Admin',
        pdfUrl: n.pdfUrl!,
        supabaseUrl: n.pdfUrl!,
        createdAt: n.createdAt,
        status: 'published',
      );

      Navigator.of(navContext).push(
        MaterialPageRoute(builder: (_) => NotePdfScreen(note: note)),
      );
    } else {
      Navigator.of(navContext).push(
        MaterialPageRoute(builder: (_) => const NotificationScreen()),
      );
    }
  }
}

class _BannerWidget extends StatefulWidget {
  final AppNotification notification;
  final String? senderName;
  final String? course;
  final int? semester;
  final VoidCallback onDismiss;
  final VoidCallback onTap;

  const _BannerWidget({
    required this.notification,
    this.senderName,
    this.course,
    this.semester,
    required this.onDismiss,
    required this.onTap,
  });

  @override
  State<_BannerWidget> createState() => _BannerWidgetState();
}

class _BannerWidgetState extends State<_BannerWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<Offset> _offsetAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _offsetAnim = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    ));

    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleDismiss() async {
    await _animController.reverse();
    widget.onDismiss();
  }

  IconData _getCategoryIcon(AppNotificationKind kind) {
    switch (kind) {
      case AppNotificationKind.notes:
        return Icons.menu_book_rounded;
      case AppNotificationKind.assignment:
        return Icons.assignment_turned_in_rounded;
      case AppNotificationKind.syllabus:
        return Icons.auto_stories_rounded;
      case AppNotificationKind.circular:
        return Icons.campaign_rounded;
      case AppNotificationKind.notice:
        return Icons.notifications_active_rounded;
    }
  }

  Color _getCategoryColor(AppNotificationKind kind) {
    switch (kind) {
      case AppNotificationKind.notes:
        return const Color(0xFF6366F1); // Indigo
      case AppNotificationKind.assignment:
        return const Color(0xFFF59E0B); // Amber
      case AppNotificationKind.syllabus:
        return const Color(0xFF10B981); // Emerald
      case AppNotificationKind.circular:
        return const Color(0xFFEC4899); // Pink
      case AppNotificationKind.notice:
        return ThemeProvider.brandPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final catColor = _getCategoryColor(widget.notification.kind);
    final catIcon = _getCategoryIcon(widget.notification.kind);

    final title = widget.notification.title.isNotEmpty
        ? widget.notification.title
        : 'New Update';
    final body = widget.notification.body;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: SlideTransition(
            position: _offsetAnim,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Dismissible(
                key: ValueKey(widget.notification.id),
                direction: DismissDirection.up,
                onDismissed: (_) => widget.onDismiss(),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onTap,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: catColor.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: catColor.withValues(alpha: 0.15),
                            blurRadius: 18,
                            spreadRadius: 2,
                            offset: const Offset(0, 6),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Category Icon Box
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              catIcon,
                              color: catColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Text Content
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: catColor.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        widget.notification.kindLabel.toUpperCase(),
                                        style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                          color: catColor,
                                        ),
                                      ),
                                    ),
                                    if (widget.course != null &&
                                        widget.course!.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        widget.semester != null &&
                                                widget.semester! > 0
                                            ? '${widget.course} • Sem ${widget.semester}'
                                            : widget.course!,
                                        style: GoogleFonts.outfit(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.black54,
                                        ),
                                      ),
                                    ],
                                    const Spacer(),
                                    GestureDetector(
                                      onTap: _handleDismiss,
                                      child: Padding(
                                        padding: const EdgeInsets.only(left: 4),
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: isDark
                                              ? Colors.white54
                                              : Colors.black38,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? Colors.white60
                                          : Colors.black54,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
