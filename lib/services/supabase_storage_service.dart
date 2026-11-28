import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_secrets.dart';
import '../models/note_doc.dart';

class SupabaseStorageService {
  static const String _bucket = AppSecrets.supabasePdfBucket;

  /// Firebase users are not Supabase Auth users by default. Anonymous sign-in gives an
  /// `authenticated` JWT so Storage RLS policies that require it can pass. If your
  /// bucket allows the `anon` role directly, this is optional.
  static Future<void> ensureSessionForStorageUpload() async {
    final auth = Supabase.instance.client.auth;
    if (auth.currentSession != null) return;
    try {
      await auth.signInAnonymously();
    } catch (_) {
      // Anonymous provider may be disabled; rely on Storage policies for `anon` instead.
    }
  }

  /// Removes characters unsafe for storage keys and collapses empty segments.
  static String sanitizePathSegment(String raw, String fallback) {
    var s = raw.trim();
    if (s.isEmpty) return fallback;
    // No path separators or control chars; keep spaces for readability (e.g. "Data Structure").
    s = s.replaceAll(RegExp(r'[/\\\x00-\x1f\x7f]'), '_');
    s = s.replaceAll(RegExp(r'^\.+|\.+$'), '');
    s = s.trim();
    return s.isEmpty ? fallback : s;
  }

  /// Layout: `{course}/Semester {n}/{subject}/unit_{unit}_{timestamp}.pdf`
  static String buildNoteStoragePath({
    required String course,
    required int semester,
    required String subject,
    required String unit,
  }) {
    final coursePart = sanitizePathSegment(course, 'course');
    final semPart = 'Semester ${semester.clamp(1, 8)}';
    final subjectPart = sanitizePathSegment(subject, 'subject');
    final unitPart = sanitizePathSegment(unit, '0');
    final ts = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'unit_${unitPart}_$ts.pdf';
    return '$coursePart/$semPart/$subjectPart/$fileName';
  }

  static String buildFacultyVerificationPath({
    required String uid,
    required String segment,
    required String fileName,
  }) {
    final u = sanitizePathSegment(uid, 'user');
    final seg = sanitizePathSegment(segment, 'doc');
    return 'faculty_verification/$u/$seg/$fileName';
  }

  /// Layout: `assignments/{course}/Semester {n}/{subject}/{timestamp}_{file}`
  static String buildAssignmentStoragePath({
    required String course,
    required int semester,
    required String subject,
    required String fileName,
  }) {
    final coursePart = sanitizePathSegment(course, 'course');
    final semPart = 'Semester ${semester.clamp(1, 8)}';
    final subjectPart = sanitizePathSegment(subject, 'subject');
    final safeFile = sanitizePathSegment(fileName, 'assignment.pdf');
    final ts = DateTime.now().millisecondsSinceEpoch;
    return 'assignments/$coursePart/$semPart/$subjectPart/${ts}_$safeFile';
  }

  /// Layout: `syllabus/{course}/Semester {n}/{subject}/{timestamp}_{file}`
  static String buildSyllabusStoragePath({
    required String course,
    required int semester,
    required String subject,
    required String fileName,
  }) {
    final coursePart = sanitizePathSegment(course, 'course');
    final semPart = 'Semester ${semester.clamp(1, 8)}';
    final subjectPart = sanitizePathSegment(subject, 'subject');
    final safeFile = sanitizePathSegment(fileName, 'syllabus.pdf');
    final ts = DateTime.now().millisecondsSinceEpoch;
    return 'syllabus/$coursePart/$semPart/$subjectPart/${ts}_$safeFile';
  }

  /// Layout: `pyqs/{course}/Semester {n}/{subject}/{timestamp}_{file}`
  static String buildPyqsStoragePath({
    required String course,
    required int semester,
    required String subject,
    required String fileName,
  }) {
    final coursePart = sanitizePathSegment(course, 'course');
    final semPart = 'Semester ${semester.clamp(1, 8)}';
    final subjectPart = sanitizePathSegment(subject, 'subject');
    final safeFile = sanitizePathSegment(fileName, 'pyq.pdf');
    final ts = DateTime.now().millisecondsSinceEpoch;
    return 'pyqs/$coursePart/$semPart/$subjectPart/${ts}_$safeFile';
  }

