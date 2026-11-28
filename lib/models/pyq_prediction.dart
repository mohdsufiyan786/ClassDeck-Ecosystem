class PyqTopicWeightage {
  final String topicName;
  final String unit;
  final int weightagePercentage; // e.g., 28 for 28%
  final String priority; // 'high', 'medium', 'normal'

  const PyqTopicWeightage({
    required this.topicName,
    required this.unit,
    required this.weightagePercentage,
    this.priority = 'high',
  });
}

class PredictedQuestion {
  final String id;
  final String question;
  final String unit;
  final int marks; // e.g., 10 or 5
  final int probabilityPercent; // e.g., 88 for 88%
  final String frequencyText; // e.g., 'Repeated 4x in 2021-2024'
  final String difficulty; // 'High Yield', 'Conceptual', 'Numerical'
  final List<String> keyPoints; // Model answer bullet points
  final String? formulaOrDiagramHint;

  const PredictedQuestion({
    required this.id,
    required this.question,
    required this.unit,
    required this.marks,
    required this.probabilityPercent,
    required this.frequencyText,
    required this.difficulty,
    required this.keyPoints,
    this.formulaOrDiagramHint,
  });
}

class SubjectExamForecast {
  final String subjectName;
  final String course;
  final int semester;
  final int overallConfidence; // e.g. 88%
  final String analysisSummary;
  final List<PyqTopicWeightage> topicWeightages;
  final List<PredictedQuestion> predictedQuestions;
  final int pastPapersAnalyzed;

  const SubjectExamForecast({
    required this.subjectName,
    required this.course,
    required this.semester,
    required this.overallConfidence,
    required this.analysisSummary,
    required this.topicWeightages,
    required this.predictedQuestions,
    required this.pastPapersAnalyzed,
  });
}
