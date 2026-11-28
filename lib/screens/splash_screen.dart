import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/app_shell.dart';
import '../main.dart';
import '../providers/user_provider.dart';
import 'faculty/faculty_app_shell.dart';
import 'faculty/faculty_pending_screen.dart';
import 'faculty/faculty_verification_screen.dart';
import 'onboarding_screen.dart';
import 'student_setup_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _startAppFlow();
  }

  Future<void> _startAppFlow() async {
    // Show clean white splash screen for 1.4s while services initialize in background
    await Future.wait([
      Future.delayed(const Duration(milliseconds: 1400)),
      coreServicesInitFuture,
    ]);
    if (!mounted) return;

    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser != null) {
      await context.read<UserProvider>().loadCurrentUser();
      if (!mounted) return;
      final user = context.read<UserProvider>().user;
      if (user != null) {
        if (user.isAdmin) {
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (_, _, _) => const FacultyAppShell(),
              transitionsBuilder: (_, a, _, c) =>
                  FadeTransition(opacity: a, child: c),
              transitionDuration: const Duration(milliseconds: 400),
            ),
          );
          return;
        } else if (user.isFaculty) {
          Widget target;
          if (user.isFacultyVerified) {
            target = const FacultyAppShell();
          } else if (user.isFacultyPending) {
            target = const FacultyPendingScreen();
          } else {
            target = const FacultyVerificationScreen();
          }
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (_, _, _) => target,
              transitionsBuilder: (_, a, _, c) =>
                  FadeTransition(opacity: a, child: c),
              transitionDuration: const Duration(milliseconds: 400),
            ),
          );
          return;
        } else if (context.read<UserProvider>().isProfileComplete) {
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (_, _, _) => const AppShell(),
              transitionsBuilder: (_, a, _, c) =>
                  FadeTransition(opacity: a, child: c),
              transitionDuration: const Duration(milliseconds: 400),
            ),
          );
          return;
        } else {
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (_, _, _) => const StudentSetupScreen(),
              transitionsBuilder: (_, a, _, c) =>
                  FadeTransition(opacity: a, child: c),
              transitionDuration: const Duration(milliseconds: 400),
            ),
          );
          return;
        }
      }
    }

    // New or unauthenticated user goes straight to Onboarding
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const OnboardingScreen(),
        transitionsBuilder: (_, a, _, c) =>
            FadeTransition(opacity: a, child: c),
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFE),
      body: Stack(
        children: [
          // Ambient soft glowing background discs
          Positioned(
            top: -60,
            left: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE3F2FD).withValues(alpha: 0.55),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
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

          // Central Brand Content
          SafeArea(
            child: SizedBox.expand(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),

                  // 3D ClassDeck Brand Logo
                  Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1565C0).withValues(alpha: 0.18),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/logo_classdeck.png',
                        width: 130,
                        height: 130,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // App Title: "ClassDeck"
                  Text(
                    'ClassDeck',
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F1E4A),
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Tagline: "Your Study Buddy"
                  const Text(
                    'Your Study Buddy',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                      letterSpacing: 0.2,
                    ),
                  ),

                  const Spacer(flex: 3),

                  // Bottom Brand Footer
                  const Text(
                    'Powered by Learning',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF94A3B8),
                      letterSpacing: 0.3,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3 Subtle Animated/Pill Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 20,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1976D2),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 36),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
