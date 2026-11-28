import 'package:flutter/material.dart';

import '../providers/theme_provider.dart';

/// Non-notes tiles (Assignment, Syllabus, Date Sheet, Time Table) until backend content is wired.
class ResourcePlaceholderScreen extends StatelessWidget {
  final String title;
  final String description;

  const ResourcePlaceholderScreen({
    super.key,
    required this.title,
    this.description =
        'This section will list materials from your faculty soon. Check back later or upload from the Upload tab.',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: cs.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: ThemeProvider.brandPrimary.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_empty_rounded,
                  size: 56,
                  color: ThemeProvider.brandPrimary,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Coming soon',
                style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                description,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurface.withOpacity(0.68),
                      height: 1.45,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
