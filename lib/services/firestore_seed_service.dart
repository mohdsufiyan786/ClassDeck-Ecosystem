import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/default_subjects.dart';

/// Populates demo `subjects` + `notes` for BCA & MCA (semesters 1–6).
/// Requires Firestore rules that allow authenticated writes to `subjects`
/// (see `firestore.rules` comments).
class FirestoreSeedService {
  FirestoreSeedService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const _dummyPdf =
      'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf';

  /// [uploaderUid] must be the signed-in user's uid (Firestore rules).
  Future<SeedResult> seedBcaMcaDemo({required String uploaderUid}) async {
    final subjectsCol = _db.collection('subjects');
    final notesCol = _db.collection('notes');
    int subjectsWritten = 0;
    int notesWritten = 0;

    final courses = ['BCA', 'MCA'];
    for (final course in courses) {
      for (var sem = 1; sem <= 6; sem++) {
        final subNames = _subjectNames(course, sem);
        for (final name in subNames) {
          final ref = subjectsCol.doc();
          await ref.set({
            'name': name,
            'course': course,
            'semester': sem,
          });
          subjectsWritten++;

          for (var unit = 1; unit <= 2; unit++) {
            await notesCol.add({
              'title': '$name — Unit $unit (demo PDF)',
              'subjectId': ref.id,
              'subject': name,
              'unit': unit,
              'course': course,
              'semester': sem,
              'category': 'notes',
              'fileUrl': _dummyPdf,
              'uploaderUid': uploaderUid,
              'uploaderName': 'NoteVerse Seed',
              'timestamp': FieldValue.serverTimestamp(),
              'viewCount': 0,
            });
            notesWritten++;
          }
        }
      }
    }

    return SeedResult(
      subjectsWritten: subjectsWritten,
      notesWritten: notesWritten,
    );
  }

  /// Sample in-app notifications for the signed-in user (optional).
  Future<void> seedNotificationsForUser(String uid) async {
    if (uid.isEmpty) return;
    final col = _db.collection('notifications');
    await col.add({
      'uid': uid,
      'title': 'Welcome to NoteVerse',
      'body': 'Your subjects are synced from Firestore. Tap Library → Notes.',
      'isRead': false,
      'category': 'notice',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await col.add({
      'uid': uid,
      'title': 'Demo data',
      'body': 'If you ran the developer seed, open Notes to browse units.',
      'isRead': false,
      'category': 'circular',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static List<String> _subjectNames(String course, int sem) {
    if (course == 'BCA') {
      return defaultSubjectsFor('BCA', sem);
    }
    if (course == 'MCA') {
      switch (sem) {
        case 1:
          return ['Discrete Mathematics', 'Programming Lab'];
        case 2:
          return ['Data Structures', 'Computer Organization'];
        case 3:
          return ['Design & Analysis of Algorithms', 'DBMS'];
        case 4:
          return ['Operating Systems', 'Software Engineering'];
        case 5:
          return ['Machine Learning Basics', 'Cloud Computing'];
        case 6:
          return ['Project Work', 'Elective Seminar'];
        default:
          return ['Core Subject'];
      }
    }
    return ['Core Subject'];
  }
}

class SeedResult {
  final int subjectsWritten;
  final int notesWritten;

  SeedResult({
    required this.subjectsWritten,
    required this.notesWritten,
  });
}