  /// Uploads [file] to bucket [_bucket] at [storagePath]. Returns the public URL.
  /// Throws if upload fails or URL cannot be resolved — do not write Firestore unless this completes.
  Future<String> uploadPdfFile({
    required File file,
    required String storagePath,
  }) async {
    if (storagePath.trim().isEmpty) {
      throw ArgumentError.value(storagePath, 'storagePath', 'must be non-empty');
    }
    final normalizedPath = storagePath
        .split('/')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .join('/');
    if (normalizedPath.isEmpty) {
      throw ArgumentError('Resolved storage path is empty');
    }

    await ensureSessionForStorageUpload();

    final client = Supabase.instance.client.storage.from(_bucket);
    await client.upload(
      normalizedPath,
      file,
      fileOptions: const FileOptions(
        upsert: true,
        contentType: 'application/pdf',
      ),
    );

    final publicUrl = client.getPublicUrl(normalizedPath);
    if (publicUrl.isEmpty) {
      throw StateError('Supabase returned an empty public URL for $normalizedPath');
    }
    return publicUrl;
  }

  /// Uploads any document/image file (PDF, PNG, JPG) to bucket [_bucket] at [storagePath].
  /// Returns the public URL.
  Future<String> uploadDocumentFile({
    required File file,
    required String storagePath,
    String? contentType,
  }) async {
    if (storagePath.trim().isEmpty) {
      throw ArgumentError.value(storagePath, 'storagePath', 'must be non-empty');
    }
    final normalizedPath = storagePath
        .split('/')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .join('/');
    if (normalizedPath.isEmpty) {
      throw ArgumentError('Resolved storage path is empty');
    }

    await ensureSessionForStorageUpload();

    final client = Supabase.instance.client.storage.from(_bucket);
    final ext = normalizedPath.split('.').last.toLowerCase();
    String detectedType = contentType ?? 'application/octet-stream';
    if (ext == 'pdf') {
      detectedType = 'application/pdf';
    } else if (ext == 'png') {
      detectedType = 'image/png';
    } else if (ext == 'jpg' || ext == 'jpeg') {
      detectedType = 'image/jpeg';
    }

    await client.upload(
      normalizedPath,
      file,
      fileOptions: FileOptions(
        upsert: true,
        contentType: detectedType,
      ),
    );

    final publicUrl = client.getPublicUrl(normalizedPath);
    if (publicUrl.isEmpty) {
      throw StateError('Supabase returned an empty public URL for $normalizedPath');
    }
    return publicUrl;
  }

  /// Deletes a file from Supabase Storage by either its [storagePath] or [publicUrl].
  /// Cleans up garbage files automatically.
  static Future<bool> deleteFile({
    String? storagePath,
    String? publicUrl,
    String? bucket,
  }) async {
    try {
      final targetBucket = bucket ?? _bucket;
      String? cleanPath = storagePath?.trim();

      if (cleanPath == null || cleanPath.isEmpty) {
        if (publicUrl != null && publicUrl.trim().isNotEmpty) {
          cleanPath = extractStoragePathFromUrl(publicUrl, targetBucket);
        }
      }

      if (cleanPath == null || cleanPath.isEmpty) {
        return false;
      }

      // Strip leading slashes
      cleanPath = cleanPath.replaceFirst(RegExp(r'^/+'), '');

      await ensureSessionForStorageUpload();

      final client = Supabase.instance.client.storage.from(targetBucket);
      await client.remove([cleanPath]);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Extracts the relative storage path inside [bucket] from a public Supabase URL.
  /// Example: https://qqvwozjwzngxfidvdfeu.supabase.co/storage/v1/object/public/note-files/assignments/...
  static String? extractStoragePathFromUrl(String url, [String bucket = _bucket]) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;

      final bucketIdx = segments.indexOf(bucket);
      if (bucketIdx != -1 && bucketIdx < segments.length - 1) {
        final subPath = segments.sublist(bucketIdx + 1).join('/');
        return Uri.decodeComponent(subPath);
      }

      final publicIdx = segments.indexOf('public');
      if (publicIdx != -1 && publicIdx < segments.length - 2) {
        final subPath = segments.sublist(publicIdx + 2).join('/');
        return Uri.decodeComponent(subPath);
      }
    } catch (_) {}
    return null;
  }

