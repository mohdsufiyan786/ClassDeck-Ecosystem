import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore field `category`: `notice` | `circular` | `assignment` | `syllabus` | `notes`
enum AppNotificationKind { notice, circular, assignment, syllabus, notes }

class AppNotification {
  final String id;
  final String uid;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;
  final AppNotificationKind kind;
  final String? pdfUrl;
  final String? category;
  final String? subjectName;

  const AppNotification({
    required this.id,
    required this.uid,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.kind = AppNotificationKind.notice,
    this.pdfUrl,
    this.category,
    this.subjectName,
  });

  String get kindLabel {
    switch (kind) {
      case AppNotificationKind.circular:
        return 'Circular';
      case AppNotificationKind.assignment:
        return 'Assignment';
      case AppNotificationKind.syllabus:
        return 'Syllabus';
      case AppNotificationKind.notes:
        return 'Notes';
      default:
        return 'Notice';
    }
  }

  static AppNotificationKind _parseKind(Map<String, dynamic> data) {
    final raw = (data['category'] ?? data['type'] ?? 'notice').toString().toLowerCase().trim();
    if (raw == 'circular') return AppNotificationKind.circular;
    if (raw == 'assignment') return AppNotificationKind.assignment;
    if (raw == 'syllabus') return AppNotificationKind.syllabus;
    if (raw == 'notes' || raw == 'note') return AppNotificationKind.notes;
    return AppNotificationKind.notice;
  }

  static AppNotification fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['createdAt'];
    DateTime at;
    if (ts is Timestamp) {
      at = ts.toDate();
    } else if (ts is DateTime) {
      at = ts;
    } else {
      at = DateTime.fromMillisecondsSinceEpoch(0);
    }
    final rawPdf = (data['pdfUrl'] ?? data['fileUrl'] ?? data['supabaseUrl'])?.toString().trim();
    return AppNotification(
      id: doc.id,
      uid: (data['uid'] ?? '') as String,
      title: (data['title'] ?? '') as String,
      body: (data['body'] ?? '') as String,
      isRead: data['isRead'] == true,
      createdAt: at,
      kind: _parseKind(data),
      pdfUrl: (rawPdf != null && rawPdf.isNotEmpty) ? rawPdf : null,
      category: (data['category'] ?? data['type'])?.toString(),
      subjectName: (data['subjectName'] ?? data['subject'])?.toString(),
    );
  }
}
