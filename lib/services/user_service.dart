import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';

class UserService {
  static final Random _rng = Random();

  static const _collection = 'users';

  final FirebaseFirestore _db;

  UserService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;

  Future<bool> ensureUserDocumentAndCheckDailyTip({
    required String uid,
    required String name,
    required String email,
  }) async {
    final now = DateTime.now();
    final docRef = _db.collection(_collection).doc(uid);
    final snap = await docRef.get();

    if (!snap.exists) {
      await docRef.set({
        'name': name,
        'email': email,
        'uid': uid,
        'college': '',
        'course': '',
        'semester': 0,
        'profilePic': '',
        'uploadCount': 0,
        'isPremium': false,
        'lastLoginDate': Timestamp.fromDate(now),
      });
      return true;
    }

    final data = snap.data() ?? {};
    final lastLoginRaw = data['lastLoginDate'];
    final lastLoginDate = _parseTimestampToDateTime(lastLoginRaw) ?? DateTime.fromMillisecondsSinceEpoch(0);

    final isSameDay = lastLoginDate.year == now.year &&
        lastLoginDate.month == now.month &&
        lastLoginDate.day == now.day;

    if (!isSameDay) {
      await docRef.update({
        'lastLoginDate': Timestamp.fromDate(now),
      });
      return true;
    }

    return false;
  }

  String getRandomDailyStudyTip() {
    const tips = <String>[
      'Active recall beats re-reading. Write 5 questions from your last lecture.',
      'Do one timed problem set before you study theory.',
      'Use the Pomodoro method: 25 minutes focus, 5 minutes break.',
      'Summarize each topic in 3 bullet points to lock it in.',
      'Teach the concept back to yourself: if you can explain it, you know it.',
    ];
    return tips[_rng.nextInt(tips.length)];
  }

  DateTime? _parseTimestampToDateTime(dynamic value) {
    try {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
    } catch (e) {
      debugPrint('Failed to parse lastLoginDate: $e');
    }
    return null;
  }

