import 'dart:io';

import 'package:path_provider/path_provider.dart';

class FileCacheService {
  static const String _downloadsFolderName = 'downloads';

  Future<Directory> _downloadsDir() async {
    final baseDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${baseDir.path}/$_downloadsFolderName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> getCachedPdfFile(String noteId) async {
    final dir = await _downloadsDir();
    return File('${dir.path}/$noteId.pdf');
  }

  Future<bool> isCached(String noteId) async {
    final file = await getCachedPdfFile(noteId);
    return file.exists();
  }

  Future<List<File>> listCachedPdfFiles() async {
    final dir = await _downloadsDir();
    if (!await dir.exists()) return <File>[];

    final files = <File>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
        files.add(entity);
      }
    }

    final stats = <File, DateTime>{};
    for (final file in files) {
      stats[file] = (await file.stat()).modified;
    }
    files.sort((a, b) => (stats[b]!).compareTo(stats[a]!));
    return files;
  }

  Future<void> clearCache() async {
    final dir = await _downloadsDir();
    if (!await dir.exists()) return;

    await for (final entity in dir.list()) {
      if (entity is File) {
        await entity.delete();
      }
    }
  }

  Future<int> getCacheSizeBytes() async {
    try {
      final files = await listCachedPdfFiles();
      int total = 0;
      for (final file in files) {
        if (await file.exists()) {
          total += await file.length();
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<String> getFormattedCacheSize() async {
    final bytes = await getCacheSizeBytes();
    if (bytes <= 0) return '0 MB';
    final mb = bytes / (1024 * 1024);
    if (mb < 0.1) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${mb.toStringAsFixed(0)} MB';
  }
}
