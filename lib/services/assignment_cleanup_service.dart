import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'supabase_storage_service.dart';

class AssignmentCleanupService {
  static bool _isRunning = false;

  /// Scans all assignments in Firestore, checks if their deadline has passed,
  /// deletes their PDF files from Supabase Storage, and deletes the Firestore document.
  /// Prevents garbage files from accumulating in Supabase.
  static Future<void> cleanupExpiredAssignments() async {
    if (_isRunning) return;
    _isRunning = true;
    try {
      final now = DateTime.now();
      final snapshot = await FirebaseFirestore.instance
          .collection('assignments')
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final deadlineRaw = data['deadlineAt'] ?? data['deadline'];
        if (deadlineRaw is Timestamp) {
          final deadlineDate = deadlineRaw.toDate();
          if (deadlineDate.isBefore(now)) {
            // Deadline expired: purge file from Supabase Storage
            final storagePath = (data['storagePath'] ?? '').toString();
            final fileUrl = (data['pdfUrl'] ?? data['fileUrl'] ?? '').toString();

            if (storagePath.isNotEmpty || fileUrl.isNotEmpty) {
              await SupabaseStorageService.deleteFile(
                storagePath: storagePath,
                publicUrl: fileUrl,
              );
            }

            // Remove Firestore record
            await doc.reference.delete();
            debugPrint('[AssignmentCleanup] Purged expired assignment "${data['title']}" and its Supabase PDF');
          }
        }
      }
    } catch (e) {
      debugPrint('[AssignmentCleanup] Failed to cleanup expired assignments: $e');
    } finally {
      _isRunning = false;
    }
  }

  /// Helper to delete a single assignment from both Supabase Storage and Firestore.
  static Future<void> deleteAssignment(DocumentSnapshot<Map<String, dynamic>> doc) async {
    try {
      final data = doc.data() ?? {};
      final storagePath = (data['storagePath'] ?? '').toString();
      final fileUrl = (data['pdfUrl'] ?? data['fileUrl'] ?? '').toString();

      if (storagePath.isNotEmpty || fileUrl.isNotEmpty) {
        await SupabaseStorageService.deleteFile(
          storagePath: storagePath,
          publicUrl: fileUrl,
        );
      }

      await doc.reference.delete();
      debugPrint('[AssignmentCleanup] Deleted assignment ${doc.id} and its Supabase PDF');
    } catch (e) {
      debugPrint('[AssignmentCleanup] Error deleting assignment: $e');
      rethrow;
    }
  }
}
