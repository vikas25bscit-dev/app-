import 'package:supabase_flutter/supabase_flutter.dart';

import '../../history/domain/survey_history_item.dart';
import '../domain/available_survey.dart';
import '../domain/survey_question.dart';
import '../domain/survey_response_answer.dart';
import '../domain/survey_result_summary.dart';

abstract interface class SurveyRepository {
  Future<List<SurveyDetails>> loadSurveys();
  Future<List<SurveyResultSummary>> loadSurveyResults();
  Future<List<AvailableSurvey>> loadAvailableSurveys();
  Future<String> startResponse(String surveyId);
  Future<List<SurveyResponseAnswer>> loadResponseAnswers(String responseId);
  Future<bool> hasSubmittedResponse(String responseId);
  Future<List<SurveyHistoryItem>> loadResponseHistory();
  Future<void> saveResponseAnswer({
    required String responseId,
    required String questionId,
    required String? text,
    required Set<String> optionIds,
  });
  Future<void> submitResponse(String responseId);
  Future<SurveyDetails?> loadSurvey(String surveyId);

  Future<String> createDraft({
    required String title,
    required String description,
    required String category,
    required DateTime? deadline,
  });

  Future<List<SurveyQuestion>> loadQuestions(String surveyId);

  Future<void> createQuestion({
    required String surveyId,
    required String prompt,
    required String questionType,
    required bool isRequired,
    required List<String> options,
  });

  Future<void> updateQuestion({
    required String questionId,
    required String prompt,
    required String questionType,
    required bool isRequired,
    required List<String> options,
  });

  Future<void> deleteQuestion(String questionId);

  Future<void> reorderQuestions(String surveyId, List<String> questionIds);

  Future<void> updateSurvey({
    required String surveyId,
    required String title,
    required String description,
    required String category,
    required DateTime? deadline,
  });
  Future<void> publishSurvey(String surveyId);
  Future<void> closeSurvey(String surveyId);
  Future<void> deleteSurvey(String surveyId);
}

class SupabaseSurveyRepository implements SurveyRepository {
  const SupabaseSurveyRepository(this._client);

  final SupabaseClient _client;

  static const _surveyColumns =
      'id,created_by,title,description,category,status,deadline,published_at';

  @override
  Future<List<SurveyDetails>> loadSurveys() async {
    final rows = await _client
        .from('surveys')
        .select(_surveyColumns)
        .order('created_at', ascending: false);
    return rows.map(SurveyDetails.fromJson).toList(growable: false);
  }

