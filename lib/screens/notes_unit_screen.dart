import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/subject_item.dart';
import '../providers/theme_provider.dart';
import '../utils/app_haptics.dart';
import 'notes_files_screen.dart';

/// Step 2 — Unit grid (1…5) for the selected subject.
class NotesUnitScreen extends StatelessWidget {
  final String course;
  final int semester;
  final SubjectItem subject;

  const NotesUnitScreen({
    super.key,
    required this.course,
    required this.semester,
    required this.subject,
  });

  static const _units = <_UnitMeta>[
    _UnitMeta(
      1,
      'Introduction',
      Icons.lightbulb_outline_rounded,
      Color(0xFFE3F2FD),
    ),
    _UnitMeta(2, 'Core ideas', Icons.account_tree_outlined, Color(0xFFF3E5F5)),
    _UnitMeta(3, 'Practice', Icons.fitness_center_rounded, Color(0xFFE8F5E9)),
    _UnitMeta(4, 'Applications', Icons.apps_rounded, Color(0xFFFFF3E0)),
    _UnitMeta(5, 'Review', Icons.school_outlined, Color(0xFFE0F7FA)),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          subject.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.02,
          ),
          itemCount: _units.length,
          itemBuilder: (context, index) {
            final meta = _units[index];
            return _UnitCard(
              meta: meta,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => NotesFilesScreen(
                      course: course,
                      semester: semester,
                      subjectId: subject.id,
                      subjectName: subject.name,
                      unit: meta.number,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _UnitMeta {
  final int number;
  final String subtitle;
  final IconData icon;
  final Color tint;

  const _UnitMeta(this.number, this.subtitle, this.icon, this.tint);
}

class _UnitCard extends StatelessWidget {
  final _UnitMeta meta;
  final VoidCallback onTap;

  const _UnitCard({required this.meta, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          AppHaptics.selection(context);
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: cs.outline.withValues(alpha: 0.12)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? ThemeProvider.brandPrimary.withValues(alpha: 0.15)
                        : meta.tint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    meta.icon,
                    size: 26,
                    color: isDark ? const Color(0xFF60A5FA) : ThemeProvider.brandPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Unit ${meta.number}',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  meta.subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: cs.onSurface.withValues(alpha: 0.5),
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
