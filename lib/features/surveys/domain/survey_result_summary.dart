class SurveyResultSummary {
  const SurveyResultSummary({
    required this.surveyId,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    required this.submittedResponses,
    required this.inProgressResponses,
  });

  final String surveyId;
  final String title;
  final String description;
  final String category;
  final String status;
  final int submittedResponses;
  final int inProgressResponses;

  int get totalResponses => submittedResponses + inProgressResponses;
  String get statusLabel => status == 'archived'
      ? 'Closed'
      : status[0].toUpperCase() + status.substring(1);
}
