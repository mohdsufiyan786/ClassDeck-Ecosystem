import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/user_provider.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../utils/app_haptics.dart';
import '../login_screen.dart';
import '../workspace_setup_screen.dart';
import 'faculty_verification_screen.dart';

class FacultyPendingScreen extends StatefulWidget {
  final String facultyName;
  final String department;
  final String designation;
  final String facultyId;
  final String idCardFileName;

  const FacultyPendingScreen({
    super.key,
    this.facultyName = '',
    this.department = '',
    this.designation = '',
    this.facultyId = '',
    this.idCardFileName = '',
  });

  @override
  State<FacultyPendingScreen> createState() => _FacultyPendingScreenState();
}

class _FacultyPendingScreenState extends State<FacultyPendingScreen> {
  final _userService = UserService();
  bool _isChecking = false;

  void _onStatusApproved() {
    AppHaptics.heavy(context);
    context.read<UserProvider>().setRole(AppRole.faculty);

    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const WorkspaceSetupScreen(targetRole: AppRole.faculty),
        transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
        transitionDuration: const Duration(milliseconds: 400),
      ),
      (route) => false,
    );
  }

  Future<void> _checkStatusManual() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    AppHaptics.light(context);
    setState(() => _isChecking = true);

    try {
      final userSnap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final facSnap = await FirebaseFirestore.instance.collection('faculty_verifications').doc(uid).get();

      final uData = userSnap.data() ?? {};
      final fData = facSnap.data() ?? {};

      final uVer = (uData['verificationStatus'] ?? '').toString().toLowerCase().trim();
      final uFacVer = (uData['facultyVerificationStatus'] ?? '').toString().toLowerCase().trim();
      final uStatus = (uData['status'] ?? '').toString().toLowerCase().trim();
      final uApproved = uData['facultyApproved'] == true;

      final fVer = (fData['verificationStatus'] ?? '').toString().toLowerCase().trim();
      final fFacVer = (fData['facultyVerificationStatus'] ?? '').toString().toLowerCase().trim();
      final fStatus = (fData['status'] ?? '').toString().toLowerCase().trim();
      final fApproved = fData['facultyApproved'] == true;

      final isApproved = uVer == 'approved' ||
          uFacVer == 'approved' ||
          uStatus == 'approved' ||
          uVer == 'approved_final' ||
          uFacVer == 'approved_final' ||
          uApproved ||
          fVer == 'approved' ||
          fFacVer == 'approved' ||
          fStatus == 'approved' ||
          fVer == 'approved_final' ||
          fFacVer == 'approved_final' ||
          fApproved;

      final isRejected = uVer == 'rejected' ||
          uFacVer == 'rejected' ||
          uStatus == 'rejected' ||
          fVer == 'rejected' ||
          fFacVer == 'rejected' ||
          fStatus == 'rejected';

      if (isApproved) {
        // Sync both documents to approved if needed
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'role': 'faculty',
          'verificationStatus': 'approved',
          'facultyVerificationStatus': 'approved',
          'status': 'approved',
          'facultyApproved': true,
        }, SetOptions(merge: true));

        if (!mounted) return;
        await context.read<UserProvider>().loadCurrentUser(force: true);
        if (!mounted) return;
        setState(() => _isChecking = false);
        _onStatusApproved();
        return;
      }

      if (!mounted) return;
      await context.read<UserProvider>().loadCurrentUser(force: true);
      if (!mounted) return;
      setState(() => _isChecking = false);

      if (isRejected) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Application Rejected. Please check rejection details.',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profile status: Pending Administrator Approval.',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFFD97706),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isChecking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to check status: $e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    AppHaptics.light(context);
    await AuthService().signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    final uid = authUser?.uid ?? '';
    final user = context.watch<UserProvider>().user;

    final name = widget.facultyName.isNotEmpty
        ? widget.facultyName
        : (user?.name.isNotEmpty == true ? user!.name : (authUser?.displayName ?? 'Faculty Member'));
    final dept = widget.department.isNotEmpty
        ? widget.department
        : (user?.department.isNotEmpty == true ? user!.department : 'Computer Applications');
    final designation = widget.designation.isNotEmpty
        ? widget.designation
        : (user?.designation.isNotEmpty == true ? user!.designation : 'Assistant Professor');
    final fid = widget.facultyId.isNotEmpty
        ? widget.facultyId
        : (user?.facultyId.isNotEmpty == true ? user!.facultyId : 'FAC-PENDING');

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFE),
      body: StreamBuilder<String>(
        stream: _userService.watchVerificationStatus(uid),
        builder: (context, snapshot) {
          final liveStatus = snapshot.data ?? (user?.verificationStatus ?? 'pending');

          // If approved in real-time, auto navigate
          if (liveStatus == 'approved') {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _onStatusApproved();
            });
          }

          final isRejected = liveStatus == 'rejected';

          return Stack(
            children: [
              // Ambient soft discs
              Positioned(
                top: -50,
                left: -50,
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFEF3C7).withValues(alpha: 0.5),
                  ),
                ),
              ),
              Positioned(
                bottom: 60,
                right: -80,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFE0E7FF).withValues(alpha: 0.4),
                  ),
                ),
              ),

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
                  child: Column(
                    children: [
                      const Spacer(flex: 2),

                      // Status Badge Icon
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isRejected
                              ? const Color(0xFFFEF2F2)
                              : const Color(0xFFFFFBEB),
                          border: Border.all(
                            color: isRejected
                                ? const Color(0xFFFECACA)
                                : const Color(0xFFFDE68A),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isRejected
                                  ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                                  : const Color(0xFFF59E0B).withValues(alpha: 0.15),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            isRejected
                                ? Icons.cancel_outlined
                                : Icons.hourglass_top_rounded,
                            size: 44,
                            color: isRejected
                                ? const Color(0xFFEF4444)
                                : const Color(0xFFD97706),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Title
                      Text(
                        isRejected ? 'Verification Rejected' : 'Verification Pending',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F1E4A),
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Subtitle
                      Text(
                        isRejected
                            ? 'Administrator declined the request. Reason: ${user?.rejectionReason.isNotEmpty == true ? user!.rejectionReason : 'Invalid ID credentials.'}'
                            : 'Your faculty profile & ID Card have been submitted for administrator review.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF64748B),
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Profile Details Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0x06000000),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _buildInfoRow('Faculty Name', name),
                            const Divider(height: 20),
                            _buildInfoRow('Employee ID', fid),
                            const Divider(height: 20),
                            _buildInfoRow('Department', dept),
                            const Divider(height: 20),
                            _buildInfoRow('Designation', designation),
                            const Divider(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Status',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isRejected
                                        ? const Color(0xFFFEF2F2)
                                        : const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isRejected
                                          ? const Color(0xFFFECACA)
                                          : const Color(0xFFFDE68A),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isRejected
                                              ? const Color(0xFFEF4444)
                                              : const Color(0xFFD97706),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isRejected ? 'Rejected' : 'Under Review',
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: isRejected
                                              ? const Color(0xFFEF4444)
                                              : const Color(0xFFB45309),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 3),

                      // Re-submit button if rejected
                      if (isRejected) ...[
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (_) => const FacultyVerificationScreen()),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                            ),
                            child: Text(
                              'Update & Resubmit ID',
                              style: GoogleFonts.outfit(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ] else ...[
                        // Check Status Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isChecking ? null : _checkStatusManual,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                              elevation: 2,
                            ),
                            child: _isChecking
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.refresh_rounded, size: 19, color: Colors.white),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Refresh Status',
                                        style: GoogleFonts.outfit(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Sign Out Button
                      OutlinedButton.icon(
                        onPressed: _signOut,
                        icon: const Icon(Icons.logout_rounded, size: 18, color: Color(0xFFEF4444)),
                        label: Text(
                          'Sign Out / Switch Account',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      ),

                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF64748B),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 180),
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0F1E4A),
            ),
          ),
        ),
      ],
    );
  }
}
