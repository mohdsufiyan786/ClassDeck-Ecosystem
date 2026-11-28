import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification.dart';

class NotificationsRepository {
  NotificationsRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const _collection = 'notifications';

  /// Live count of unread rows for [uid].
  /// Uses only `where('uid')` so no composite index is required; filters `isRead` client-side.
  Stream<int> watchUnreadCount(String uid) {
    if (uid.isEmpty) {
      return Stream.value(0);
    }
    return _db
        .collection(_collection)
        .where('uid', isEqualTo: uid)
        .snapshots()
        .map((s) {
          var n = 0;
          for (final d in s.docs) {
            final read = d.data()['isRead'];
            if (read != true) n++;
          }
          return n;
        });
  }

  Stream<List<AppNotification>> watchAllForUser(String uid) {
    if (uid.isEmpty) {
      return Stream.value([]);
    }
    return _db
        .collection(_collection)
        .where('uid', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .map((s) {
          final list = s.docs.map(AppNotification.fromDoc).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Future<void> markAllRead(String uid) async {
    if (uid.isEmpty) return;
    try {
      final qs = await _db
          .collection(_collection)
          .where('uid', isEqualTo: uid)
          .get();
      final batch = _db.batch();
      var any = false;
      for (final d in qs.docs) {
        if (d.data()['isRead'] == true) continue;
        batch.update(d.reference, {'isRead': true});
        any = true;
      }
      if (any) await batch.commit();
    } catch (_) {
      // Rules/index/network — don't block notification list.
    }
  }

  /// Deletes all notifications for the given user [uid].
  Future<void> clearAll(String uid) async {
    if (uid.isEmpty) return;
    try {
      final qs = await _db
          .collection(_collection)
          .where('uid', isEqualTo: uid)
          .get();
      if (qs.docs.isEmpty) return;

      final batch = _db.batch();
      for (final doc in qs.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (_) {}
  }

  /// Deletes a single notification by [id].
  Future<void> deleteNotification(String id) async {
    if (id.isEmpty) return;
    try {
      await _db.collection(_collection).doc(id).delete();
    } catch (_) {}
  }
}
