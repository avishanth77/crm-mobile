num _parseNum(dynamic value, [num fallback = 0]) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value.trim()) ?? fallback;
  return fallback;
}

class ICPQuestionOption {
  final int id;
  final String optionText;
  final int points;

  const ICPQuestionOption({
    required this.id,
    required this.optionText,
    this.points = 0,
  });

  factory ICPQuestionOption.fromJson(Map<String, dynamic> json) {
    return ICPQuestionOption(
      id: _parseNum(json['id']).toInt(),
      optionText: (json['option_text'] ?? '').toString(),
      points: _parseNum(json['points']).toInt(),
    );
  }
}

class ICPQuestion {
  final int id;
  final String questionText;
  final String questionType;
  final bool isRequired;
  final String? helpText;
  final int order;
  final List<ICPQuestionOption> options;

  const ICPQuestion({
    required this.id,
    required this.questionText,
    required this.questionType,
    this.isRequired = false,
    this.helpText,
    this.order = 0,
    this.options = const [],
  });

  factory ICPQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] as List? ?? const [];
    return ICPQuestion(
      id: _parseNum(json['id']).toInt(),
      questionText: (json['question_text'] ?? '').toString(),
      questionType: (json['question_type'] ?? 'TEXT').toString().toUpperCase(),
      isRequired: json['is_required'] == true,
      helpText: json['help_text']?.toString(),
      order: _parseNum(json['order']).toInt(),
      options: rawOptions
          .whereType<Map<String, dynamic>>()
          .map(ICPQuestionOption.fromJson)
          .toList(),
    );
  }
}

class ICPLeadData {
  final String icpStatus;
  final int qualificationCount;
  final List<ICPQuestion> questions;

  const ICPLeadData({
    this.icpStatus = 'NOT_TESTED',
    this.qualificationCount = 0,
    this.questions = const [],
  });

  factory ICPLeadData.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['questions'] as List? ?? const [];
    return ICPLeadData(
      icpStatus: (json['icp_status'] ?? 'NOT_TESTED').toString(),
      qualificationCount: _parseNum(json['qualification_count']).toInt(),
      questions: rawQuestions
          .whereType<Map<String, dynamic>>()
          .map(ICPQuestion.fromJson)
          .toList(),
    );
  }
}

class ICPQualificationResult {
  final int id;
  final String icpStatus;
  final num totalScore;
  final num maxScore;
  final num percentage;
  final bool isQualified;
  final bool stageAdvanced;
  final String? previousStage;
  final String? newStage;

  const ICPQualificationResult({
    required this.id,
    required this.icpStatus,
    required this.totalScore,
    required this.maxScore,
    required this.percentage,
    required this.isQualified,
    this.stageAdvanced = false,
    this.previousStage,
    this.newStage,
  });

  factory ICPQualificationResult.fromJson(Map<String, dynamic> json) {
    return ICPQualificationResult(
      id: _parseNum(json['id']).toInt(),
      icpStatus: (json['icp_status'] ?? 'NOT_TESTED').toString(),
      totalScore: _parseNum(json['total_score']),
      maxScore: _parseNum(json['max_score']),
      percentage: _parseNum(json['percentage']),
      isQualified: json['is_qualified'] == true,
      stageAdvanced: json['stage_advanced'] == true,
      previousStage: json['previous_stage']?.toString(),
      newStage: json['new_stage']?.toString(),
    );
  }
}