  /// Discovers notes directly from Supabase Storage bucket for a given subject.
  static Future<List<NoteDoc>> listNotesFromStorage({
    required String course,
    required int semester,
    required String subject,
    int? unit,
  }) async {
    try {
      final client = Supabase.instance.client.storage.from(_bucket);
      final coursePart = sanitizePathSegment(course, 'course');
      final semPart = 'Semester ${semester.clamp(1, 8)}';
      final subjectPart = sanitizePathSegment(subject, 'subject');
      final prefix = '$coursePart/$semPart/$subjectPart';

      final files = await client.list(path: prefix);
      final List<NoteDoc> items = [];
      for (final f in files) {
        if (!f.name.toLowerCase().endsWith('.pdf')) continue;

        String unitStr = '1';
        final match = RegExp(r'unit_(\d+)', caseSensitive: false).firstMatch(f.name);
        if (match != null) {
          unitStr = match.group(1) ?? '1';
        }
        if (unit != null && unit.toString() != unitStr) continue;

        final fullPath = '$prefix/${f.name}';
        final url = client.getPublicUrl(fullPath);

        String cleanTitle = f.name.replaceAll('.pdf', '');
        if (cleanTitle.startsWith('unit_')) {
          cleanTitle = '$subject - Unit $unitStr Notes';
        }

        items.add(NoteDoc(
          id: 'storage_${f.id ?? f.name}',
          title: cleanTitle,
          subject: subject,
          subjectId: '',
          unit: unitStr,
          category: 'notes',
          course: course,
          semester: semester,
          uploaderUid: '',
          uploaderName: 'Faculty Repository',
          pdfUrl: url,
          supabaseUrl: url,
          createdAt: DateTime.tryParse(f.createdAt ?? '') ?? DateTime.now(),
          status: 'published',
        ));
      }
      return items;
    } catch (e) {
      debugPrint('[SupabaseStorageService] listNotesFromStorage error: $e');
      return [];
    }
  }

  /// Discovers PYQ files directly from Supabase Storage bucket.
  static Future<List<NoteDoc>> listPyqsFromStorage({
    required String course,
    required int semester,
    required String subject,
  }) async {
    try {
      final client = Supabase.instance.client.storage.from(_bucket);
      final coursePart = sanitizePathSegment(course, 'course');
      final semPart = 'Semester ${semester.clamp(1, 8)}';
      final subjectPart = sanitizePathSegment(subject, 'subject');
      final prefix = 'pyqs/$coursePart/$semPart/$subjectPart';

      final files = await client.list(path: prefix);
      final List<NoteDoc> items = [];
      for (final f in files) {
        if (!f.name.toLowerCase().endsWith('.pdf')) continue;

        final fullPath = '$prefix/${f.name}';
        final url = client.getPublicUrl(fullPath);

        String cleanTitle = f.name.replaceAll('.pdf', '');
        cleanTitle = cleanTitle.replaceFirst(RegExp(r'^\d+_'), '');
        cleanTitle = cleanTitle.replaceAll('_', ' ').replaceAll('-', ' ').trim();
        if (cleanTitle.isEmpty) cleanTitle = '$subject Past Paper';

        items.add(NoteDoc(
          id: 'storage_pyq_${f.id ?? f.name}',
          title: cleanTitle,
          subject: subject,
          subjectId: '',
          unit: '',
          category: 'pyq',
          course: course,
          semester: semester,
          uploaderUid: '',
          uploaderName: 'Faculty Upload',
          pdfUrl: url,
          supabaseUrl: url,
          createdAt: DateTime.tryParse(f.createdAt ?? '') ?? DateTime.now(),
          status: 'published',
        ));
      }
      return items;
    } catch (e) {
      debugPrint('[SupabaseStorageService] listPyqsFromStorage error: $e');
      return [];
    }
  }
}
