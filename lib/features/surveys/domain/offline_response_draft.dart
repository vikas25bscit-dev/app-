import 'survey_response_answer.dart';

class OfflineResponseDraft {
  const OfflineResponseDraft({
    required this.surveyId,
    required this.localResponseId,
    required this.remoteResponseId,
    required this.answers,
    required this.pendingSync,
    required this.submitPending,
    required this.submitted,
  });

  final String surveyId;
  final String localResponseId;
  final String? remoteResponseId;
  final Map<String, SurveyResponseAnswer> answers;
  final bool pendingSync;
  final bool submitPending;
  final bool submitted;

  OfflineResponseDraft copyWith({
    String? remoteResponseId,
    Map<String, SurveyResponseAnswer>? answers,
    bool? pendingSync,
    bool? submitPending,
    bool? submitted,
    String? localResponseId,
  }) => OfflineResponseDraft(
    surveyId: surveyId,
    localResponseId: localResponseId ?? this.localResponseId,
    remoteResponseId: remoteResponseId ?? this.remoteResponseId,
    answers: answers ?? this.answers,
    pendingSync: pendingSync ?? this.pendingSync,
    submitPending: submitPending ?? this.submitPending,
    submitted: submitted ?? this.submitted,
  );

  Map<String, dynamic> toJson() => {
    'survey_id': surveyId,
    'local_response_id': localResponseId,
    'remote_response_id': remoteResponseId,
    'pending_sync': pendingSync,
    'submit_pending': submitPending,
    'submitted': submitted,
    'answers': {
      for (final entry in answers.entries)
        entry.key: {
          'text': entry.value.text,
          'option_ids': entry.value.optionIds.toList(growable: false),
        },
    },
  };

  factory OfflineResponseDraft.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['answers'];
    final answers = <String, SurveyResponseAnswer>{};
    if (rawAnswers is Map) {
      for (final entry in rawAnswers.entries) {
        if (entry.value is! Map) continue;
        final value = Map<String, dynamic>.from(entry.value as Map);
        final questionId = entry.key as String;
        answers[questionId] = SurveyResponseAnswer(
          questionId: questionId,
          text: value['text'] as String?,
          optionIds: (value['option_ids'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toSet(),
        );
      }
    }
    return OfflineResponseDraft(
      surveyId: json['survey_id'] as String,
      localResponseId: json['local_response_id'] as String,
      remoteResponseId: json['remote_response_id'] as String?,
      answers: answers,
      pendingSync: json['pending_sync'] as bool? ?? false,
      submitPending: json['submit_pending'] as bool? ?? false,
      submitted: json['submitted'] as bool? ?? false,
    );
  }
}
