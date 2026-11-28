import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/file_cache_service.dart';
import '../services/gemini_service.dart';
import '../utils/app_haptics.dart';

/// ClassDeck AI Study Desk:
/// High-productivity, distraction-free academic assistant.
/// Seamlessly matches the Home Screen design system (Outfits typography, slate cards, clean borders).
/// Eliminates bulky cards and modal popups in favor of full in-page workflow and compact quick-action pills.
class AiLabScreen extends StatefulWidget {
  final bool isActive;

  const AiLabScreen({super.key, this.isActive = true});

  @override
  State<AiLabScreen> createState() => _AiLabScreenState();
}

class _AiLabScreenState extends State<AiLabScreen> {
  final _cache = FileCacheService();
  final _gemini = GeminiService();
  final _chatScrollController = ScrollController();
  final _inputController = TextEditingController();
  final _focusNode = FocusNode();

  List<File> _cachedFiles = [];
  File? _activePdfFile;
  String _extractedText = '';
  bool _isExtracting = false;
  bool _isThinking = false;

  final List<_ChatMessage> _messages = [];

  // Compact quick action presets (No cards - lightweight pill capsules)
  final List<_ActionPreset> _presets = const [
    _ActionPreset(
      icon: Icons.bolt_rounded,
      label: 'Revision Summary',
      prompt:
          'Provide a crisp, high-yield bulleted revision summary of key concepts, formulas, and exam highlights for this topic.',
    ),
    _ActionPreset(
      icon: Icons.functions_rounded,
      label: 'Formula Sheet',
      prompt:
          'Generate a structured formula cheat sheet with all essential equations, variable definitions, and SI units.',
    ),
    _ActionPreset(
      icon: Icons.quiz_outlined,
      label: '5 Practice MCQs',
      prompt:
          'Create 5 challenging exam-style MCQs with 4 options each (A, B, C, D), followed by the correct answer and brief rationale.',
    ),
    _ActionPreset(
      icon: Icons.lightbulb_outline_rounded,
      label: 'Explain Simply',
      prompt:
          'Explain the core concept step-by-step using simple intuitive language, clear bullet points, and an easy real-world analogy.',
    ),
    _ActionPreset(
      icon: Icons.menu_book_rounded,
      label: 'Key Definitions',
      prompt:
          'List the top 7 most important technical definitions and terms from this topic with exact exam-ready explanations.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadCachedPdfs();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _focusNode.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCachedPdfs() async {
    try {
      final files = await _cache.listCachedPdfFiles();
      final deduped = <String, File>{};
      for (final file in files) {
        deduped[file.path] = file;
      }
      final uniqueFiles = deduped.values.toList();
      if (!mounted) return;

      setState(() {
        _cachedFiles = uniqueFiles;
        if (uniqueFiles.isNotEmpty && _activePdfFile == null) {
          _activePdfFile = uniqueFiles.first;
        }
      });

      if (_activePdfFile != null) {
        _extractTextForPdf(_activePdfFile!);
      }
    } catch (_) {
      // Non-blocking fallback
    }
  }

  Future<void> _extractTextForPdf(File file) async {
    setState(() => _isExtracting = true);
    try {
      final bytes = await file.readAsBytes();
      final extracted = await _gemini.extractStudyTextFromPdf(bytes);
      if (mounted) {
        setState(() {
          _extractedText = extracted;
          _isExtracting = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _extractedText = '';
          _isExtracting = false;
        });
      }
    }
  }

  void _switchActivePdf(File? file) {
    AppHaptics.selection(context);
    setState(() {
      _activePdfFile = file;
      _extractedText = '';
    });
    if (file != null) {
      _extractTextForPdf(file);
    }
  }

  void _clearChat() {
    AppHaptics.medium(context);
    setState(() {
      _messages.clear();
    });
  }

  Future<void> _sendMessage(String query) async {
    final text = query.trim();
    if (text.isEmpty || _isThinking) return;

    AppHaptics.light(context);
    setState(() {
      _messages.add(_ChatMessage(role: _ChatRole.user, text: text));
      _inputController.clear();
      _isThinking = true;
    });
    _scrollToBottom();

    try {
      final answer = await _gemini.chatReply(
        userMessage: text,
        extractedText: _extractedText.isNotEmpty ? _extractedText : null,
        history: _messages
            .map(
              (m) => GeminiChatTurn(
                isUser: m.role == _ChatRole.user,
                text: m.text,
              ),
            )
            .toList(),
      );

      if (mounted) {
        setState(() {
          _messages.add(
            _ChatMessage(
              role: _ChatRole.ai,
              text: answer.isNotEmpty
                  ? answer
                  : 'I could not generate a response. Please check your query and try again.',
            ),
          );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _messages.add(
            const _ChatMessage(
              role: _ChatRole.ai,
              text:
                  'Unable to connect to AI study coach. Please verify internet connection and retry.',
            ),
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isThinking = false);
      }
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollController.hasClients) return;
      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });

    // Secondary post-frame check for when text layouts expand
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted && _chatScrollController.hasClients) {
        final max = _chatScrollController.position.maxScrollExtent;
        if ((max - _chatScrollController.offset).abs() > 4) {
          _chatScrollController.animateTo(
            max,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          );
        }
      }
    });
  }

  String _cleanFileName(String path) {
    final rawName = path.split(Platform.pathSeparator).last;
    return rawName.replaceAll('.pdf', '').replaceAll('_', ' ');
  }

  // ── Note Picker Bottom Sheet ───────────────────────────────────────────────
  void _showNotePickerModal(bool isDark) {
    AppHaptics.light(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Select Study Context',
                  style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose a cached note to prioritize in AI answers, or switch to general mode.',
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      color: Color(0xFF2563EB),
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'General Study Mode',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                    ),
                  ),
                  subtitle: Text(
                    'Answers from full academic knowledge base',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  trailing: _activePdfFile == null
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF2563EB),
                          size: 20,
                        )
                      : null,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _switchActivePdf(null);
                  },
                ),
                if (_cachedFiles.isNotEmpty) ...[
                  const Divider(height: 14),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _cachedFiles.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, i) {
                        final file = _cachedFiles[i];
                        final isSelected = _activePdfFile?.path == file.path;
                        final name = _cleanFileName(file.path);

                        return ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 10),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6366F1)
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.picture_as_pdf_rounded,
                              color: Color(0xFF6366F1),
                              size: 20,
                            ),
                          ),
                          title: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 13.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F1E4A),
                            ),
                          ),
                          subtitle: Text(
                            'Cached note document',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: Color(0xFF2563EB),
                                  size: 20,
                                )
                              : null,
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _switchActivePdf(file);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Voice Input Dialog ─────────────────────────────────────────────────────
  void _showVoiceModal(bool isDark) {
    AppHaptics.medium(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                ),
                child: const Icon(
                  Icons.mic_rounded,
                  color: Color(0xFF2563EB),
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Speak your doubt clearly',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Or tap a common student question below:',
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _buildSamplePromptChip(
                    ctx,
                    'Explain Newton\'s second law with formula',
                  ),
                  _buildSamplePromptChip(
                    ctx,
                    'What is the difference between RAM and ROM?',
                  ),
                  _buildSamplePromptChip(
                    ctx,
                    'Derive the kinetic energy equation',
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSamplePromptChip(BuildContext ctx, String query) {
    return ActionChip(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      label: Text(
        query,
        style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      backgroundColor: const Color(0xFF2563EB).withValues(alpha: 0.08),
      side: const BorderSide(color: Color(0xFFBFDBFE)),
      onPressed: () {
        Navigator.of(ctx).pop();
        _sendMessage(query);
      },
    );
  }

  // ── Main Build Method ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : const Color(0xFFF8F9FD),
      body: SafeArea(
        child: Column(
          children: [
            // ── A. CLEAN HEADER (Matching Home Screen Header layout) ────────
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
              child: Row(
                children: [
                  // Title Cluster
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI Study Desk',
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color:
                                isDark ? Colors.white : const Color(0xFF0F1E4A),
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Instant concept solving & revision',
                          style: GoogleFonts.outfit(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Active Note / Context Chip
                  InkWell(
                    onTap: () => _showNotePickerModal(isDark),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.2 : 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _activePdfFile != null
                                ? Icons.description_rounded
                                : Icons.auto_stories_rounded,
                            size: 14,
                            color: const Color(0xFF2563EB),
                          ),
                          const SizedBox(width: 5),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 110),
                            child: Text(
                              _activePdfFile != null
                                  ? _cleanFileName(_activePdfFile!.path)
                                  : 'General Mode',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F1E4A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 16,
                            color: Color(0xFF64748B),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Clear Chat Button (only if conversation exists)
                  if (_messages.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: _clearChat,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: const Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Note Extraction Status Pill (if actively extracting)
            if (_isExtracting)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Syncing study notes context for AI answers…',
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
              ),

            // ── B. HIGH-PRODUCTIVITY ACTION PILLS (NO CARDS!) ──────────────
            Container(
              height: 38,
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _presets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final preset = _presets[index];
                  return _buildProductivityPill(
                    isDark: isDark,
                    icon: preset.icon,
                    label: preset.label,
                    onTap: () => _sendMessage(preset.prompt),
                  );
                },
              ),
            ),

            const SizedBox(height: 4),

            // ── C. IN-PAGE STUDY CONVERSATION FEED ─────────────────────────
            Expanded(
              child: _messages.isEmpty
                  ? _buildEmptyState(isDark)
                  : ListView.builder(
                      controller: _chatScrollController,
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                      physics: const ClampingScrollPhysics(),
                      itemCount: _messages.length + (_isThinking ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == _messages.length) {
                          return _buildThinkingBubble(isDark);
                        }
                        final msg = _messages[i];
                        return _buildChatBubble(msg, isDark);
                      },
                    ),
            ),

            // ── D. HOME-MATCHED INPUT DOCK (Search bar aesthetic) ─────────
            _buildBottomInputDock(isDark),
          ],
        ),
      ),
    );
  }

  // ── Sleek Action Pill (Lightweight, No Bulky Card) ────────────────────────
  Widget _buildProductivityPill({
    required bool isDark,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isThinking ? null : onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.02),
                blurRadius: 4,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: const Color(0xFF2563EB)),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty State: Minimal, Non-cluttered Starter ───────────────────────────
  Widget _buildEmptyState(bool isDark) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          // Center Icon
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xFF2563EB),
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'What do you want to learn today?',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F1E4A),
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              'Ask any concept doubt, paste a question, or tap any revision pill above for fast recall.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: const Color(0xFF64748B),
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 3 Fast Starter Questions
          Column(
            children: [
              _buildStarterQuestionTile(
                isDark: isDark,
                icon: Icons.lightbulb_outline_rounded,
                text: 'Explain this topic in 3 simple real-world points',
                query:
                    'Explain the active chapter or topic in 3 simple, crystal-clear points with real-world examples.',
              ),
              const SizedBox(height: 8),
              _buildStarterQuestionTile(
                isDark: isDark,
                icon: Icons.help_outline_rounded,
                text: 'Give me 3 high-yield questions most likely in exams',
                query:
                    'What are the 3 most frequent high-weightage questions asked in college/board exams from this subject?',
              ),
              const SizedBox(height: 8),
              _buildStarterQuestionTile(
                isDark: isDark,
                icon: Icons.history_edu_rounded,
                text: 'Step-by-step derivation guide for main formulas',
                query:
                    'Show the step-by-step derivation of the primary formulas in this unit with all assumptions.',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStarterQuestionTile({
    required bool isDark,
    required IconData icon,
    required String text,
    required String query,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _sendMessage(query),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF2563EB)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Chat Bubble Formatting ─────────────────────────────────────────────────
  Widget _buildChatBubble(_ChatMessage msg, bool isDark) {
    final isAi = msg.role == _ChatRole.ai;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Align(
        alignment: isAi ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.88,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: isAi
                ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                : const Color(0xFF2563EB),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(22),
              topRight: const Radius.circular(22),
              bottomLeft: Radius.circular(isAi ? 8 : 22),
              bottomRight: Radius.circular(isAi ? 22 : 8),
            ),
            border: isAi
                ? Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                    width: 1.1,
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isAi) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 13,
                          color: Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'ClassDeck AI',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: msg.text));
                        AppHaptics.light(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Answer copied to clipboard!',
                              style: GoogleFonts.outfit(),
                            ),
                            duration: const Duration(seconds: 1),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              SelectableText(
                msg.text,
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  height: 1.5,
                  color: isAi
                      ? (isDark ? Colors.white : const Color(0xFF0F1E4A))
                      : Colors.white,
                  fontWeight: isAi ? FontWeight.w400 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Thinking Indicator ────────────────────────────────────────────────────
  Widget _buildThinkingBubble(bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 13,
                height: 13,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'AI is preparing your answer…',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2563EB),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Home-Matched Input Dock (Bottom Pinned) ────────────────────────────────
  Widget _buildBottomInputDock(bool isDark) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Container(
        height: 52,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            const Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xFF2563EB),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: const InputDecorationTheme(
                    filled: false,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                child: TextField(
                  controller: _inputController,
                  focusNode: _focusNode,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: isDark ? Colors.white : const Color(0xFF0F1E4A),
                  ),
                  decoration: InputDecoration(
                    filled: false,
                    fillColor: Colors.transparent,
                    hintText: 'Ask your study doubt or concept…',
                    hintStyle: GoogleFonts.outfit(
                      fontSize: 13.5,
                      color: const Color(0xFF94A3B8),
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onSubmitted: (val) => _sendMessage(val),
                ),
              ),
            ),

            // Mic Icon Button
            Material(
              color: Colors.transparent,
              child: IconButton(
                icon: const Icon(
                  Icons.mic_rounded,
                  size: 20,
                  color: Color(0xFF64748B),
                ),
                onPressed: () => _showVoiceModal(isDark),
              ),
            ),

            // Send Button Capsule
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _sendMessage(_inputController.text),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _isThinking
                            ? [Colors.grey.shade400, Colors.grey.shade500]
                            : const [Color(0xFF2563EB), Color(0xFF4F46E5)],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_upward_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Models ───────────────────────────────────────────────────────────────────
enum _ChatRole { user, ai }

class _ChatMessage {
  final _ChatRole role;
  final String text;

  const _ChatMessage({required this.role, required this.text});
}

class _ActionPreset {
  final IconData icon;
  final String label;
  final String prompt;

  const _ActionPreset({
    required this.icon,
    required this.label,
    required this.prompt,
  });
}
