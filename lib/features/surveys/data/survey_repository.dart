import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/survey_question.dart';

abstract interface class SurveyRepository {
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
}

class SupabaseSurveyRepository implements SurveyRepository {
  const SupabaseSurveyRepository(this._client);

  final SupabaseClient _client;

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
}