  @override
  Future<List<SurveyResultSummary>> loadSurveyResults() async {
    final surveyRows = await _client
        .from('surveys')
        .select(_surveyColumns)
        .order('created_at', ascending: false);
    final responseRows = await _client
        .from('survey_responses')
        .select('survey_id,submitted_at');
    final counts = <String, (int submitted, int inProgress)>{};
    for (final row in responseRows) {
      final surveyId = row['survey_id'] as String;
      final previous = counts[surveyId] ?? (0, 0);
      counts[surveyId] = row['submitted_at'] == null
          ? (previous.$1, previous.$2 + 1)
          : (previous.$1 + 1, previous.$2);
    }
    return surveyRows
        .map((row) {
          final survey = SurveyDetails.fromJson(row);
          final count = counts[survey.id] ?? (0, 0);
          return SurveyResultSummary(
            surveyId: survey.id,
            title: survey.title,
            description: survey.description,
            category: survey.category,
            status: survey.status,
            submittedResponses: count.$1,
            inProgressResponses: count.$2,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<List<AvailableSurvey>> loadAvailableSurveys() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    final surveyRows = await _client
        .from('surveys')
        .select(_surveyColumns)
        .eq('status', 'published')
        .order('published_at', ascending: false);
    final responseRows = await _client
        .from('survey_responses')
        .select('id,survey_id,submitted_at')
        .eq('user_id', user.id);
    final responsesBySurvey = <String, Map<String, dynamic>>{
      for (final response in responseRows)
        response['survey_id'] as String: response,
    };
    return surveyRows
        .map((row) {
          final survey = SurveyDetails.fromJson(row);
          final response = responsesBySurvey[survey.id];
          return AvailableSurvey(
            survey: survey,
            responseId: response?['id'] as String?,
            submittedAt: DateTime.tryParse(
              response?['submitted_at'] as String? ?? '',
            ),
          );
        })
        .toList(growable: false);
  }

  @override
  Future<String> startResponse(String surveyId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Sign in to start a survey.');
    final existing = await _client
        .from('survey_responses')
        .select('id')
        .eq('survey_id', surveyId)
        .eq('user_id', user.id)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;
    try {
      final row = await _client
          .from('survey_responses')
          .insert({'survey_id': surveyId, 'user_id': user.id})
          .select('id')
          .single();
      return row['id'] as String;
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow;
      final racedResponse = await _client
          .from('survey_responses')
          .select('id')
          .eq('survey_id', surveyId)
          .eq('user_id', user.id)
          .maybeSingle();
      if (racedResponse == null) rethrow;
      return racedResponse['id'] as String;
    }
  }

  @override
  Future<List<SurveyResponseAnswer>> loadResponseAnswers(
    String responseId,
  ) async {
    final rows = await _client
        .from('survey_answers')
        .select('question_id,answer_text,survey_answer_options(option_id)')
        .eq('response_id', responseId);
    return rows.map(SurveyResponseAnswer.fromJson).toList(growable: false);
  }

  @override
  Future<void> saveResponseAnswer({
    required String responseId,
    required String questionId,
    required String? text,
    required Set<String> optionIds,
  }) async {
    final answer = await _client
        .from('survey_answers')
        .upsert({
          'response_id': responseId,
          'question_id': questionId,
          'answer_text': text?.trim().isEmpty ?? true ? null : text!.trim(),
        }, onConflict: 'response_id,question_id')
        .select('id')
        .single();
    final answerId = answer['id'] as String;
    await _client
        .from('survey_answer_options')
        .delete()
        .eq('answer_id', answerId);
    if (optionIds.isNotEmpty) {
      await _client
          .from('survey_answer_options')
          .insert(
            optionIds
                .map(
                  (optionId) => {
                    'answer_id': answerId,
                    'question_id': questionId,
                    'option_id': optionId,
                  },
                )
                .toList(growable: false),
          );
    }
  }

  @override
  Future<void> submitResponse(String responseId) async {
    final updated = await _client
        .from('survey_responses')
        .update({'submitted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', responseId)
        .isFilter('submitted_at', null)
        .select('id')
        .maybeSingle();
    if (updated == null) {
      throw StateError('This survey response was already submitted.');
    }
  }

  @override
  Future<bool> hasSubmittedResponse(String responseId) async {
    final row = await _client
        .from('survey_responses')
        .select('submitted_at')
        .eq('id', responseId)
        .maybeSingle();
    return row?['submitted_at'] != null;
  }

  @override
  Future<List<SurveyHistoryItem>> loadResponseHistory() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    final rows = await _client
        .from('survey_responses')
        .select('id,survey_id,submitted_at,surveys(title)')
        .eq('user_id', user.id)
        .not('submitted_at', 'is', null)
        .order('submitted_at', ascending: false);
    return rows.map(SurveyHistoryItem.fromJson).toList(growable: false);
  }

  @override
  Future<SurveyDetails?> loadSurvey(String surveyId) async {
    final row = await _client
        .from('surveys')
        .select(_surveyColumns)
        .eq('id', surveyId)
        .maybeSingle();
    return row == null ? null : SurveyDetails.fromJson(row);
  }

  @override
  Future<String> createDraft({
    required String title,
    required String description,
    required String category,
    required DateTime? deadline,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Sign in to create a survey.');
    final row = await _client
        .from('surveys')
        .insert({
          'created_by': user.id,
          'title': title.trim(),
          'description': description.trim(),
          'category': category,
          'deadline': deadline?.toUtc().toIso8601String(),
          'status': 'draft',
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  @override
  Future<List<SurveyQuestion>> loadQuestions(String surveyId) async {
    final rows = await _client
        .from('survey_questions')
        .select(
          'id,prompt,question_type,is_required,position,survey_options(id,label,position)',
        )
        .eq('survey_id', surveyId)
        .order('position');
    return rows.map(SurveyQuestion.fromJson).toList(growable: false);
  }

  @override
  Future<void> createQuestion({
    required String surveyId,
    required String prompt,
    required String questionType,
    required bool isRequired,
    required List<String> options,
  }) async {
    await _client.rpc(
      'create_survey_question',
      params: {
        'p_survey_id': surveyId,
        'p_prompt': prompt.trim(),
        'p_question_type': questionType,
        'p_is_required': isRequired,
        'p_options': options.map((option) => option.trim()).toList(),
      },
    );
  }

  @override
  Future<void> updateQuestion({
    required String questionId,
    required String prompt,
    required String questionType,
    required bool isRequired,
    required List<String> options,
  }) async {
    await _client.rpc(
      'update_survey_question',
      params: {
        'p_question_id': questionId,
        'p_prompt': prompt.trim(),
        'p_question_type': questionType,
        'p_is_required': isRequired,
        'p_options': options.map((option) => option.trim()).toList(),
      },
    );
  }

  @override
  Future<void> deleteQuestion(String questionId) async {
    await _client.rpc(
      'delete_survey_question',
      params: {'p_question_id': questionId},
    );
  }

  @override
  Future<void> reorderQuestions(
    String surveyId,
    List<String> questionIds,
  ) async {
    await _client.rpc(
      'reorder_survey_questions',
      params: {'p_survey_id': surveyId, 'p_question_ids': questionIds},
    );
  }

  @override
  Future<void> updateSurvey({
    required String surveyId,
    required String title,
    required String description,
    required String category,
    required DateTime? deadline,
  }) async {
    await _client.rpc(
      'update_survey_details',
      params: {
        'p_survey_id': surveyId,
        'p_title': title.trim(),
        'p_description': description.trim(),
        'p_category': category,
        'p_deadline': deadline?.toUtc().toIso8601String(),
      },
    );
  }

  @override
  Future<void> publishSurvey(String surveyId) async {
    await _client.rpc('publish_survey', params: {'p_survey_id': surveyId});
  }

  @override
  Future<void> closeSurvey(String surveyId) async {
    await _client.rpc('close_survey', params: {'p_survey_id': surveyId});
  }

  @override
  Future<void> deleteSurvey(String surveyId) async {
    await _client.rpc('delete_survey', params: {'p_survey_id': surveyId});
  }
}
