import 'package:cloud_firestore/cloud_firestore.dart';

class NoteDoc {
  final String id;
  final String title;
  /// Legacy display name; may duplicate subject title when [subjectId] is set.
  final String subject;
  /// Firestore subject document id (Sufiyan strategy).
  final String subjectId;
  final String unit;
  final String category;
  final String course;
  final int semester;
  final String uploaderUid;
  final String uploaderName;
  final String pdfUrl;
  final String? supabaseUrl;
  final DateTime createdAt;
  final String? status;

  const NoteDoc({
    required this.id,
    required this.title,
    required this.subject,
    required this.subjectId,
    required this.unit,
    required this.category,
    required this.course,
    required this.semester,
    required this.uploaderUid,
    required this.uploaderName,
    required this.pdfUrl,
    required this.supabaseUrl,
    required this.createdAt,
    required this.status,
  });

  static String _pdfUrlFromData(Map<String, dynamic> data) {
    for (final k in ['pdfUrl', 'fileUrl', 'fileurl']) {
      final v = data[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return '';
  }

  static String _unitString(Map<String, dynamic> data) {
    final u = data['unit'];
    if (u == null) return '';
    if (u is int) return '$u';
    if (u is num) return '${u.toInt()}';
    return u.toString();
  }

  static NoteDoc fromMap(String id, Map<String, dynamic> data) {
    final createdRaw = data['createdAt'] ?? data['timestamp'];
    final createdAt = createdRaw is Timestamp
        ? createdRaw.toDate()
        : (createdRaw is DateTime
            ? createdRaw
            : (createdRaw is int
                ? DateTime.fromMillisecondsSinceEpoch(createdRaw)
                : DateTime.fromMillisecondsSinceEpoch(0)));

    final semRaw = data['semester'];
    final semester = semRaw is int
        ? semRaw
        : (semRaw is num ? semRaw.toInt() : (int.tryParse('$semRaw') ?? 0));

    final sid = (data['subjectId'] ?? '') as String;

    return NoteDoc(
      id: id,
      title: (data['title'] ?? '') as String,
      subject: (data['subject'] ?? data['subjectName'] ?? '') as String,
      subjectId: sid,
      unit: _unitString(data),
      category: (data['category'] ?? '') as String,
      course: (data['course'] ?? '') as String,
      semester: semester,
      uploaderUid: (data['uploaderUid'] ?? '') as String,
      uploaderName: (data['uploaderName'] ?? '') as String,
      pdfUrl: _pdfUrlFromData(data),
      supabaseUrl: data['supabaseUrl'] as String?,
      createdAt: createdAt,
      status: data['status'] as String?,
    );
  }

  int? get unitAsInt {
    final u = int.tryParse(unit);
    return u;
  }

  /// Published or faculty approved notes are visible to students.
  bool get isVisibleToStudents {
    final s = status?.trim().toLowerCase();
    if (s == null || s.isEmpty) return true;
    return s == 'published' || s == 'approved';
  }
}
