class SurveyResponseAnswer {
  const SurveyResponseAnswer({
    required this.questionId,
    required this.text,
    required this.optionIds,
  });

  final String questionId;
  final String? text;
  final Set<String> optionIds;

  bool get isAnswered =>
      (text?.trim().isNotEmpty ?? false) || optionIds.isNotEmpty;

  factory SurveyResponseAnswer.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['survey_answer_options'];
    return SurveyResponseAnswer(
      questionId: json['question_id'] as String,
      text: json['answer_text'] as String?,
      optionIds: rawOptions is List
          ? rawOptions
                .whereType<Map>()
                .map((row) => row['option_id'] as String)
                .toSet()
          : const {},
    );
  }
}
