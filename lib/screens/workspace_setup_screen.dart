import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app/app_shell.dart';
import '../providers/user_provider.dart';
import '../utils/app_haptics.dart';
import 'faculty/faculty_app_shell.dart';

class WorkspaceSetupScreen extends StatefulWidget {
  final AppRole targetRole;

  const WorkspaceSetupScreen({
    super.key,
    this.targetRole = AppRole.faculty,
  });

  @override
  State<WorkspaceSetupScreen> createState() => _WorkspaceSetupScreenState();
}

class _WorkspaceSetupScreenState extends State<WorkspaceSetupScreen> {
  int _completedStep = 0;
  bool _isReady = false;

  final List<String> _steps = const [
    'Verifying account',
    'Fetching permissions',
    'Preparing dashboard',
    'Finalizing setup',
  ];

  @override
  void initState() {
    super.initState();
    _startSetupSequence();
  }

  Future<void> _startSetupSequence() async {
    for (int i = 1; i <= _steps.length; i++) {
      await Future.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;
      setState(() => _completedStep = i);
      AppHaptics.light(context);
    }

    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() => _isReady = true);
    AppHaptics.heavy(context);
  }

  void _onGoToDashboard() {
    AppHaptics.medium(context);
    if (widget.targetRole == AppRole.faculty) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => const FacultyAppShell(),
          transitionsBuilder: (_, a, _, c) =>
              FadeTransition(opacity: a, child: c),
          transitionDuration: const Duration(milliseconds: 350),
        ),
        (route) => false,
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => const AppShell(),
          transitionsBuilder: (_, a, _, c) =>
              FadeTransition(opacity: a, child: c),
          transitionDuration: const Duration(milliseconds: 350),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFE),
      body: Stack(
        children: [
          // Pastel background discs
          Positioned(
            top: -50,
            left: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE3F2FD).withValues(alpha: 0.55),
              ),
            ),
          ),
          Positioned(
            bottom: 60,
            right: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE8F0FE).withValues(alpha: 0.5),
              ),
            ),
          ),

          SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              child: _isReady ? _buildReadyState() : _buildSettingUpState(),
            ),
          ),
        ],
      ),
    );
  }

  // State 1: Setting up workspace with spinner and steps checklist
  Widget _buildSettingUpState() {
    return Padding(
      key: const ValueKey('setting_up'),
      padding: const EdgeInsets.symmetric(horizontal: 28.0),
      child: Column(
        children: [
          const Spacer(flex: 3),

          // Glowing Spinner
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.15),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Center(
              child: SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(
                  strokeWidth: 3.6,
                  color: Color(0xFF2563EB),
                ),
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Title & Subtitle matching image
          Text(
            'Setting up your workspace',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F1E4A),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Almost there...',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF64748B),
            ),
          ),

          const SizedBox(height: 42),

          // Progress Checklist Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0x0A000000),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: List.generate(_steps.length, (index) {
                final isDone = index < _completedStep;
                final isCurrent = index == _completedStep;

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index < _steps.length - 1 ? 16.0 : 0.0,
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDone
                              ? const Color(0xFF10B981)
                              : (isCurrent
                                  ? const Color(0xFFEFF6FF)
                                  : const Color(0xFFF1F5F9)),
                          border: Border.all(
                            color: isDone
                                ? const Color(0xFF10B981)
                                : (isCurrent
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFFCBD5E1)),
                            width: 1.8,
                          ),
                        ),
                        child: Center(
                          child: isDone
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : (isCurrent
                                  ? const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF2563EB),
                                      ),
                                    )
                                  : null),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        _steps[index],
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: isDone || isCurrent
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isDone
                              ? const Color(0xFF0F1E4A)
                              : (isCurrent
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF94A3B8)),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),

          const Spacer(flex: 4),
        ],
      ),
    );
  }

  // State 2: Welcome to ClassDeck! Your workspace is ready.
  Widget _buildReadyState() {
    return Padding(
      key: const ValueKey('ready_state'),
      padding: const EdgeInsets.symmetric(horizontal: 28.0),
      child: Column(
        children: [
          const Spacer(flex: 3),

          // Big Glowing Green Checkmark Circle
          Container(
            width: 124,
            height: 124,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF10B981).withValues(alpha: 0.14),
            ),
            child: Center(
              child: Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF10B981),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF10B981).withValues(alpha: 0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 54,
                ),
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Title & Subtitle matching image
          Text(
            'Welcome to\nClassDeck!',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F1E4A),
              height: 1.2,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Your workspace is ready.',
            style: GoogleFonts.outfit(
              fontSize: 15.5,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF64748B),
            ),
          ),

          const Spacer(flex: 4),

          // "Go to Dashboard" Blue Button
          Padding(
            padding: const EdgeInsets.only(bottom: 36),
            child: Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(27),
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _onGoToDashboard,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(27),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Go to Dashboard',
                      style: GoogleFonts.outfit(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
