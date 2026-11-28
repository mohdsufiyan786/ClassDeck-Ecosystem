import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../models/app_user.dart';
import '../../providers/user_provider.dart';
import '../../services/supabase_storage_service.dart';
import '../../services/user_service.dart';
import '../../utils/app_haptics.dart';
import 'faculty_app_shell.dart';
import 'faculty_pending_screen.dart';

class FacultyPortalScreen extends StatefulWidget {
  final int initialTab; // 0: Sign In, 1: Register & Verify
  const FacultyPortalScreen({super.key, this.initialTab = 0});

  @override
  State<FacultyPortalScreen> createState() => _FacultyPortalScreenState();
}

class _FacultyPortalScreenState extends State<FacultyPortalScreen> {
  final _userService = UserService();

  late int _activeTab; // 0: Sign In, 1: Register

  // --- Sign In Controllers ---
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  bool _loginObscurePassword = true;
  bool _isSigningIn = false;

  // --- Register & Verify Controllers ---
  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regFacultyIdController = TextEditingController();
  final _regCollegeController = TextEditingController(text: AppConstants.collegeName);
  bool _regObscurePassword = true;
  bool _isSubmittingReg = false;

  String _selectedDepartment = 'Computer Applications (BCA / MCA)';
  String _selectedDesignation = 'Assistant Professor';
  PlatformFile? _pickedIdCardFile;

  final List<String> _departments = const [
    'Computer Applications (BCA / MCA)',
    'Computer Science & Engineering',
    'Information Technology',
    'Management Studies (BBA / MBA)',
    'Applied Sciences & Humanities',
  ];

