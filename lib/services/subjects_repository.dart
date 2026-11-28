import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/default_subjects.dart';
import '../models/subject_item.dart';

/// Firestore `subjects` with `course` + `semester` filters (compound query).
/// Falls back to local [defaultSubjectsFor] when empty or permission-denied.
class SubjectsRepository {
  SubjectsRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const _collection = 'subjects';

  static bool _isPermissionDenied(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return true;
    }
    return e.toString().contains('permission-denied');
  }

  List<SubjectItem> _fallbackItems(String course, int sem) {
    return defaultSubjectsFor(course, sem)
        .map(
          (name) => SubjectItem(
            id: SubjectItem.localIdForName(name),
            name: name,
            course: course,
            semester: sem,
          ),
        )
        .toList();
  }

  /// Stream subject documents for the user's course & semester.
  Stream<List<SubjectItem>> watchSubjectItems(String course, int semester) {
    final sem = semester.clamp(1, 8);
    final fallback = _fallbackItems(course, sem);

    late final StreamSubscription<QuerySnapshot<Map<String, dynamic>>> sub;
    final controller = StreamController<List<SubjectItem>>(
      onCancel: () => sub.cancel(),
    );

    sub = _db
        .collection(_collection)
        .where('course', isEqualTo: course)
        .where('semester', isEqualTo: sem)
        .snapshots()
        .listen(
          (snap) {
            final items = snap.docs
                .map((d) {
                  final m = d.data();
                  final name = (m['name'] ?? '') as String;
                  if (name.trim().isEmpty) return null;
                  return SubjectItem(
                    id: d.id,
                    name: name.trim(),
                    course: course,
                    semester: sem,
                  );
                })
                .whereType<SubjectItem>()
                .toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );
            controller.add(items.isEmpty ? fallback : items);
          },
          onError: (Object e, StackTrace st) {
            if (_isPermissionDenied(e)) {
              sub.cancel();
              if (!controller.isClosed) {
                controller.add(fallback);
                controller.close();
              }
            } else if (!controller.isClosed) {
              controller.addError(e, st);
            }
          },
          onDone: () => controller.close(),
        );

    return controller.stream;
  }
}
