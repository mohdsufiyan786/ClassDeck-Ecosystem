import 'package:flutter/material.dart';

enum AssignmentStatus { active, pending, graded, draft }

class FacultySubject {
  final String id;
  final String title;
  final String code;
  final String course;
  final int semester;
  final String section;
  final int facultyCount;
  final int studentCount;
  final Color themeColor;
  final IconData iconData;

  const FacultySubject({
    required this.id,
    required this.title,
    required this.code,
    required this.course,
    required this.semester,
    required this.section,
    this.facultyCount = 1,
    this.studentCount = 0,
    this.themeColor = const Color(0xFF2563EB),
    this.iconData = Icons.menu_book_rounded,
  });

  static FacultySubject fromMap(String id, Map<String, dynamic> data) {
    return FacultySubject(
      id: id,
      title: (data['title'] ?? data['name'] ?? 'Untitled Subject').toString(),
      code: (data['code'] ?? 'SUB-101').toString(),
      course: (data['course'] ?? 'BCA').toString(),
      semester: (data['semester'] ?? 1) is int ? data['semester'] : 1,
      section: (data['section'] ?? 'Section A').toString(),
      studentCount: (data['studentCount'] ?? 0) is int ? data['studentCount'] : 0,
      facultyCount: (data['facultyCount'] ?? 1) is int ? data['facultyCount'] : 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'code': code,
      'course': course,
      'semester': semester,
      'section': section,
      'studentCount': studentCount,
      'facultyCount': facultyCount,
    };
  }
}

class FacultyStudent {
  final String id;
  final String name;
  final String email;
  final String rollNumber;
  final String course;
  final int semester;
  final String section;
  final bool isActive;
  final String avatarUrl;

  const FacultyStudent({
    required this.id,
    required this.name,
    required this.email,
    required this.rollNumber,
    required this.course,
    required this.semester,
    required this.section,
    this.isActive = true,
    this.avatarUrl = '',
  });

  static FacultyStudent fromMap(String id, Map<String, dynamic> data) {
    return FacultyStudent(
      id: id,
      name: (data['name'] ?? 'Student').toString(),
      email: (data['email'] ?? '').toString(),
      rollNumber: (data['rollNumber'] ?? data['roll'] ?? '').toString(),
      course: (data['course'] ?? '').toString(),
      semester: (data['semester'] ?? 1) is int ? data['semester'] : 1,
      section: (data['section'] ?? 'A').toString(),
      isActive: (data['isActive'] ?? true) as bool,
      avatarUrl: (data['profilePic'] ?? data['avatarUrl'] ?? '').toString(),
    );
  }
}

class FacultyAssignment {
  final String id;
  final String title;
  final String subject;
  final String courseSemester;
  final String section;
  final DateTime dueDate;
  final int submissionCount;
  final int totalStudents;
  final AssignmentStatus status;
  final Color tagColor;
  final IconData iconData;

  const FacultyAssignment({
    required this.id,
    required this.title,
    required this.subject,
    required this.courseSemester,
    required this.section,
    required this.dueDate,
    this.submissionCount = 0,
    this.totalStudents = 0,
    this.status = AssignmentStatus.active,
    this.tagColor = const Color(0xFF2563EB),
    this.iconData = Icons.assignment_rounded,
  });

  static FacultyAssignment fromMap(String id, Map<String, dynamic> data) {
    final dueRaw = data['dueDate'];
    DateTime dueDate = DateTime.now();
    if (dueRaw is DateTime) {
      dueDate = dueRaw;
    }

    return FacultyAssignment(
      id: id,
      title: (data['title'] ?? '').toString(),
      subject: (data['subject'] ?? '').toString(),
      courseSemester: (data['courseSemester'] ?? 'BCA 2nd Sem').toString(),
      section: (data['section'] ?? 'Section A').toString(),
      dueDate: dueDate,
      submissionCount: (data['submissionCount'] ?? 0) is int ? data['submissionCount'] : 0,
      totalStudents: (data['totalStudents'] ?? 0) is int ? data['totalStudents'] : 0,
    );
  }
}

class FacultyTimetableSlot {
  final String id;
  final String startTime;
  final String endTime;
  final String subject;
  final String room;
  final String section;
  final String professor;
  final bool isNoClass;
  final Color accentColor;

  const FacultyTimetableSlot({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.subject,
    this.room = '',
    this.section = '',
    this.professor = '',
    this.isNoClass = false,
    this.accentColor = const Color(0xFF2563EB),
  });
}
