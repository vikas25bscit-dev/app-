import 'survey_question.dart';

class AvailableSurvey {
  const AvailableSurvey({
    required this.survey,
    required this.responseId,
    required this.submittedAt,
  });

  final SurveyDetails survey;
  final String? responseId;
  final DateTime? submittedAt;

  bool get isCompleted => submittedAt != null;
  bool get isInProgress => responseId != null && submittedAt == null;
  bool get deadlinePassed =>
      survey.deadline != null && !survey.deadline!.isAfter(DateTime.now());
  bool get isClosed => !isCompleted && !isInProgress && deadlinePassed;

  String get statusLabel {
    if (isCompleted) return 'Completed';
    if (isInProgress) return 'In progress';
    if (isClosed) return 'Closed';
    return 'Open';
  }

  String get actionLabel => isInProgress ? 'Continue survey' : 'Start survey';
}
