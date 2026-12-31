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

class SurveyDetails {
  const SurveyDetails({
    required this.id,
    required this.createdBy,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    required this.deadline,
    required this.publishedAt,
  });

  final String id;
  final String createdBy;
  final String title;
  final String description;
  final String category;
  final String status;
  final DateTime? deadline;
  final DateTime? publishedAt;

  bool get isDraft => status == 'draft';
  bool get isPublished => status == 'published';
  String get statusLabel => switch (status) {
    'published' => 'Published',
    'archived' => 'Closed',
    _ => 'Draft',
  };

  factory SurveyDetails.fromJson(Map<String, dynamic> json) => SurveyDetails(
    id: json['id'] as String,
    createdBy: json['created_by'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    category: json['category'] as String? ?? 'Community',
    status: json['status'] as String,
    deadline: DateTime.tryParse(json['deadline'] as String? ?? ''),
    publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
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
