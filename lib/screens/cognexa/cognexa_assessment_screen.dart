import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/cognexa_diagnostic_data.dart';
import '../../models/cognexa_diagnostic_models.dart';
import '../../utils/app_haptics.dart';
import 'cognexa_gap_map_screen.dart';

class CognexaAssessmentScreen extends StatefulWidget {
  final CognexaTrack track;

  const CognexaAssessmentScreen({
    super.key,
    required this.track,
  });

  @override
  State<CognexaAssessmentScreen> createState() =>
      _CognexaAssessmentScreenState();
}

class _CognexaAssessmentScreenState extends State<CognexaAssessmentScreen> {
  int _currentSkillIndex = 0;
  bool _isProbeMode = false;
  int? _selectedOptionIndex;
  bool _isAnswerSubmitted = false;

  // Stored state for current skill
  bool _primaryCorrect = false;
  bool? _probeCorrect;

  // Accumulated results across skills
  final List<CognexaSkillResult> _results = [];

  CognexaSkill get _currentSkill => widget.track.skills[_currentSkillIndex];

  CognexaQuestion get _currentQuestion {
    final questions =
        CognexaDiagnosticData.getQuestionsForSkill(_currentSkill.id);
    if (_isProbeMode && questions.length > 1) {
      return questions[1];
    }
    return questions.isNotEmpty
        ? questions[0]
        : CognexaQuestion(
            id: 'fallback',
            skillId: _currentSkill.id,
            trackId: widget.track.id,
            prompt: 'Question loading for ${_currentSkill.name}...',
            options: const ['A', 'B', 'C', 'D'],
            correctIndex: 0,
            explanation: 'General rule.',
            misconception: 'Review basics.',
          );
  }

  void _onSelectOption(int index) {
    if (_isAnswerSubmitted) return;
    AppHaptics.selection(context);
    setState(() {
      _selectedOptionIndex = index;
    });
  }

  void _submitAnswer() {
    if (_selectedOptionIndex == null || _isAnswerSubmitted) return;

    final isCorrect = _selectedOptionIndex == _currentQuestion.correctIndex;
    if (isCorrect) {
      AppHaptics.heavy(context);
    } else {
      AppHaptics.medium(context);
    }

    setState(() {
      _isAnswerSubmitted = true;
    });

    if (!_isProbeMode) {
      // Primary question submitted
      _primaryCorrect = isCorrect;
    } else {
      // Probe question submitted
      _probeCorrect = isCorrect;
    }
  }

