class SurveyHistoryItem {
  const SurveyHistoryItem({
    required this.responseId,
    required this.surveyId,
    required this.surveyTitle,
    required this.submittedAt,
  });

  final String responseId;
  final String surveyId;
  final String surveyTitle;
  final DateTime submittedAt;

  factory SurveyHistoryItem.fromJson(Map<String, dynamic> json) {
    final survey = json['surveys'];
    final surveyTitle = survey is Map ? survey['title'] as String? : null;
    return SurveyHistoryItem(
      responseId: json['id'] as String,
      surveyId: json['survey_id'] as String,
      surveyTitle: surveyTitle ?? 'Neighborhood survey',
      submittedAt: DateTime.parse(json['submitted_at'] as String),
    );
  }
}
