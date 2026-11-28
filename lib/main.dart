import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_root.dart';
import 'core/constants/app_secrets.dart';
import 'providers/faculty_prefs_provider.dart';
import 'providers/haptic_provider.dart';
import 'providers/shell_navigation_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/user_provider.dart';

import 'dart:async';
import 'services/assignment_cleanup_service.dart';
import 'services/push_notification_service.dart';

import 'utils/display_mode_helper.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

late final Future<void> coreServicesInitFuture;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DisplayModeHelper.enableHighRefreshRate();

  // Run initialization concurrently
  coreServicesInitFuture = _initCoreServices();

  // Draw first frame immediately to dismiss Android starting blue splash screen in ~50ms
  runApp(const NoteVerseRoot());
}

Future<void> _initCoreServices() async {
  await Firebase.initializeApp();
  await Supabase.initialize(
    url: AppSecrets.supabaseUrl,
    anonKey: AppSecrets.supabaseAnonKey,
  );
  PushNotificationService.instance.initialize();
  // Silently purge expired assignments and their Supabase storage PDFs
  unawaited(AssignmentCleanupService.cleanupExpiredAssignments());
}

class NoteVerseRoot extends StatelessWidget {
  const NoteVerseRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => HapticProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => ShellNavigationProvider()),
        ChangeNotifierProvider(create: (_) => FacultyPrefsProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            navigatorKey: rootNavigatorKey,
            debugShowCheckedModeBanner: false,
            title: 'ClassDeck',
            scrollBehavior: const ClassDeckSmoothScrollBehavior(),
            themeMode: themeProvider.themeMode,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeAnimationDuration: const Duration(milliseconds: 280),
            themeAnimationCurve: Curves.easeOutCubic,
            home: const AppRoot(),
          );
        },
      ),
    );
  }
}

class ClassDeckSmoothScrollBehavior extends MaterialScrollBehavior {
  const ClassDeckSmoothScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }

  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}
