import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/shell_navigation_provider.dart';
import '../providers/user_provider.dart';
import '../utils/app_haptics.dart';
import '../screens/ai_lab_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/upload_center_screen.dart';

import '../services/in_app_notification_listener.dart';
import '../services/push_notification_service.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final userProv = context.read<UserProvider>();
      await userProv.loadCurrentUser();
      if (!mounted) return;
      final user = userProv.user;
      if (user != null && user.isStudent) {
        await PushNotificationService.instance.syncStudentTopics(
          uid: user.uid,
          course: user.course,
          semester: user.semester,
        );
        InAppNotificationListener.instance.startListening(user.uid);
      }
    });
  }

  @override
  void dispose() {
    InAppNotificationListener.instance.stopListening();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shellNav = context.watch<ShellNavigationProvider>();
    final index = shellNav.index;

    final pages = [
      const HomeScreen(),
      AiLabScreen(isActive: index == 1),
      const UploadCenterScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  context: context,
                  index: 0,
                  currentIndex: index,
                  label: 'Home',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                ),
                _buildNavItem(
                  context: context,
                  index: 1,
                  currentIndex: index,
                  label: 'AI Lab',
                  icon: Icons.auto_awesome_outlined,
                  activeIcon: Icons.auto_awesome_rounded,
                ),
                _buildNavItem(
                  context: context,
                  index: 2,
                  currentIndex: index,
                  label: 'Upload',
                  icon: Icons.cloud_upload_outlined,
                  activeIcon: Icons.cloud_upload_rounded,
                ),
                _buildNavItem(
                  context: context,
                  index: 3,
                  currentIndex: index,
                  label: 'Settings',
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required int index,
    required int currentIndex,
    required String label,
    required IconData icon,
    required IconData activeIcon,
  }) {
    final isActive = index == currentIndex;
    const activeColor = Color(0xFF2563EB);
    final inactiveColor = const Color(0xFF64748B);

    return InkWell(
      onTap: () {
        if (isActive) return;
        AppHaptics.light(context);
        FocusManager.instance.primaryFocus?.unfocus();
        context.read<ShellNavigationProvider>().goToTab(index);
      },
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: 58,
              height: 30,
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFFE8F1FD) : Colors.transparent,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: Icon(
                  isActive ? activeIcon : icon,
                  size: 22,
                  color: isActive ? activeColor : inactiveColor,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 11.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class IndexedStack extends StatelessWidget {
  final int index;
  final List<Widget> children;

  const IndexedStack({super.key, required this.index, required this.children});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (int i = 0; i < children.length; i++)
          Offstage(
            offstage: i != index,
            child: FocusScope(
              canRequestFocus: i == index,
              descendantsAreFocusable: i == index,
              child: TickerMode(enabled: i == index, child: children[i]),
            ),
          ),
      ],
    );
  }
}