  void _onProceedNext() {
    if (!_isProbeMode && !_primaryCorrect) {
      // Primary was WRONG! Trigger the Adaptive Probe for the SAME skill!
      AppHaptics.medium(context);
      setState(() {
        _isProbeMode = true;
        _selectedOptionIndex = null;
        _isAnswerSubmitted = false;
      });
      return;
    }

    // Determine final status for current skill
    CognexaSkillStatus finalStatus;
    String? rootCause;

    if (_primaryCorrect) {
      finalStatus = CognexaSkillStatus.mastered;
    } else if (_probeCorrect == true) {
      // Accidental slip resolved on probe
      finalStatus = CognexaSkillStatus.needsPractice;
      rootCause = 'Initial misclick/slip resolved during adaptive probe.';
    } else {
      // Both primary and probe failed -> Confirmed Conceptual Blocker
      finalStatus = CognexaSkillStatus.majorGap;
      rootCause = _currentQuestion.misconception;
    }

    _results.add(CognexaSkillResult(
      skill: _currentSkill,
      status: finalStatus,
      primaryCorrect: _primaryCorrect,
      probeTriggered: !_primaryCorrect,
      probeCorrect: _probeCorrect,
      rootCause: rootCause,
      explanation: _currentQuestion.explanation,
    ));

    // Move to next skill or finish
    if (_currentSkillIndex + 1 < widget.track.skills.length) {
      AppHaptics.light(context);
      setState(() {
        _currentSkillIndex++;
        _isProbeMode = false;
        _selectedOptionIndex = null;
        _isAnswerSubmitted = false;
        _primaryCorrect = false;
        _probeCorrect = null;
      });
    } else {
      // Finished all skills! Navigate to Gap Map!
      AppHaptics.heavy(context);
      final finalResult = CognexaAssessmentResult(
        track: widget.track,
        skillResults: _results,
        completedAt: DateTime.now(),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => CognexaGapMapScreen(result: finalResult),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress =
        (_currentSkillIndex + 1) / widget.track.skills.length.toDouble();
    final question = _currentQuestion;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
          onPressed: () => _confirmExit(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.track.name,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              'Skill ${_currentSkillIndex + 1} of ${widget.track.skills.length}: ${_currentSkill.name}',
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: widget.track.accentColor,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: const Color(0xFF1E293B),
            valueColor: AlwaysStoppedAnimation<Color>(widget.track.accentColor),
            minHeight: 3,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Adaptive Probe Active Notification Banner
              if (_isProbeMode) ...[
                _buildAdaptiveProbeBanner(),
                const SizedBox(height: 14),
              ],

              // Skill Badge Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _isProbeMode
                          ? const Color(0xFFF59E0B).withValues(alpha: 0.15)
                          : widget.track.accentColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _isProbeMode
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
                            : widget.track.accentColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      _isProbeMode ? '⚡ ADAPTIVE PROBE' : 'PRIMARY DIAGNOSTIC',
                      style: GoogleFonts.outfit(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: _isProbeMode
                            ? const Color(0xFFFBBF24)
                            : widget.track.accentColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Risk: ~${_currentSkill.examMarksRisk} Marks',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Question Prompt
              Text(
                question.prompt,
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),

              // Code Snippet Box (if present)
              if (question.codeSnippet != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF020617), // Near black terminal
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF1E293B)),
                  ),
                  child: SelectableText(
                    question.codeSnippet!,
                    style: GoogleFonts.firaCode(
                      fontSize: 13,
                      color: const Color(0xFF38BDF8),
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Options List
              ...List.generate(question.options.length, (idx) {
                return _buildOptionTile(
                  index: idx,
                  text: question.options[idx],
                  correctIndex: question.correctIndex,
                );
              }),

              const SizedBox(height: 16),

              // Explanation Card (Shows after submission)
              if (_isAnswerSubmitted) ...[
                _buildExplanationCard(question),
                const SizedBox(height: 20),
              ],

              // Action Button (Submit or Proceed)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isAnswerSubmitted
                        ? (_isProbeMode || _primaryCorrect
                            ? const Color(0xFF10B981) // Green
                            : const Color(0xFFF59E0B)) // Amber
                        : widget.track.accentColor,
                    foregroundColor: const Color(0xFF0F172A),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _selectedOptionIndex == null
                      ? null
                      : (_isAnswerSubmitted ? _onProceedNext : _submitAnswer),
                  child: Text(
                    _isAnswerSubmitted
                        ? (!_isProbeMode && !_primaryCorrect
                            ? 'Trigger Adaptive Probe ➔'
                            : (_currentSkillIndex + 1 == widget.track.skills.length
                                ? 'View Learning Gap Map ➔'
                                : 'Next Concept ➔'))
                        : 'Submit Answer',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _isAnswerSubmitted
                          ? Colors.white
                          : const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdaptiveProbeBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.bolt_rounded, color: Color(0xFFFBBF24), size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Adaptive Concept Probe Triggered',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFBBF24),
                  ),
                ),
                Text(
                  'Verifying if your last answer was an accidental slip or a true conceptual blocker in ${_currentSkill.name}.',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: const Color(0xFFE2E8F0),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required int index,
    required String text,
    required int correctIndex,
  }) {
    final isSelected = _selectedOptionIndex == index;
    final isCorrect = index == correctIndex;

    Color bg = const Color(0xFF1E293B);
    Color border = const Color(0xFF334155);
    Color textColor = Colors.white;

    if (_isAnswerSubmitted) {
      if (isCorrect) {
        bg = const Color(0xFF10B981).withValues(alpha: 0.15);
        border = const Color(0xFF10B981);
        textColor = const Color(0xFF34D399);
      } else if (isSelected && !isCorrect) {
        bg = const Color(0xFFEF4444).withValues(alpha: 0.15);
        border = const Color(0xFFEF4444);
        textColor = const Color(0xFFF87171);
      }
    } else if (isSelected) {
      bg = widget.track.accentColor.withValues(alpha: 0.15);
      border = widget.track.accentColor;
      textColor = widget.track.accentColor;
    }

    final letter = String.fromCharCode(65 + index); // A, B, C, D

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _onSelectOption(index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: isSelected ? 1.8 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? border.withValues(alpha: 0.2)
                      : const Color(0xFF0F172A),
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                ),
                child: Text(
                  letter,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: textColor,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (_isAnswerSubmitted && isCorrect)
                const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF10B981), size: 20)
              else if (_isAnswerSubmitted && isSelected && !isCorrect)
                const Icon(Icons.cancel_rounded,
                    color: Color(0xFFEF4444), size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExplanationCard(CognexaQuestion question) {
    final isCorrect = _selectedOptionIndex == question.correctIndex;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCorrect
              ? const Color(0xFF10B981).withValues(alpha: 0.4)
              : const Color(0xFFF59E0B).withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCorrect ? Icons.check_circle_outline : Icons.info_outline,
                color: isCorrect
                    ? const Color(0xFF10B981)
                    : const Color(0xFFF59E0B),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                isCorrect ? 'Correct Analysis' : 'Misconception Breakdown',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isCorrect
                      ? const Color(0xFF34D399)
                      : const Color(0xFFFBBF24),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            question.explanation,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: const Color(0xFFCBD5E1),
              height: 1.4,
            ),
          ),
          if (!isCorrect) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💡 ', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Text(
                      'Root Cause: ${question.misconception}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _confirmExit(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Text(
          'Exit Diagnostic?',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Your current diagnostic progress for this track will be discarded.',
          style: GoogleFonts.outfit(color: const Color(0xFF94A3B8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Resume', style: GoogleFonts.outfit(color: const Color(0xFF38BDF8))),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text('Exit', style: GoogleFonts.outfit(color: const Color(0xFFEF4444))),
          ),
        ],
      ),
    );
  }
}
