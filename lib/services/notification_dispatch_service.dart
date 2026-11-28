import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'fcm_sender_service.dart';
import 'push_notification_service.dart';

/// Centralized service to send real-time notifications to targeted students
/// so that their top-right notification bell badge lights up and their
/// notifications list contains the update.
class NotificationDispatchService {
  final FirebaseFirestore _db;

  NotificationDispatchService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  /// Dispatches notifications to students enrolled in [course] and optionally [semester].
  /// If [semester] is null or <= 0, it targets all students of [course].
  /// If [course] is 'ALL' or empty, it targets all students across the campus.
  Future<int> notifyStudents({
    required String course,
    int? semester,
    required String title,
    required String body,
    required String category, // 'notice', 'assignment', 'syllabus', 'notes', etc.
    required String senderRole, // 'admin' or 'faculty'
    required String senderName,
    String? senderUid,
    String? subjectName,
    String? pdfUrl,
    String? resourceId,
  }) async {
    try {
      final currentUid = senderUid ?? FirebaseAuth.instance.currentUser?.uid ?? '';

      Query<Map<String, dynamic>> query = _db.collection('users');
      final normalizedCourse = course.trim();
      if (normalizedCourse.isNotEmpty && normalizedCourse.toUpperCase() != 'ALL') {
        query = query.where('course', isEqualTo: normalizedCourse);
      }

      final usersSnap = await query.get();
      if (usersSnap.docs.isEmpty) {
        debugPrint('[NotificationDispatchService] No users found for course: $course');
        return 0;
      }

      final targetUids = <String>{};
      for (final doc in usersSnap.docs) {
        final data = doc.data();
        final role = (data['role'] ?? '').toString().toLowerCase().trim();
        // Target only students (skip faculty and admin)
        if (role == 'admin' || role == 'faculty') continue;

        // If specific semester was requested, filter by semester
        if (semester != null && semester > 0) {
          final semRaw = data['semester'];
          final studentSem = semRaw is int
              ? semRaw
              : (semRaw is num ? semRaw.toInt() : int.tryParse('$semRaw'));
          if (studentSem != null && studentSem != semester) {
            continue;
          }
        }

        targetUids.add(doc.id);
      }

      if (targetUids.isEmpty) {
        debugPrint('[NotificationDispatchService] No students found matching criteria (course: $course, sem: $semester)');
        return 0;
      }

      var batch = _db.batch();
      var count = 0;
      var totalCreated = 0;

      for (final studentUid in targetUids) {
        final ref = _db.collection('notifications').doc();
        final payload = <String, dynamic>{
          'uid': studentUid,
          'title': title.trim(),
          'body': body.trim(),
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
          'category': category.trim(),
          'senderRole': senderRole.trim(),
          'senderUid': currentUid,
          'senderName': senderName.trim(),
          'course': course.trim(),
          'semester': semester ?? 0,
          'topic': semester != null && semester > 0
              ? PushNotificationService.getCourseSemTopic(course, semester)
              : PushNotificationService.getCourseAllTopic(course),
        };

        if (subjectName != null && subjectName.trim().isNotEmpty) {
          payload['subjectName'] = subjectName.trim();
          payload['subject'] = subjectName.trim();
        }
        if (pdfUrl != null && pdfUrl.trim().isNotEmpty) {
          payload['pdfUrl'] = pdfUrl.trim();
          payload['fileUrl'] = pdfUrl.trim();
          payload['supabaseUrl'] = pdfUrl.trim();
        }
        if (resourceId != null && resourceId.trim().isNotEmpty) {
          payload['resourceId'] = resourceId.trim();
        }

        batch.set(ref, payload);
        count++;
        totalCreated++;

        if (count >= 400) {
          await batch.commit();
          batch = _db.batch();
          count = 0;
        }
      }

      if (count > 0) {
        await batch.commit();
      }

      // Dispatch Google FCM push notification to topic
      // This sends the notification to student phones even if their app is CLOSED / LOCKED
      final targetTopic = (semester != null && semester > 0)
          ? PushNotificationService.getCourseSemTopic(course, semester)
          : PushNotificationService.getCourseAllTopic(course);

      try {
        await FcmSenderService.instance.sendTopicNotification(
          topic: targetTopic,
          title: title.trim(),
          body: body.trim(),
          data: {
            'course': course.trim(),
            'semester': (semester ?? 0).toString(),
            'category': category.trim(),
            'pdfUrl': pdfUrl?.trim() ?? '',
            'subjectName': subjectName?.trim() ?? '',
            'resourceId': resourceId?.trim() ?? '',
          },
        );
      } catch (e) {
        debugPrint('[NotificationDispatchService] Error sending FCM push: $e');
      }

      debugPrint('[NotificationDispatchService] Successfully dispatched notification to $totalCreated students.');
      return totalCreated;
    } catch (e) {
      debugPrint('[NotificationDispatchService] Failed to dispatch notifications: $e');
      return 0;
    }
  }
}
