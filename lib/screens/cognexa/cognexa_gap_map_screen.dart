import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/cognexa_diagnostic_models.dart';
import '../../utils/app_haptics.dart';

class CognexaGapMapScreen extends StatelessWidget {
  final CognexaAssessmentResult result;

  const CognexaGapMapScreen({
    super.key,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final track = result.track;
    final blocker = result.primaryBlocker;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Learning Gap Map',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Color(0xFF94A3B8), size: 20),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Gap Map saved to your Learning Profile!')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Track Info Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: track.accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: track.accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    track.name.toUpperCase(),
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: track.accentColor,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Diagnostic Complete',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: const Color(0xFF10B981),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Hero Blocker Callout (Cognexa core story)
            _buildHeroCallout(blocker),
            const SizedBox(height: 16),

            // Stat Cards Row
            Row(
              children: [
                _buildStatPill('Mastered', '${result.masteredCount}',
                    const Color(0xFF10B981)),
                const SizedBox(width: 8),
                _buildStatPill('Needs Practice', '${result.needsPracticeCount}',
                    const Color(0xFFF59E0B)),
                const SizedBox(width: 8),
                _buildStatPill('Major Gaps', '${result.majorGapsCount}',
                    const Color(0xFFEF4444)),
              ],
            ),
            const SizedBox(height: 16),

            // Exam Impact Risk Alert Box
            if (result.majorGapsCount > 0) ...[
              _buildExamRiskCard(),
              const SizedBox(height: 20),
            ],

            // Section Title
            Text(
              'SKILL DIAGNOSTIC GRAPH',
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),

            // Skills Grid / Cards
            ...result.skillResults.map((sr) => _buildSkillCard(context, sr)),

            const SizedBox(height: 24),

            // Bottom CTA
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: track.accentColor,
                  foregroundColor: const Color(0xFF0F172A),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  AppHaptics.medium(context);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.check_circle_outline, size: 20),
                label: Text(
                  'Done • Return to E-Learning Lab',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCallout(CognexaSkillResult? blocker) {
    if (blocker == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF10B981).withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_rounded,
                    color: Color(0xFF34D399), size: 24),
                const SizedBox(width: 8),
                Text(
                  'Flawless Mastery!',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF34D399),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Zero conceptual blockers found. All ${result.totalSkills} micro-skills tested in this track are mastered with high confidence.',
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: const Color(0xFFE2E8F0),
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFEF4444).withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEF4444).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.block_rounded,
                    color: Color(0xFFF87171), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Score ${result.masteredCount}/${result.totalSkills} is not the story.',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: const Color(0xFF94A3B8),
                          height: 1.4,
                        ),
                        children: [
                          const TextSpan(text: 'The score hid the blocker: '),
                          TextSpan(
                            text: blocker.skill.name,
                            style: const TextStyle(
                              color: Color(0xFFF87171),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const TextSpan(
                              text: '. That is your targeted hour of study.'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (blocker.rootCause != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('⚡ ', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Text(
                      'Root Cause: ${blocker.rootCause}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: const Color(0xFFCBD5E1),
                        height: 1.35,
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

  Widget _buildStatPill(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: const Color(0xFF94A3B8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamRiskCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.warning_amber_rounded,
                color: Color(0xFFFBBF24), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Semester Exam Risk Alert',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFBBF24),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Active conceptual gaps threaten ~${result.totalMarksAtRisk} marks in upcoming university papers.',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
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

  Widget _buildSkillCard(BuildContext context, CognexaSkillResult sr) {
    Color badgeColor;
    String badgeLabel;
    IconData badgeIcon;

    switch (sr.status) {
      case CognexaSkillStatus.mastered:
        badgeColor = const Color(0xFF10B981);
        badgeLabel = 'Mastered';
        badgeIcon = Icons.check_circle_rounded;
        break;
      case CognexaSkillStatus.needsPractice:
        badgeColor = const Color(0xFFF59E0B);
        badgeLabel = 'Needs Practice';
        badgeIcon = Icons.tune_rounded;
        break;
      case CognexaSkillStatus.majorGap:
        badgeColor = const Color(0xFFEF4444);
        badgeLabel = 'Major Gap';
        badgeIcon = Icons.error_rounded;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: sr.status == CognexaSkillStatus.majorGap
              ? const Color(0xFFEF4444).withValues(alpha: 0.4)
              : const Color(0xFF334155),
          width: sr.status == CognexaSkillStatus.majorGap ? 1.4 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showSkillDetails(context, sr),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sr.skill.name,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(badgeIcon, color: badgeColor, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            badgeLabel,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: badgeColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  sr.skill.description,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 10),

                // Adaptive Probe Verification Pill
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        sr.probeTriggered
                            ? (sr.probeCorrect == true
                                ? 'Probe Verified: Slip Resolved'
                                : 'Probe Verified: Blocker Confirmed')
                            : 'Direct Pass (Mastered)',
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: sr.probeTriggered
                              ? (sr.probeCorrect == true
                                  ? const Color(0xFFFBBF24)
                                  : const Color(0xFFF87171))
                              : const Color(0xFF34D399),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Exam: ~${sr.skill.examMarksRisk} Marks',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSkillDetails(BuildContext context, CognexaSkillResult sr) {
    AppHaptics.light(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      sr.skill.name,
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  sr.skill.examQuestionPattern,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: const Color(0xFF38BDF8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Adaptive Verification Trail:',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sr.primaryCorrect
                            ? '• Primary Question: Correct ✅ (Direct Pass)'
                            : '• Primary Question: Missed ❌',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: sr.primaryCorrect
                              ? const Color(0xFF34D399)
                              : const Color(0xFFF87171),
                        ),
                      ),
                      if (sr.probeTriggered) ...[
                        const SizedBox(height: 4),
                        Text(
                          sr.probeCorrect == true
                              ? '• Follow-up Probe: Correct ✅ (Confirmed Accidental Slip)'
                              : '• Follow-up Probe: Missed ❌ (Confirmed Root Blocker)',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: sr.probeCorrect == true
                                ? const Color(0xFFFBBF24)
                                : const Color(0xFFF87171),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (sr.rootCause != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Identified Misconception:',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFF87171),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sr.rootCause!,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: const Color(0xFFE2E8F0),
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF38BDF8),
                      foregroundColor: const Color(0xFF0F172A),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Remedial notes for ${sr.skill.name} opened in Library!'),
                        ),
                      );
                    },
                    child: Text(
                      'Study Faculty Note on this Topic ➔',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
