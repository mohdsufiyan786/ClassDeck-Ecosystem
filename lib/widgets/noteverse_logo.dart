import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ultra-sharp, modern ClassDeck brand emblem.
class NoteVerseLogo extends StatelessWidget {
  final double size;
  final bool isDark;
  final bool showText;
  final bool showTagline;

  const NoteVerseLogo({
    super.key,
    this.size = 84,
    this.isDark = false,
    this.showText = true,
    this.showTagline = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 3D ClassDeck Brand Emblem
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1565C0).withValues(alpha: isDark ? 0.35 : 0.16),
                blurRadius: size * 0.22,
                offset: Offset(0, size * 0.08),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/logo_classdeck.png',
              width: size,
              height: size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
        if (showText) ...[
          const SizedBox(height: 12),
          Text(
            'ClassDeck',
            style: GoogleFonts.outfit(
              fontSize: size * 0.42,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF0F1E4A),
              letterSpacing: -0.5,
            ),
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: 6),
          Text(
            'Your Study Buddy',
            style: GoogleFonts.outfit(
              fontSize: size * 0.17,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.85)
                  : const Color(0xFF64748B),
              letterSpacing: 0.1,
            ),
          ),
        ],
      ],
    );
  }
}

