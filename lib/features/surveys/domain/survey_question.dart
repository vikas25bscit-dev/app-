class SurveyQuestionOption {
  const SurveyQuestionOption({
    required this.id,
    required this.label,
    required this.position,
  });

  final String id;
  final String label;
  final int position;

  factory SurveyQuestionOption.fromJson(Map<String, dynamic> json) =>
      SurveyQuestionOption(
        id: json['id'] as String,
        label: json['label'] as String,
        position: json['position'] as int,
      );
}

class SurveyQuestion {
  const SurveyQuestion({
    required this.id,
    required this.prompt,
    required this.questionType,
    required this.isRequired,
    required this.position,
    required this.options,
  });

  final String id;
  final String prompt;
  final String questionType;
  final bool isRequired;
  final int position;
  final List<SurveyQuestionOption> options;

  factory SurveyQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['survey_options'];
    final options = rawOptions is List
        ? rawOptions
              .whereType<Map>()
              .map(
                (option) => SurveyQuestionOption.fromJson(
                  Map<String, dynamic>.from(option),
                ),
              )
              .toList()
        : <SurveyQuestionOption>[];
    options.sort((left, right) => left.position.compareTo(right.position));
    return SurveyQuestion(
      id: json['id'] as String,
      prompt: json['prompt'] as String,
      questionType: json['question_type'] as String,
      isRequired: json['is_required'] as bool? ?? false,
      position: json['position'] as int,
      options: List.unmodifiable(options),
    );
  }

  String get typeLabel => switch (questionType) {
    'single_choice' => 'Single choice',
    'multiple_choice' => 'Multiple choice',
    _ => 'Text response',
  };
}
