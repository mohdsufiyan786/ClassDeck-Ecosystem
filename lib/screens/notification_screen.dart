import '../models/note_doc.dart';
import 'note_pdf_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_notification.dart';
import '../providers/theme_provider.dart';
import '../services/notifications_repository.dart';

String _formatPickerRowDate(DateTime d) {
  const months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day.toString().padLeft(2, '0')}-${months[d.month - 1]}-${d.year}';
}

String _formatNoticeCardDate(DateTime d) {
  const months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[d.month - 1]} ${d.day}';
}

enum _NotifTab { all, notice, circular }

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final _repo = NotificationsRepository();
  _NotifTab _tab = _NotifTab.all;
  late DateTime _rangeStart;
  late DateTime _rangeEnd;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _rangeEnd = DateTime(now.year, now.month, now.day);
    _rangeStart = _rangeEnd.subtract(const Duration(days: 30));
    WidgetsBinding.instance.addPostFrameCallback((_) => _markAllRead());
  }

  Future<void> _markAllRead() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _repo.markAllRead(uid);
  }

  bool _dateInRange(DateTime at) {
    final d = DateTime(at.year, at.month, at.day);
    return !d.isBefore(_rangeStart) && !d.isAfter(_rangeEnd);
  }

  List<AppNotification> _applyFilters(List<AppNotification> raw) {
    return raw.where((n) {
      if (!_dateInRange(n.createdAt)) return false;
      switch (_tab) {
        case _NotifTab.all:
          return true;
        case _NotifTab.notice:
          return n.kind != AppNotificationKind.circular;
        case _NotifTab.circular:
          return n.kind == AppNotificationKind.circular;
      }
    }).toList();
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _rangeStart,
      firstDate: DateTime(2020),
      lastDate: _rangeEnd,
    );
    if (picked != null) {
      setState(() {
        _rangeStart = DateTime(picked.year, picked.month, picked.day);
        if (_rangeStart.isAfter(_rangeEnd)) _rangeEnd = _rangeStart;
      });
    }
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _rangeEnd,
      firstDate: _rangeStart,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _rangeEnd = DateTime(picked.year, picked.month, picked.day);
        if (_rangeEnd.isBefore(_rangeStart)) _rangeStart = _rangeEnd;
      });
    }
  }

  void _openDetail(AppNotification n) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final cs = theme.colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ThemeProvider.brandPrimary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      n.kindLabel,
                      style: const TextStyle(
                        color: ThemeProvider.brandPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatNoticeCardDate(n.createdAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurface.withOpacity(0.55),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                n.title.isEmpty ? 'Update' : n.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (n.body.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  n.body,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    height: 1.45,
                    color: cs.onSurface.withOpacity(0.88),
                  ),
                ),
              ],
              if (n.pdfUrl != null && n.pdfUrl!.isNotEmpty) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: ThemeProvider.brandPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      final note = NoteDoc(
                        id: n.id,
                        title: n.title,
                        subject: n.subjectName ?? 'Material',
                        subjectId: '',
                        unit: '0',
                        category: n.category ?? 'notice',
                        course: '',
                        semester: 0,
                        uploaderUid: '',
                        uploaderName: 'Faculty / Admin',
                        pdfUrl: n.pdfUrl!,
                        supabaseUrl: n.pdfUrl!,
                        createdAt: n.createdAt,
                        status: 'published',
                      );
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => NotePdfScreen(note: note),
                        ),
                      );
                    },
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
                    label: const Text(
                      'Open PDF Document',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: ThemeProvider.brandPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        centerTitle: true,
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: cs.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: uid.isEmpty
          ? Center(
              child: Text(
                'Sign in to see notifications.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: cs.onSurface.withOpacity(0.65),
                ),
              ),
            )
          : StreamBuilder<List<AppNotification>>(
              stream: _repo.watchAllForUser(uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  final err = '${snapshot.error}';
                  final denied = err.contains('permission-denied');
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        denied
                            ? 'Notifications could not load (permission denied).\n\n'
                                  '• App Firebase project: ${Firebase.app().options.projectId}\n'
                                  'Console mein yahi project kholo → Firestore → Rules → '
                                  'poori firestore.rules paste → Publish.\n\n'
                                  '• Collection name: notifications (root). Har doc mein '
                                  'field uid (string) = logged-in user ka UID.\n\n'
                                  '• App reinstall / clear data ke baad dubara try karo.'
                            : err,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: denied
                              ? cs.error
                              : cs.onSurface.withOpacity(0.85),
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final filtered = _applyFilters(snapshot.data!);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: _TabChip(
                              label: 'All',
                              selected: _tab == _NotifTab.all,
                              onTap: () => setState(() => _tab = _NotifTab.all),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _TabChip(
                              label: 'Notice',
                              selected: _tab == _NotifTab.notice,
                              onTap: () =>
                                  setState(() => _tab = _NotifTab.notice),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _TabChip(
                              label: 'Circular',
                              selected: _tab == _NotifTab.circular,
                              onTap: () =>
                                  setState(() => _tab = _NotifTab.circular),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _DateField(
                              label: 'Start Date:',
                              value: _formatPickerRowDate(_rangeStart),
                              onTap: _pickStart,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _DateField(
                              label: 'End Date:',
                              value: _formatPickerRowDate(_rangeEnd),
                              onTap: _pickEnd,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  'No notifications in this range.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: cs.onSurface.withOpacity(0.55),
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, i) {
                                return _NotificationCard(
                                  notification: filtered[i],
                                  onTap: () => _openDetail(filtered[i]),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? ThemeProvider.brandPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? ThemeProvider.brandPrimary
                  : ThemeProvider.brandPrimary.withOpacity(0.45),
              width: 1.2,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : ThemeProvider.brandPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface.withOpacity(0.65),
          ),
        ),
        const SizedBox(height: 6),
        Material(
          color: cs.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.outline.withOpacity(0.12)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: cs.onSurface.withOpacity(0.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationCard({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final preview = notification.body.trim();
    final snippet = preview.length > 80
        ? '${preview.substring(0, 80)}…'
        : preview;

    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.outline.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withOpacity(0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  decoration: const BoxDecoration(
                    color: ThemeProvider.brandPrimary,
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(15),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.notifications_none_rounded,
                          color: ThemeProvider.brandPrimary,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                notification.title.isEmpty
                                    ? 'Update'
                                    : notification.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: cs.onSurface,
                                ),
                              ),
                              if (snippet.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  snippet,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    height: 1.35,
                                    color: cs.onSurface.withOpacity(0.72),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Text(
                                _formatNoticeCardDate(notification.createdAt),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: cs.onSurface.withOpacity(0.5),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              notification.kindLabel,
                              style: const TextStyle(
                                color: ThemeProvider.brandPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: cs.onSurface.withOpacity(0.35),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
