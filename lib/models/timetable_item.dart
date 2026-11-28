import 'package:cloud_firestore/cloud_firestore.dart';

class TimeTableItem {
  final String id;
  final String course;
  final int semester;
  final String subjectId;
  final String subjectName;
  final String day;
  final String startTime;
  final String endTime;
  final String room;
  final String createdBy;
  final String authorType;
  final String facultyName;
  final String note;
  final String? fileUrl;
  final DateTime? createdAt;

  const TimeTableItem({
    required this.id,
    required this.course,
    required this.semester,
    required this.subjectId,
    required this.subjectName,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.room = '',
    this.createdBy = '',
    this.authorType = 'admin',
    this.facultyName = '',
    this.note = '',
    this.fileUrl,
    this.createdAt,
  });

  factory TimeTableItem.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final semRaw = data['semester'];
    final sem = semRaw is int
        ? semRaw
        : int.tryParse('$semRaw') ?? 1;

    DateTime? created;
    final cRaw = data['createdAt'] ?? data['timestamp'];
    if (cRaw is Timestamp) {
      created = cRaw.toDate();
    } else if (cRaw is int) {
      created = DateTime.fromMillisecondsSinceEpoch(cRaw);
    }

    final file = (data['pdfUrl'] ?? data['fileUrl'] ?? data['imageUrl'] ?? data['supabaseUrl'])?.toString().trim();

    return TimeTableItem(
      id: doc.id,
      course: (data['course'] ?? '').toString().trim(),
      semester: sem,
      subjectId: (data['subjectId'] ?? '').toString().trim(),
      subjectName: (data['subjectName'] ?? data['subject'] ?? data['title'] ?? 'Lecture').toString().trim(),
      day: (data['day'] ?? '').toString().trim(),
      startTime: (data['startTime'] ?? data['start'] ?? '').toString().trim(),
      endTime: (data['endTime'] ?? data['end'] ?? '').toString().trim(),
      room: (data['room'] ?? data['classroom'] ?? data['location'] ?? '').toString().trim(),
      createdBy: (data['createdBy'] ?? data['uploaderUid'] ?? '').toString().trim(),
      authorType: (data['authorType'] ?? 'admin').toString().trim(),
      facultyName: (data['facultyName'] ?? data['teacher'] ?? data['instructor'] ?? '').toString().trim(),
      note: (data['note'] ?? data['description'] ?? '').toString().trim(),
      fileUrl: (file != null && file.isNotEmpty) ? file : null,
      createdAt: created,
    );
  }

  /// Parses a time string like "09:30 AM", "9:30", "14:15", "10:00 PM" to minutes from midnight.
  static int? parseTimeToMinutes(String timeStr) {
    if (timeStr.isEmpty) return null;
    try {
      final clean = timeStr.trim().toUpperCase().replaceAll('.', '');
      final isPm = clean.endsWith('PM');
      final isAm = clean.endsWith('AM');
      final raw = clean.replaceAll('AM', '').replaceAll('PM', '').trim();
      final parts = raw.split(':');
      if (parts.isEmpty) return null;

      int hour = int.parse(parts[0].trim());
      int minute = parts.length > 1 ? int.parse(parts[1].trim()) : 0;

      if (isPm && hour < 12) hour += 12;
      if (isAm && hour == 12) hour = 0;

      return hour * 60 + minute;
    } catch (_) {
      return null;
    }
  }

  /// Returns true if this lecture is happening right now on [dayOfWeek].
  bool isOngoingNow(DateTime now, String currentDayName) {
    if (day.toLowerCase() != currentDayName.toLowerCase()) return false;
    final startMins = parseTimeToMinutes(startTime);
    final endMins = parseTimeToMinutes(endTime);
    if (startMins == null || endMins == null) return false;

    final nowMins = now.hour * 60 + now.minute;
    return nowMins >= startMins && nowMins <= endMins;
  }

  /// Returns true if this lecture is later today.
  bool isUpcomingToday(DateTime now, String currentDayName) {
    if (day.toLowerCase() != currentDayName.toLowerCase()) return false;
    final startMins = parseTimeToMinutes(startTime);
    if (startMins == null) return false;

    final nowMins = now.hour * 60 + now.minute;
    return startMins > nowMins;
  }

  /// Returns true if this lecture has ended for today.
  bool isFinishedToday(DateTime now, String currentDayName) {
    if (day.toLowerCase() != currentDayName.toLowerCase()) return false;
    final endMins = parseTimeToMinutes(endTime);
    if (endMins == null) return false;

    final nowMins = now.hour * 60 + now.minute;
    return endMins < nowMins;
  }
}