  /// After onboarding: college, course, semester, Google photo. Preserves [uploadCount] if already set.
  Future<void> completeOnboarding({
    required String uid,
    required String name,
    required String email,
    required String college,
    required String course,
    required int semester,
    required String profilePicUrl,
  }) async {
    final docRef = _db.collection(_collection).doc(uid);
    final snap = await docRef.get();
    final existing = snap.data();
    final existingUpload = existing?['uploadCount'];
    final uploadCount = existingUpload is num ? existingUpload.toInt() : 0;

    final collegeSaved = college.trim().isNotEmpty ? college.trim() : AppConstants.collegeName;

    await docRef.set(
      {
        'name': name,
        'email': email,
        'uid': uid,
        'college': collegeSaved,
        'course': course,
        'semester': semester,
        'profilePic': profilePicUrl,
        'uploadCount': uploadCount,
        'isPremium': existing?['isPremium'] ?? false,
        'lastLoginDate': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> updateUserCourseSemester({
    required String uid,
    required String course,
    required int semester,
  }) async {
    await _db.collection(_collection).doc(uid).update({
      'course': course,
      'semester': semester,
    });
  }

  /// Submit Faculty verification request with ID card, department, and designation
  Future<void> submitFacultyVerification({
    required String uid,
    required String name,
    required String email,
    required String facultyId,
    required String department,
    required String designation,
    required String college,
    required String idCardUrl,
  }) async {
    final collegeVal = college.trim().isNotEmpty ? college.trim() : AppConstants.collegeName;
    final payload = {
      'uid': uid,
      'name': name.trim(),
      'displayName': name.trim(),
      'email': email.trim(),
      'role': 'faculty',
      'verificationStatus': 'pending',
      'facultyVerificationStatus': 'pending_id',
      'status': 'pending',
      'verificationPhase': 'college_id',
      'facultyId': facultyId.trim(),
      'idNumber': facultyId.trim(),
      'employeeId': facultyId.trim(),
      'department': department.trim(),
      'designation': designation.trim(),
      'college': collegeVal,
      'institutionName': collegeVal,
      'idCardUrl': idCardUrl.trim(),
      'collegeIdPublicUrl': idCardUrl.trim(),
      'collegeIdStoragePath': idCardUrl.trim(),
      'profileSubmitted': false,
      'rejectionReason': '',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Update user record
    try {
      await _db.collection(_collection).doc(uid).set(payload, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving to users collection: $e');
    }

    // Save to admin faculty_verifications (used by noteverse_admin)
    try {
      await _db.collection('faculty_verifications').doc(uid).set(payload, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving to faculty_verifications: $e');
    }

    // Save to faculty_verification_requests (legacy/in-app queue)
    try {
      await _db.collection('faculty_verification_requests').doc(uid).set(payload, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving to faculty_verification_requests: $e');
    }
  }

  /// Admin approves faculty profile
  Future<void> approveFaculty(String uid) async {
    final payload = {
      'role': 'faculty',
      'verificationStatus': 'approved',
      'facultyVerificationStatus': 'approved',
      'status': 'approved',
      'facultyApproved': true,
      'approvedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      await _db.collection(_collection).doc(uid).set(payload, SetOptions(merge: true));
    } catch (_) {}
    try {
      await _db.collection('faculty_verifications').doc(uid).set(payload, SetOptions(merge: true));
    } catch (_) {}
    try {
      await _db.collection('faculty_verification_requests').doc(uid).set(payload, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Admin rejects faculty profile with optional reason
  Future<void> rejectFaculty(String uid, [String reason = 'Invalid credentials or unreadable ID card']) async {
    final payload = {
      'verificationStatus': 'rejected',
      'facultyVerificationStatus': 'rejected',
      'status': 'rejected',
      'facultyApproved': false,
      'rejectionReason': reason,
      'rejectedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      await _db.collection(_collection).doc(uid).set(payload, SetOptions(merge: true));
    } catch (_) {}
    try {
      await _db.collection('faculty_verifications').doc(uid).set(payload, SetOptions(merge: true));
    } catch (_) {}
    try {
      await _db.collection('faculty_verification_requests').doc(uid).set(payload, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Stream verification status in real time for a user
  Stream<String> watchVerificationStatus(String uid) {
    if (uid.isEmpty) return Stream.value('none');

    final controller = StreamController<String>.broadcast();
    StreamSubscription? sub1;
    StreamSubscription? sub2;
    String lastEmitted = '';

    void checkAndEmit(Map<String, dynamic>? uData, Map<String, dynamic>? fData) {
      final uVer = (uData?['verificationStatus'] ?? '').toString().toLowerCase().trim();
      final uFacVer = (uData?['facultyVerificationStatus'] ?? '').toString().toLowerCase().trim();
      final uStatus = (uData?['status'] ?? '').toString().toLowerCase().trim();
      final uApproved = uData?['facultyApproved'] == true;

      final fVer = (fData?['verificationStatus'] ?? '').toString().toLowerCase().trim();
      final fFacVer = (fData?['facultyVerificationStatus'] ?? '').toString().toLowerCase().trim();
      final fStatus = (fData?['status'] ?? '').toString().toLowerCase().trim();
      final fApproved = fData?['facultyApproved'] == true;

      String result = 'pending';
      if (uVer == 'approved' ||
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
          fApproved) {
        result = 'approved';
      } else if (uVer == 'rejected' ||
          uFacVer == 'rejected' ||
          uStatus == 'rejected' ||
          fVer == 'rejected' ||
          fFacVer == 'rejected' ||
          fStatus == 'rejected') {
        result = 'rejected';
      }

      if (result != lastEmitted && !controller.isClosed) {
        lastEmitted = result;
        controller.add(result);
      }
    }

    Map<String, dynamic>? currentUData;
    Map<String, dynamic>? currentFData;

    controller.onListen = () {
      sub1 = _db.collection('users').doc(uid).snapshots().listen((snap) {
        currentUData = snap.data();
        checkAndEmit(currentUData, currentFData);
      }, onError: (_) {});

      sub2 = _db.collection('faculty_verifications').doc(uid).snapshots().listen((snap) {
        currentFData = snap.data();
        checkAndEmit(currentUData, currentFData);
      }, onError: (_) {});
    };

    controller.onCancel = () {
      sub1?.cancel();
      sub2?.cancel();
    };

    return controller.stream;
  }

  /// Stream pending faculty requests for Admin review
  Stream<List<Map<String, dynamic>>> watchPendingFacultyRequests() {
    return _db
        .collection('faculty_verifications')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.docs.map((doc) => {'uid': doc.id, ...doc.data()}).toList());
  }
}

