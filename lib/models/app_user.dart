import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String college;
  final String course;
  final int semester;
  final String profilePic;
  final int uploadCount;
  final bool isPremium;
  final DateTime lastLoginDate;

  // Role & Faculty Verification fields
  final String role; // 'student' | 'faculty' | 'admin'
  final String verificationStatus; // 'none' | 'pending' | 'approved' | 'rejected'
  final String facultyId;
  final String department;
  final String designation;
  final String idCardUrl;
  final String rejectionReason;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.college,
    required this.course,
    required this.semester,
    required this.profilePic,
    required this.uploadCount,
    required this.isPremium,
    required this.lastLoginDate,
    this.role = 'student',
    this.verificationStatus = 'none',
    this.facultyId = '',
    this.department = '',
    this.designation = '',
    this.idCardUrl = '',
    this.rejectionReason = '',
  });

  bool get isFaculty => role == 'faculty';
  bool get isAdmin => role == 'admin';
  bool get isStudent => role == 'student';
  bool get isFacultyVerified =>
      (isFaculty || verificationStatus == 'approved' || verificationStatus == 'approved_final') &&
      (verificationStatus == 'approved' ||
          verificationStatus == 'approved_final');
  bool get isFacultyPending =>
      !isFacultyVerified &&
      (isFaculty ||
          verificationStatus == 'pending' ||
          verificationStatus == 'pending_id' ||
          verificationStatus == 'pending_profile' ||
          verificationStatus == 'pending_profile_review' ||
          verificationStatus == 'under_review' ||
          verificationStatus == 'college_id');
  String get facultyVerificationStatus => verificationStatus;

  static AppUser fromMap(String uid, Map<String, dynamic> data) {
    final lastLoginRaw = data['lastLoginDate'];
    final DateTime lastLoginDate;
    if (lastLoginRaw is Timestamp) {
      lastLoginDate = lastLoginRaw.toDate();
    } else if (lastLoginRaw is DateTime) {
      lastLoginDate = lastLoginRaw;
    } else if (lastLoginRaw is int) {
      lastLoginDate = DateTime.fromMillisecondsSinceEpoch(lastLoginRaw);
    } else {
      lastLoginDate = DateTime.fromMillisecondsSinceEpoch(0);
    }

    final semRaw = data['semester'];
    final semester = semRaw is int
        ? semRaw
        : (semRaw is num ? semRaw.toInt() : 0);

    final rawVer = (data['verificationStatus'] ?? '').toString().toLowerCase().trim();
    final rawFacVer = (data['facultyVerificationStatus'] ?? '').toString().toLowerCase().trim();
    final rawStatus = (data['status'] ?? '').toString().toLowerCase().trim();
    final isFacultyApprovedFlag = data['facultyApproved'] == true;

    final String statusStr;
    if (rawVer == 'approved' ||
        rawFacVer == 'approved' ||
        rawStatus == 'approved' ||
        rawVer == 'approved_final' ||
        rawFacVer == 'approved_final' ||
        isFacultyApprovedFlag) {
      statusStr = 'approved';
    } else if (rawVer == 'rejected' || rawFacVer == 'rejected' || rawStatus == 'rejected') {
      statusStr = 'rejected';
    } else if (rawVer.contains('pending') ||
        rawFacVer.contains('pending') ||
        rawStatus.contains('pending') ||
        rawFacVer == 'college_id' ||
        rawVer == 'college_id' ||
        rawStatus == 'under_review') {
      statusStr = 'pending';
    } else if (rawVer.isNotEmpty) {
      statusStr = rawVer;
    } else if (rawFacVer.isNotEmpty) {
      statusStr = rawFacVer;
    } else if (rawStatus.isNotEmpty) {
      statusStr = rawStatus;
    } else {
      statusStr = 'none';
    }

    final rawRole = (data['role'] ?? 'student') as String;
    final finalRole = (statusStr == 'approved' || isFacultyApprovedFlag) ? 'faculty' : rawRole;

    return AppUser(
      uid: uid,
      name: (data['name'] ?? data['displayName'] ?? '') as String,
      email: (data['email'] ?? '') as String,
      college: (data['college'] ?? data['institutionName'] ?? '') as String,
      course: (data['course'] ?? '') as String,
      semester: semester,
      profilePic: (data['profilePic'] ?? '') as String,
      uploadCount: () {
        final u = data['uploadCount'];
        if (u is int) return u;
        if (u is num) return u.toInt();
        return 0;
      }(),
      isPremium: (data['isPremium'] ?? false) as bool,
      lastLoginDate: lastLoginDate,
      role: finalRole,
      verificationStatus: statusStr,
      facultyId: (data['facultyId'] ?? data['idNumber'] ?? data['employeeId'] ?? '') as String,
      department: (data['department'] ?? '') as String,
      designation: (data['designation'] ?? '') as String,
      idCardUrl: (data['idCardUrl'] ?? data['collegeIdPublicUrl'] ?? '') as String,
      rejectionReason: (data['rejectionReason'] ?? '') as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'uid': uid,
      'college': college,
      'course': course,
      'semester': semester,
      'profilePic': profilePic,
      'uploadCount': uploadCount,
      'isPremium': isPremium,
      'lastLoginDate': lastLoginDate.toUtc(),
      'role': role,
      'verificationStatus': verificationStatus,
      'facultyId': facultyId,
      'department': department,
      'designation': designation,
      'idCardUrl': idCardUrl,
      'rejectionReason': rejectionReason,
    };
  }
}
