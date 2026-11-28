import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../utils/profile_completion.dart';

enum AppRole { student, faculty, admin }

class UserProvider extends ChangeNotifier {
  AppUser? _user;
  bool _isLoading = false;
  String? _activeUid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  AppRole _currentRole = AppRole.student;

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  AppRole get currentRole => _currentRole;

  void setRole(AppRole role) {
    if (_currentRole != role) {
      _currentRole = role;
      notifyListeners();
    }
  }

  bool get isProfileComplete => isUserProfileComplete(_user);

  Future<void> loadCurrentUser({bool force = false}) async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) {
      await _sub?.cancel();
      _sub = null;
      _activeUid = null;
      _user = null;
      notifyListeners();
      return;
    }

    // Already subscribed for this user; avoid re-subscribing unless forced.
    if (!force && _activeUid == authUser.uid && _sub != null && _user != null) return;

    _isLoading = true;
    notifyListeners();
    try {
      final docRef = FirebaseFirestore.instance
          .collection('users')
          .doc(authUser.uid);

      // Load once, then keep it synced in real time.
      final snap = await docRef.get();
      Map<String, dynamic> combined = Map<String, dynamic>.from(snap.data() ?? {});
      try {
        final facSnap = await FirebaseFirestore.instance.collection('faculty_verifications').doc(authUser.uid).get();
        if (facSnap.exists) {
          final fData = facSnap.data() ?? {};
          final fStatus = (fData['status'] ?? '').toString().toLowerCase();
          final fVer = (fData['verificationStatus'] ?? '').toString().toLowerCase();
          final fFacVer = (fData['facultyVerificationStatus'] ?? '').toString().toLowerCase();
          if (fStatus == 'approved' || fVer == 'approved' || fFacVer == 'approved' || fData['facultyApproved'] == true) {
            combined['verificationStatus'] = 'approved';
            combined['facultyVerificationStatus'] = 'approved';
            combined['status'] = 'approved';
            combined['facultyApproved'] = true;
            combined['role'] = 'faculty';
          }
        }
      } catch (_) {}

      if (snap.exists || combined.isNotEmpty) {
        _user = AppUser.fromMap(authUser.uid, combined);
        if (_user!.isAdmin) {
          _currentRole = AppRole.admin;
        } else if (_user!.isFaculty) {
          _currentRole = AppRole.faculty;
        } else {
          _currentRole = AppRole.student;
        }
      } else {
        _user = null;
      }

      await _sub?.cancel();
      _activeUid = authUser.uid;
      _sub = docRef.snapshots().listen((docSnap) async {
        if (!docSnap.exists) {
          _user = null;
        } else {
          final uData = Map<String, dynamic>.from(docSnap.data() ?? {});
          try {
            final fSnap = await FirebaseFirestore.instance.collection('faculty_verifications').doc(authUser.uid).get();
            if (fSnap.exists) {
              final fData = fSnap.data() ?? {};
              final fStatus = (fData['status'] ?? '').toString().toLowerCase();
              final fVer = (fData['verificationStatus'] ?? '').toString().toLowerCase();
              final fFacVer = (fData['facultyVerificationStatus'] ?? '').toString().toLowerCase();
              if (fStatus == 'approved' || fVer == 'approved' || fFacVer == 'approved' || fData['facultyApproved'] == true) {
                uData['verificationStatus'] = 'approved';
                uData['facultyVerificationStatus'] = 'approved';
                uData['status'] = 'approved';
                uData['facultyApproved'] = true;
                uData['role'] = 'faculty';
              }
            }
          } catch (_) {}
          _user = AppUser.fromMap(authUser.uid, uData);
          if (_user!.isAdmin) {
            _currentRole = AppRole.admin;
          } else if (_user!.isFaculty) {
            _currentRole = AppRole.faculty;
          } else {
            _currentRole = AppRole.student;
          }
        }
        notifyListeners();
      });
    } catch (e) {
      debugPrint('Failed to load user doc: $e');
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(authUser.uid)
          .get();
      if (snap.exists) {
        final uData = Map<String, dynamic>.from(snap.data() ?? {});
        try {
          final facSnap = await FirebaseFirestore.instance.collection('faculty_verifications').doc(authUser.uid).get();
          if (facSnap.exists) {
            final fData = facSnap.data() ?? {};
            final fStatus = (fData['status'] ?? '').toString().toLowerCase();
            final fVer = (fData['verificationStatus'] ?? '').toString().toLowerCase();
            final fFacVer = (fData['facultyVerificationStatus'] ?? '').toString().toLowerCase();
            if (fStatus == 'approved' || fVer == 'approved' || fFacVer == 'approved' || fData['facultyApproved'] == true) {
              uData['verificationStatus'] = 'approved';
              uData['facultyVerificationStatus'] = 'approved';
              uData['status'] = 'approved';
              uData['facultyApproved'] = true;
              uData['role'] = 'faculty';
            }
          }
        } catch (_) {}
        _user = AppUser.fromMap(authUser.uid, uData);
      } else {
        _user = null;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to refresh user doc: $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
