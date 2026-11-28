import 'package:flutter/material.dart';

enum CognexaSkillStatus {
  mastered,
  needsPractice,
  majorGap,
}

class CognexaSkill {
  final String id;
  final String trackId;
  final String name;
  final String description;
  final int examMarksRisk;
  final String examQuestionPattern;

  const CognexaSkill({
    required this.id,
    required this.trackId,
    required this.name,
    required this.description,
    required this.examMarksRisk,
    required this.examQuestionPattern,
  });
}

class CognexaTrack {
  final String id;
  final String name;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color accentColor;
  final List<CognexaSkill> skills;

  const CognexaTrack({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.skills,
  });
}

class CognexaQuestion {
  final String id;
  final String skillId;
  final String trackId;
  final String prompt;
  final String? codeSnippet;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String misconception;
  final bool isProbe;

  const CognexaQuestion({
    required this.id,
    required this.skillId,
    required this.trackId,
    required this.prompt,
    this.codeSnippet,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.misconception,
    this.isProbe = false,
  });
}

class CognexaSkillResult {
  final CognexaSkill skill;
  final CognexaSkillStatus status;
  final bool primaryCorrect;
  final bool probeTriggered;
  final bool? probeCorrect;
  final String? rootCause;
  final String? explanation;

  const CognexaSkillResult({
    required this.skill,
    required this.status,
    required this.primaryCorrect,
    this.probeTriggered = false,
    this.probeCorrect,
    this.rootCause,
    this.explanation,
  });
}

class CognexaAssessmentResult {
  final CognexaTrack track;
  final List<CognexaSkillResult> skillResults;
  final DateTime completedAt;

  const CognexaAssessmentResult({
    required this.track,
    required this.skillResults,
    required this.completedAt,
  });

  int get totalSkills => skillResults.length;
  int get masteredCount =>
      skillResults.where((r) => r.status == CognexaSkillStatus.mastered).length;
  int get needsPracticeCount => skillResults
      .where((r) => r.status == CognexaSkillStatus.needsPractice)
      .length;
  int get majorGapsCount =>
      skillResults.where((r) => r.status == CognexaSkillStatus.majorGap).length;

  int get totalMarksAtRisk => skillResults
      .where((r) => r.status == CognexaSkillStatus.majorGap)
      .fold<int>(0, (sum, r) => sum + r.skill.examMarksRisk);

  CognexaSkillResult? get primaryBlocker {
    final gaps =
        skillResults.where((r) => r.status == CognexaSkillStatus.majorGap);
    if (gaps.isEmpty) return null;
    return gaps.first;
  }
}