  final List<String> _designations = const [
    'Assistant Professor',
    'Associate Professor',
    'Professor',
    'Head of Department (HOD)',
    'Lecturer',
  ];

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      _loginEmailController.text = currentUser.email ?? '';
      _regNameController.text = currentUser.displayName ?? '';
      _regEmailController.text = currentUser.email ?? '';
    }
  }

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _regFacultyIdController.dispose();
    _regCollegeController.dispose();
    super.dispose();
  }

  void _showToast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ----------------------------------------------------
  // Faculty Sign In Handler
  // ----------------------------------------------------
  Future<void> _handleFacultySignIn() async {
    final email = _loginEmailController.text.trim();
    final password = _loginPasswordController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showToast('Please enter a valid faculty email address', isError: true);
      return;
    }
    if (password.isEmpty) {
      _showToast('Please enter your password', isError: true);
      return;
    }

    AppHaptics.medium(context);
    setState(() => _isSigningIn = true);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        throw FirebaseAuthException(code: 'user_null', message: 'User not found');
      }

      await context.read<UserProvider>().loadCurrentUser(force: true);
      if (!mounted) return;

      var appUser = context.read<UserProvider>().user;
      final uid = credential.user!.uid;

      if (appUser == null || appUser.verificationStatus == 'none' || appUser.role != 'faculty') {
        try {
          final doc = await FirebaseFirestore.instance.collection('faculty_verifications').doc(uid).get();
          if (doc.exists) {
            final data = doc.data() ?? {};
            data['role'] = 'faculty';
            appUser = AppUser.fromMap(uid, data);
          }
        } catch (_) {}
      }

      if (appUser == null) {
        // No record yet: navigate to register tab
        setState(() {
          _activeTab = 1;
          _regEmailController.text = email;
        });
        _showToast('Please submit faculty verification credentials to continue');
        return;
      }

      final activeFaculty = appUser;
      if (!mounted) return;
      context.read<UserProvider>().setRole(AppRole.faculty);

      if (activeFaculty.isFacultyVerified) {
        AppHaptics.heavy(context);
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (_, _, _) => const FacultyAppShell(),
            transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
            transitionDuration: const Duration(milliseconds: 400),
          ),
          (route) => false,
        );
      } else if (activeFaculty.isFacultyPending || activeFaculty.verificationStatus == 'pending' || activeFaculty.verificationStatus == 'pending_id') {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, _, _) => FacultyPendingScreen(
              facultyName: activeFaculty.name,
              department: activeFaculty.department,
              designation: activeFaculty.designation,
              facultyId: activeFaculty.facultyId,
              idCardFileName: activeFaculty.idCardUrl.isNotEmpty ? activeFaculty.idCardUrl : 'ID Card',
            ),
            transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
          ),
        );
      } else if (activeFaculty.verificationStatus == 'rejected') {
        final reason = activeFaculty.rejectionReason.isNotEmpty
            ? activeFaculty.rejectionReason
            : 'Please re-upload credentials.';
        _showToast('Verification was rejected: $reason', isError: true);
        setState(() {
          _activeTab = 1;
          _regNameController.text = activeFaculty.name;
          _regEmailController.text = email;
          _regFacultyIdController.text = activeFaculty.facultyId;
        });
      } else {
        // Needs to upload ID
        setState(() {
          _activeTab = 1;
          _regEmailController.text = email;
          _regNameController.text = activeFaculty.name;
        });
        _showToast('Please complete faculty verification to proceed.');
      }
    } on FirebaseAuthException catch (e) {
      String msg = 'Sign-in failed. Please try again.';
      if (e.code == 'user-not-found') {
        msg = 'No faculty account found with this email. Please apply on the register tab.';
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        msg = 'Incorrect password. Please verify and try again.';
      } else if (e.code == 'invalid-email') {
        msg = 'Invalid email address format.';
      }
      _showToast(msg, isError: true);
    } catch (e) {
      _showToast('An unexpected error occurred: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSigningIn = false);
    }
  }

  // ----------------------------------------------------
  // ID Card Picker
  // ----------------------------------------------------
  Future<void> _pickIdCard() async {
    AppHaptics.light(context);
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (res != null && res.files.isNotEmpty) {
        setState(() => _pickedIdCardFile = res.files.first);
        AppHaptics.selection(context);
      }
    } catch (e) {
      debugPrint('Error picking ID card: $e');
      _showToast('Failed to select file: $e', isError: true);
    }
  }

  // ----------------------------------------------------
  // Faculty Registration & Verification Submit
  // ----------------------------------------------------
  Future<void> _handleRegisterAndVerify() async {
    final name = _regNameController.text.trim();
    final email = _regEmailController.text.trim();
    final password = _regPasswordController.text.trim();
    final facultyId = _regFacultyIdController.text.trim();

    if (name.isEmpty) {
      _showToast('Please enter your full name', isError: true);
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      _showToast('Please enter a valid official email address', isError: true);
      return;
    }
    if (password.length < 6) {
      _showToast('Password must be at least 6 characters', isError: true);
      return;
    }
    if (facultyId.isEmpty) {
      _showToast('Please enter your Employee / Faculty ID', isError: true);
      return;
    }
    if (_pickedIdCardFile == null) {
      _showToast('Please upload a photo of your Faculty ID Card', isError: true);
      return;
    }

    AppHaptics.medium(context);
    setState(() => _isSubmittingReg = true);

    try {
      User? user = FirebaseAuth.instance.currentUser;

      if (user == null || user.email?.toLowerCase() != email.toLowerCase()) {
        try {
          final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
          user = cred.user;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'email-already-in-use') {
            final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
              email: email,
              password: password,
            );
            user = cred.user;
          } else {
            rethrow;
          }
        }
      }

      if (user == null) {
        throw FirebaseAuthException(code: 'user_null', message: 'Failed to authenticate');
      }

      await user.updateDisplayName(name);

      String uploadedDocUrl = '';
      if (_pickedIdCardFile != null && _pickedIdCardFile!.path != null) {
        try {
          final file = File(_pickedIdCardFile!.path!);
          final storagePath = SupabaseStorageService.buildFacultyVerificationPath(
            uid: user.uid,
            segment: 'college_id',
            fileName: '${DateTime.now().millisecondsSinceEpoch}_${_pickedIdCardFile!.name}',
          );
          uploadedDocUrl = await SupabaseStorageService().uploadDocumentFile(
            file: file,
            storagePath: storagePath,
          );
        } catch (uploadErr) {
          debugPrint('Storage upload error: $uploadErr');
        }
      }
      if (uploadedDocUrl.isEmpty) {
        uploadedDocUrl = _pickedIdCardFile?.name ?? 'faculty_id_card.png';
      }

      await _userService.submitFacultyVerification(
        uid: user.uid,
        name: name,
        email: email,
        facultyId: facultyId,
        department: _selectedDepartment,
        designation: _selectedDesignation,
        college: _regCollegeController.text.trim().isNotEmpty
            ? _regCollegeController.text.trim()
            : AppConstants.collegeName,
        idCardUrl: uploadedDocUrl,
      );

      await context.read<UserProvider>().loadCurrentUser();
      if (!mounted) return;
      context.read<UserProvider>().setRole(AppRole.faculty);
      AppHaptics.heavy(context);

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => FacultyPendingScreen(
            facultyName: name,
            department: _selectedDepartment,
            designation: _selectedDesignation,
            facultyId: facultyId,
            idCardFileName: _pickedIdCardFile?.name ?? 'ID Card',
          ),
          transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
        ),
      );
    } on FirebaseAuthException catch (e) {
      String msg = e.message ?? 'Registration failed.';
      if (e.code == 'wrong-password') {
        msg = 'An account with this email already exists, but the password provided was incorrect.';
      }
      _showToast(msg, isError: true);
    } catch (e) {
      _showToast('Submission error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmittingReg = false);
    }
  }

  // ----------------------------------------------------
  // Password Reset Dialog
  // ----------------------------------------------------
  Future<void> _showForgotPasswordDialog() async {
    final resetController = TextEditingController(text: _loginEmailController.text.trim());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Reset Faculty Password',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your registered faculty email address and we will send you a password reset link.',
              style: GoogleFonts.outfit(fontSize: 13, color: const Color(0xFF64748B)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: resetController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email Address',
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.outfit(color: const Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final em = resetController.text.trim();
              if (em.isEmpty || !em.contains('@')) {
                _showToast('Please enter a valid email address', isError: true);
                return;
              }
              Navigator.pop(ctx);
              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(email: em);
                _showToast('Password reset link sent to $em');
              } catch (e) {
                _showToast('Failed to send reset email: $e', isError: true);
              }
            },
            child: Text('Send Link', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFE),
      body: Stack(
        children: [
          // Pastel ambient background glow
          Positioned(
            top: -50,
            left: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFDBEAFE).withValues(alpha: 0.6),
              ),
            ),
          ),
          Positioned(
            top: 240,
            right: -80,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE0E7FF).withValues(alpha: 0.5),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top bar with Back Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                        color: const Color(0xFF0F1E4A),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.school_rounded, size: 14, color: Color(0xFF2563EB)),
                            const SizedBox(width: 6),
                            Text(
                              'Faculty Only',
                              style: GoogleFonts.outfit(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF2563EB),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Header Title
                  Text(
                    'Faculty Portal',
                    style: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F1E4A),
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Dedicated space for educators to manage timetables, share notes, and interact with classes.',
                    style: GoogleFonts.outfit(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Segmented Tab Selector (Sign In vs Register & Verify)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              AppHaptics.selection(context);
                              setState(() => _activeTab = 0);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _activeTab == 0 ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: _activeTab == 0
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.06),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  'Faculty Sign In',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: _activeTab == 0 ? FontWeight.w700 : FontWeight.w500,
                                    color: _activeTab == 0 ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              AppHaptics.selection(context);
                              setState(() => _activeTab = 1);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _activeTab == 1 ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: _activeTab == 1
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.06),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  'Register & Apply',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: _activeTab == 1 ? FontWeight.w700 : FontWeight.w500,
                                    color: _activeTab == 1 ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // TAB CONTENT
                  if (_activeTab == 0) _buildSignInTab() else _buildRegisterTab(),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // 1. SIGN IN TAB
  // ====================================================
  Widget _buildSignInTab() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.lock_person_rounded, size: 20, color: Color(0xFF2563EB)),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, Educator',
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F1E4A),
                    ),
                  ),
                  Text(
                    'Sign in using your faculty credentials',
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 22),

          _buildLabel('Official Email Address'),
          const SizedBox(height: 6),
          TextField(
            controller: _loginEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: _inputDecoration(
              hint: 'e.g. professor@srmist.edu.in',
              icon: Icons.alternate_email_rounded,
            ),
          ),

          const SizedBox(height: 16),

          _buildLabel('Password'),
          const SizedBox(height: 6),
          TextField(
            controller: _loginPasswordController,
            obscureText: _loginObscurePassword,
            decoration: _inputDecoration(
              hint: 'Enter your password',
              icon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                icon: Icon(
                  _loginObscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 20,
                  color: const Color(0xFF94A3B8),
                ),
                onPressed: () => setState(() => _loginObscurePassword = !_loginObscurePassword),
              ),
            ),
          ),

          const SizedBox(height: 8),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _showForgotPasswordDialog,
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
              child: Text(
                'Forgot password?',
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2563EB),
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Primary Sign In Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isSigningIn ? null : _handleFacultySignIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                elevation: 0,
              ),
              child: _isSigningIn
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Sign In to Faculty Portal',
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 18),

          Center(
            child: GestureDetector(
              onTap: () => setState(() => _activeTab = 1),
              child: Text.rich(
                TextSpan(
                  text: 'New faculty member? ',
                  style: GoogleFonts.outfit(fontSize: 13, color: const Color(0xFF64748B)),
                  children: [
                    TextSpan(
                      text: 'Apply for verification\u00A0→',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // 2. REGISTER & APPLY TAB
  // ====================================================
  Widget _buildRegisterTab() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Info Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF2563EB)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Faculty registration requires Institutional ID card verification. Once verified by the admin, your account will be activated.',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: const Color(0xFF1E40AF),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          _buildLabel('Full Name'),
          const SizedBox(height: 6),
          TextField(
            controller: _regNameController,
            decoration: _inputDecoration(
              hint: 'Dr. / Prof. Full Name',
              icon: Icons.person_outline_rounded,
            ),
          ),

          const SizedBox(height: 16),

          _buildLabel('Official Email Address'),
          const SizedBox(height: 6),
          TextField(
            controller: _regEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: _inputDecoration(
              hint: 'e.g. professor@srmist.edu.in',
              icon: Icons.alternate_email_rounded,
            ),
          ),

          const SizedBox(height: 16),

          _buildLabel('Create Password'),
          const SizedBox(height: 6),
          TextField(
            controller: _regPasswordController,
            obscureText: _regObscurePassword,
            decoration: _inputDecoration(
              hint: 'Minimum 6 characters',
              icon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                icon: Icon(
                  _regObscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 20,
                  color: const Color(0xFF94A3B8),
                ),
                onPressed: () => setState(() => _regObscurePassword = !_regObscurePassword),
              ),
            ),
          ),

          const SizedBox(height: 16),

          _buildLabel('Department'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedDepartment,
            decoration: _inputDecoration(icon: Icons.domain_rounded),
            items: _departments.map((d) {
              return DropdownMenuItem(
                value: d,
                child: Text(d, style: GoogleFonts.outfit(fontSize: 13.5)),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedDepartment = val);
            },
          ),

          const SizedBox(height: 16),

          _buildLabel('Designation'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _selectedDesignation,
            decoration: _inputDecoration(icon: Icons.badge_outlined),
            items: _designations.map((d) {
              return DropdownMenuItem(
                value: d,
                child: Text(d, style: GoogleFonts.outfit(fontSize: 13.5)),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedDesignation = val);
            },
          ),

          const SizedBox(height: 16),

          _buildLabel('Faculty / Employee ID Number'),
          const SizedBox(height: 6),
          TextField(
            controller: _regFacultyIdController,
            decoration: _inputDecoration(
              hint: 'e.g. SRM-FAC-10492',
              icon: Icons.confirmation_number_outlined,
            ),
          ),

          const SizedBox(height: 16),

          _buildLabel('College / Institution'),
          const SizedBox(height: 6),
          TextField(
            controller: _regCollegeController,
            decoration: _inputDecoration(
              hint: 'Institution Name',
              icon: Icons.school_outlined,
            ),
          ),

          const SizedBox(height: 20),

          // Upload ID Card Component
          _buildLabel('Faculty ID Card Verification Document'),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickIdCard,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: _pickedIdCardFile != null ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _pickedIdCardFile != null ? const Color(0xFF86EFAC) : const Color(0xFFCBD5E1),
                  width: _pickedIdCardFile != null ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _pickedIdCardFile != null ? const Color(0xFFDCFCE7) : const Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _pickedIdCardFile != null ? Icons.check_circle_rounded : Icons.cloud_upload_rounded,
                      color: _pickedIdCardFile != null ? const Color(0xFF16A34A) : const Color(0xFF2563EB),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _pickedIdCardFile != null ? _pickedIdCardFile!.name : 'Upload Faculty ID Card',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _pickedIdCardFile != null ? const Color(0xFF15803D) : const Color(0xFF0F1E4A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _pickedIdCardFile != null
                              ? '${(_pickedIdCardFile!.size / 1024).toStringAsFixed(1)} KB • Tap to change'
                              : 'Supports JPG, PNG, PDF (Max 10MB)',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Submit Application Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isSubmittingReg ? null : _handleRegisterAndVerify,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                elevation: 0,
              ),
              child: _isSubmittingReg
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Submit for Administrator Approval',
                              style: GoogleFonts.outfit(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 18),

          Center(
            child: GestureDetector(
              onTap: () => setState(() => _activeTab = 0),
              child: Text.rich(
                TextSpan(
                  text: 'Already have a verified account? ',
                  style: GoogleFonts.outfit(fontSize: 13, color: const Color(0xFF64748B)),
                  children: [
                    TextSpan(
                      text: 'Sign in here\u00A0→',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.outfit(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF334155),
      ),
    );
  }

  InputDecoration _inputDecoration({
    String? hint,
    IconData? icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.outfit(fontSize: 13.5, color: const Color(0xFF94A3B8)),
      prefixIcon: icon != null ? Icon(icon, size: 20, color: const Color(0xFF2563EB)) : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
      ),
    );
  }
}
