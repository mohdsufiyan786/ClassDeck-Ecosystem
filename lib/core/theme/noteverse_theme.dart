import 'package:flutter/material.dart';

/// Executive SaaS Design System for NoteVerse & Faculty Workspace.
class NoteverseTheme {
  NoteverseTheme._();

  // Primary Palette
  static const Color brandPrimary = Color(0xFF4F46E5); // Vibrant Indigo
  static const Color brandPrimaryDark = Color(0xFF3730A3);
  static const Color brandAccent = Color(0xFFF59E0B); // Radiant Amber

  // Functional Accents
  static const Color emerald = Color(0xFF10B981); // Success / Approvals
  static const Color rose = Color(0xFFF43F5E); // Rejections / Errors
  static const Color cyan = Color(0xFF06B6D4); // Info / Secondary
  static const Color violet = Color(0xFF8B5CF6); // Resources
  static const Color orange = Color(0xFFFB923C); // PYQs

  // Semantic aliases for consistency
  static const Color functionalEmerald = emerald;
  static const Color functionalRose = rose;
  static const Color functionalAmber = brandAccent;

  // Neutrals - Light Mode
  static const Color lightBg = Color(0xFFF8FAFC); // Slate 50
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightContainer = Color(0xFFF1F5F9); // Slate 100
  static const Color lightText = Color(0xFF0F172A); // Slate 900
  static const Color lightTextMuted = Color(0xFF64748B); // Slate 500
  static const Color lightBorder = Color(0xFFE2E8F0); // Slate 200

  // Neutrals - Dark Mode
  static const Color darkBg = Color(0xFF0B0F19); // Midnight Obsidian
  static const Color darkCard = Color(0xFF111827); // Gray 900
  static const Color darkContainer = Color(0xFF1F2937); // Gray 800
  static const Color darkText = Color(0xFFF8FAFC); // Slate 50
  static const Color darkTextMuted = Color(0xFF94A3B8); // Slate 400
  static const Color darkBorder = Color(0xFF374151); // Gray 700
}
