import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../models/note_doc.dart';
import '../providers/theme_provider.dart';
import '../services/file_cache_service.dart';
import '../utils/app_haptics.dart';
import '../utils/note_download_helper.dart';

class NotePdfScreen extends StatefulWidget {
  final NoteDoc note;
  final bool autoDownload;

  const NotePdfScreen({
    super.key,
    required this.note,
    this.autoDownload = false,
  });

  @override
  State<NotePdfScreen> createState() => _NotePdfScreenState();
}

class _NotePdfScreenState extends State<NotePdfScreen> {
  final _cache = FileCacheService();
  final _dio = Dio();

  File? _cachedFile;
  double? _downloadProgress;
  bool _downloading = false;
  bool _checkingCache = true;
  String? _viewerErrorMessage;

  static const String _spinnerLottieUrl =
      'https://assets4.lottiefiles.com/packages/lf20_32NcN8.json';

  String get _heroTag => 'note_title_${widget.note.id}';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      if (await _cache.isCached(widget.note.id)) {
        final file = await _cache.getCachedPdfFile(widget.note.id);
        if (mounted) setState(() => _cachedFile = file);
      }

      if (widget.autoDownload) {
        await _downloadIfNeeded();
      }
    } finally {
      if (mounted) setState(() => _checkingCache = false);
    }
  }

  Future<void> _downloadIfNeeded() async {
    if (_cachedFile != null || _downloading) return;
    final url = NoteDownloadHelper.effectiveUrl(widget.note);

    if (url.isEmpty) return;

    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });

    final saveFile = await _cache.getCachedPdfFile(widget.note.id);

    try {
      if (mounted) {
        setState(() => _viewerErrorMessage = null);
      }
      await _dio.download(
        url,
        saveFile.path,
        onReceiveProgress: (received, total) {
          if (total <= 0) return;
          setState(() {
            _downloadProgress = received / total;
          });
        },
      );

      await AppHaptics.medium(context);
      if (mounted) setState(() => _cachedFile = saveFile);
      if (mounted) {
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
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(_friendlyDownloadError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasRemoteUrl = NoteDownloadHelper.effectiveUrl(
      widget.note,
    ).isNotEmpty;

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1D4ED8),
                Color(0xFF2563EB),
                Color(0xFF3B82F6),
              ],
            ),
          ),
        ),
        title: Hero(
          tag: _heroTag,
          child: Material(
            color: Colors.transparent,
            child: Text(
              widget.note.title.isEmpty ? 'PDF' : widget.note.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Download for offline',
            onPressed: () async {
              await _downloadIfNeeded();
            },
            icon: const Icon(Icons.download_for_offline_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_cachedFile != null)
            SfPdfViewer.file(
              _cachedFile!,
              pageLayoutMode: PdfPageLayoutMode.continuous,
            )
          else if (hasRemoteUrl && _viewerErrorMessage == null)
            SfPdfViewer.network(
              NoteDownloadHelper.effectiveUrl(widget.note),
              pageLayoutMode: PdfPageLayoutMode.continuous,
              onDocumentLoadFailed: (details) {
                if (!mounted) return;
                setState(() {
                  _viewerErrorMessage =
                      'Could not open PDF online. Check internet and try again.';
                });
              },
            )
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 56,
                      color: cs.onSurface.withOpacity(0.35),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _viewerErrorMessage ?? 'PDF not available',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_viewerErrorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'If already downloaded, open it from Downloads again.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (_checkingCache && _cachedFile == null)
            Container(
              color: cs.surface.withOpacity(0.85),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: ThemeProvider.brandPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Opening document…',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface.withOpacity(0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_downloading)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 32),
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.25),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 72,
                          width: 72,
                          child: Lottie.network(
                            _spinnerLottieUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.downloading_rounded,
                              size: 48,
                              color: ThemeProvider.brandPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _downloadProgress == null
                              ? 'Downloading…'
                              : 'Downloading ${(_downloadProgress! * 100).toStringAsFixed(0)}%',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: _downloadProgress,
                            backgroundColor: cs.surfaceContainerHighest,
                            color: ThemeProvider.brandAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _friendlyDownloadError(Object error) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('failed host lookup') ||
        raw.contains('socketexception') ||
        raw.contains('connection') ||
        raw.contains('network')) {
      return 'Download failed. No internet connection. Please turn on internet and try again.';
    }
    if (raw.contains('timed out') || raw.contains('timeout')) {
      return 'Download timed out. Please try again in a moment.';
    }
    return 'Download failed. Please try again.';
  }
}
