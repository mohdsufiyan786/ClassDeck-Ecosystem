import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import 'push_notification_service.dart';

/// Listens in real-time to the current student's notifications in Firestore.
/// When a faculty or admin posts notes, notices, or assignments targeting this student,
/// this service immediately triggers the animated top banner.
class InAppNotificationListener {
  InAppNotificationListener._();
  static final InAppNotificationListener instance = InAppNotificationListener._();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  String? _listeningUid;
  late DateTime _sessionStartTime;
  final Set<String> _alreadyShownDocIds = <String>{};

  /// Starts listening to new notifications for the given student UID.
  void startListening(String uid) {
    if (uid.isEmpty) return;
    if (_listeningUid == uid && _subscription != null) return;

    stopListening();

    _listeningUid = uid;
    // Only alert for notifications created after this app session started
    _sessionStartTime = DateTime.now().subtract(const Duration(seconds: 2));

    try {
      _subscription = FirebaseFirestore.instance
          .collection('notifications')
          .where('uid', isEqualTo: uid)
          .snapshots()
          .listen(
        (snapshot) {
          for (final change in snapshot.docChanges) {
            if (change.type == DocumentChangeType.added) {
              final doc = change.doc;
              if (_alreadyShownDocIds.contains(doc.id)) continue;

              final data = doc.data();
              if (data == null) continue;

              final ts = data['createdAt'];
              DateTime? createdAt;
              if (ts is Timestamp) {
                createdAt = ts.toDate();
              } else if (ts is DateTime) {
                createdAt = ts;
              }

              // Only trigger if document was created during the active session
              if (createdAt != null && createdAt.isAfter(_sessionStartTime)) {
                _alreadyShownDocIds.add(doc.id);
                final notification = AppNotification.fromDoc(doc);

                debugPrint('[InAppNotificationListener] New notification triggered: ${notification.title}');
                PushNotificationService.instance.showSystemNotification(
                  title: notification.title.isNotEmpty ? notification.title : 'New Update',
                  body: notification.body,
                  payload: notification.pdfUrl,
                );
              }
            }
          }
        },
        onError: (e) {
          debugPrint('[InAppNotificationListener] Error listening to notifications: $e');
        },
      );
      debugPrint('[InAppNotificationListener] Started listening for student: $uid');
    } catch (e) {
      debugPrint('[InAppNotificationListener] Exception starting listener: $e');
    }
  }

  /// Stops listening and clears session cache.
  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
    _listeningUid = null;
    _alreadyShownDocIds.clear();
  }
}
