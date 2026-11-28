import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models/note_doc.dart';
import '../services/file_cache_service.dart';
import 'app_haptics.dart';

class NoteDownloadHelper {
  NoteDownloadHelper._();

  static String effectiveUrl(NoteDoc note) {
    if (note.supabaseUrl != null && note.supabaseUrl!.trim().isNotEmpty) {
      return note.supabaseUrl!.trim();
    }
    return note.pdfUrl.trim();
  }

  static Future<bool> downloadToCache(
    BuildContext context,
    NoteDoc note,
  ) async {
    final url = effectiveUrl(note);
    if (url.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('No PDF link on this note'),
          ),
        );
      }
      return false;
    }

    final cache = FileCacheService();
    final dio = Dio();
    final saveFile = await cache.getCachedPdfFile(note.id);

    try {
      await dio.download(url, saveFile.path);
      if (!context.mounted) return true;
      await AppHaptics.heavy(context);
      if (!context.mounted) return true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: const Row(
            children: [
              Icon(Icons.offline_pin_rounded, color: Colors.white),
              SizedBox(width: 10),
              Expanded(child: Text('Saved for offline reading')),
            ],
          ),
        ),
      );
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(_friendlyDownloadError(e)),
          ),
        );
      }
      return false;
    }
  }

  static String _friendlyDownloadError(Object error) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('failed host lookup') ||
        raw.contains('socketexception') ||
        raw.contains('network') ||
        raw.contains('connection')) {
      return 'Download failed. No internet connection. Please turn on internet and retry.';
    }
    if (raw.contains('timeout') || raw.contains('timed out')) {
      return 'Download timed out. Please retry after a moment.';
    }
    return 'Download failed. Please try again.';
  }
}
