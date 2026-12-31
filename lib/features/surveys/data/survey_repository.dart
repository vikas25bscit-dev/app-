import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../history/domain/survey_history_item.dart';
import '../domain/available_survey.dart';
import '../domain/offline_response_draft.dart';
import '../domain/survey_question.dart';
import '../domain/survey_response_answer.dart';
import '../domain/survey_result_summary.dart';
import 'offline_survey_store.dart';

abstract interface class SurveyRepository {
  Future<List<SurveyDetails>> loadSurveys();
  Future<List<SurveyResultSummary>> loadSurveyResults();
  Future<List<AvailableSurvey>> loadAvailableSurveys();
  Future<String> startResponse(String surveyId);
  Future<List<SurveyResponseAnswer>> loadResponseAnswers(String responseId);
  Future<bool> hasSubmittedResponse(String responseId);
  Future<bool> responsePendingSync(String responseId);
  Future<List<SurveyHistoryItem>> loadResponseHistory();
  Future<void> saveResponseAnswer({
    required String responseId,
    required String questionId,
    required String? text,
    required Set<String> optionIds,
  });
  Future<bool> submitResponse(String responseId);
  Future<void> syncPendingChanges();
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
  const SupabaseSurveyRepository(this._client, this._offlineStore);

  final SupabaseClient _client;
  final OfflineSurveyStore _offlineStore;

  static const _surveyColumns =
      'id,created_by,title,description,category,status,deadline,published_at';

  @override
  Future<List<SurveyDetails>> loadSurveys() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    try {
      await syncPendingChanges();
      final rows = await _client
          .from('surveys')
          .select(_surveyColumns)
          .order('created_at', ascending: false);
      final surveys = rows.map(SurveyDetails.fromJson).toList(growable: false);
      await _offlineStore.cacheSurveys(user.id, surveys);
      return await _offlineStore.readSurveys(user.id);
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      return _offlineStore.readSurveys(user.id);
    }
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
    try {
      final surveyRows = await _client
          .from('surveys')
          .select(_surveyColumns)
          .eq('status', 'published')
          .order('published_at', ascending: false);
      final responseRows = await _client
          .from('survey_responses')
          .select('id,survey_id,submitted_at')
          .eq('user_id', user.id);
      final surveys = surveyRows.map(SurveyDetails.fromJson).toList();
      await _offlineStore.cacheSurveys(user.id, surveys);
      for (final survey in surveys) {
        await loadQuestions(survey.id);
      }
      final responsesBySurvey = <String, Map<String, dynamic>>{
        for (final response in responseRows)
          response['survey_id'] as String: response,
      };
      final available = <AvailableSurvey>[];
      for (final survey in surveys) {
        final remote = responsesBySurvey[survey.id];
        var local = await _offlineStore.responseForSurvey(user.id, survey.id);
        if (remote != null) {
          final remoteId = remote['id'] as String;
          final submitted = remote['submitted_at'] != null;
          local =
              (local ??
                      OfflineResponseDraft(
                        surveyId: survey.id,
                        localResponseId: remoteId,
                        remoteResponseId: remoteId,
                        answers: const {},
                        pendingSync: false,
                        submitPending: false,
                        submitted: submitted,
                      ))
                  .copyWith(
                    remoteResponseId: remoteId,
                    submitted: submitted,
                    pendingSync: submitted ? false : local?.pendingSync,
                    submitPending: submitted ? false : local?.submitPending,
                  );
          await _offlineStore.saveResponse(local, user.id);
        }
        available.add(
          AvailableSurvey(
            survey: survey,
            responseId:
                remote?['id'] as String? ??
                local?.remoteResponseId ??
                local?.localResponseId,
            submittedAt:
                DateTime.tryParse(remote?['submitted_at'] as String? ?? '') ??
                (local?.submitted == true ? DateTime.now() : null),
          ),
        );
      }
      return available;
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      final surveys = await _offlineStore.readSurveys(user.id);
      final published = surveys.where((survey) => survey.isPublished);
      final result = <AvailableSurvey>[];
      for (final survey in published) {
        final local = await _offlineStore.responseForSurvey(user.id, survey.id);
        result.add(
          AvailableSurvey(
            survey: survey,
            responseId: local?.remoteResponseId ?? local?.localResponseId,
            submittedAt: local?.submitted == true ? DateTime.now() : null,
          ),
        );
      }
      return result;
    }
  }

  @override
  Future<String> startResponse(String surveyId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Sign in to start a survey.');
    final local = await _offlineStore.responseForSurvey(user.id, surveyId);
    try {
      final existing = await _client
          .from('survey_responses')
          .select('id,submitted_at')
          .eq('survey_id', surveyId)
          .eq('user_id', user.id)
          .maybeSingle();
      if (existing != null) {
        final responseId = existing['id'] as String;
        await _offlineStore.saveResponse(
          (local ??
                  OfflineResponseDraft(
                    surveyId: surveyId,
                    localResponseId: responseId,
                    remoteResponseId: responseId,
                    answers: const {},
                    pendingSync: false,
                    submitPending: false,
                    submitted: existing['submitted_at'] != null,
                  ))
              .copyWith(
                remoteResponseId: responseId,
                submitted: existing['submitted_at'] != null,
                pendingSync: existing['submitted_at'] != null
                    ? false
                    : local?.pendingSync,
                submitPending: existing['submitted_at'] != null
                    ? false
                    : local?.submitPending,
              ),
          user.id,
        );
        return responseId;
      }
      final draft =
          local ??
          OfflineResponseDraft(
            surveyId: surveyId,
            localResponseId: _newUuid(),
            remoteResponseId: null,
            answers: const {},
            pendingSync: true,
            submitPending: false,
            submitted: false,
          );
      final remoteId = await _ensureRemoteResponse(user.id, draft);
      await _offlineStore.saveResponse(
        draft.copyWith(remoteResponseId: remoteId, pendingSync: false),
        user.id,
      );
      return remoteId;
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      final draft =
          local ??
          OfflineResponseDraft(
            surveyId: surveyId,
            localResponseId: _newUuid(),
            remoteResponseId: null,
            answers: const {},
            pendingSync: true,
            submitPending: false,
            submitted: false,
          );
      await _offlineStore.saveResponse(draft, user.id);
      return draft.remoteResponseId ?? draft.localResponseId;
    }
  }

  @override
  Future<List<SurveyResponseAnswer>> loadResponseAnswers(
    String responseId,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    final local = await _offlineStore.responseForId(user.id, responseId);
    try {
      final remoteId = local?.remoteResponseId ?? responseId;
      final rows = await _client
          .from('survey_answers')
          .select('question_id,answer_text,survey_answer_options(option_id)')
          .eq('response_id', remoteId);
      final answers = {
        for (final row in rows)
          (row['question_id'] as String): SurveyResponseAnswer.fromJson(row),
        ...?local?.answers,
      };
      return answers.values.toList(growable: false);
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      return local?.answers.values.toList(growable: false) ?? const [];
    }
  }

  @override
  Future<void> saveResponseAnswer({
    required String responseId,
    required String questionId,
    required String? text,
    required Set<String> optionIds,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Sign in to save survey answers.');
    }
    var draft = await _offlineStore.responseForId(user.id, responseId);
    if (draft == null) {
      final row = await _client
          .from('survey_responses')
          .select('survey_id')
          .eq('id', responseId)
          .single();
      draft = OfflineResponseDraft(
        surveyId: row['survey_id'] as String,
        localResponseId: responseId,
        remoteResponseId: responseId,
        answers: const {},
        pendingSync: false,
        submitPending: false,
        submitted: false,
      );
    }
    final next = draft.copyWith(
      answers: {
        ...draft.answers,
        questionId: SurveyResponseAnswer(
          questionId: questionId,
          text: text?.trim().isEmpty ?? true ? null : text!.trim(),
          optionIds: optionIds,
        ),
      },
      pendingSync: true,
    );
    await _offlineStore.saveResponse(next, user.id);
    try {
      final remoteId = await _ensureRemoteResponse(user.id, next);
      await _saveRemoteAnswer(remoteId, questionId, text, optionIds);
      await _offlineStore.saveResponse(
        next.copyWith(
          remoteResponseId: remoteId,
          pendingSync: next.submitPending,
        ),
        user.id,
      );
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
    }
  }

  @override
  Future<bool> submitResponse(String responseId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Sign in to submit your response.');
    }
    var draft = await _offlineStore.responseForId(user.id, responseId);
    draft ??= await _loadRemoteResponseDraft(user.id, responseId);
    final queued = draft.copyWith(
      pendingSync: true,
      submitPending: true,
      submitted: true,
    );
    await _offlineStore.saveResponse(queued, user.id);
    try {
      await _syncResponse(user.id, queued);
      return true;
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      return false;
    }
  }

  @override
  Future<bool> hasSubmittedResponse(String responseId) async {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    try {
      final row = await _client
          .from('survey_responses')
          .select('submitted_at')
          .eq('id', responseId)
          .maybeSingle();
      return row?['submitted_at'] != null;
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      final local = await _offlineStore.responseForId(user.id, responseId);
      return local?.submitted ?? false;
    }
  }

  @override
  Future<bool> responsePendingSync(String responseId) async {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    return (await _offlineStore.responseForId(
          user.id,
          responseId,
        ))?.pendingSync ??
        false;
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
    try {
      final row = await _client
          .from('surveys')
          .select(_surveyColumns)
          .eq('id', surveyId)
          .maybeSingle();
      return row == null ? null : SurveyDetails.fromJson(row);
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      final user = _client.auth.currentUser;
      if (user == null) return null;
      for (final survey in await _offlineStore.readSurveys(user.id)) {
        if (survey.id == surveyId) return survey;
      }
      return null;
    }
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
    final id = _newUuid();
    final draft = SurveyDetails(
      id: id,
      createdBy: user.id,
      title: title.trim(),
      description: description.trim(),
      category: category,
      status: 'draft',
      deadline: deadline,
      publishedAt: null,
    );
    try {
      await _insertSurveyDraft(draft);
      return id;
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      await _offlineStore.savePendingDraft(user.id, draft);
      return id;
    }
  }

  @override
  Future<List<SurveyQuestion>> loadQuestions(String surveyId) async {
    try {
      final rows = await _client
          .from('survey_questions')
          .select(
            'id,prompt,question_type,is_required,position,survey_options(id,label,position)',
          )
          .eq('survey_id', surveyId)
          .order('position');
      final questions = rows
          .map(SurveyQuestion.fromJson)
          .toList(growable: false);
      final user = _client.auth.currentUser;
      if (user != null) {
        await _offlineStore.cacheQuestions(user.id, surveyId, questions);
      }
      return questions;
    } catch (error) {
      if (!_isOfflineError(error)) rethrow;
      final user = _client.auth.currentUser;
      if (user == null) return const [];
      return _offlineStore.readQuestions(user.id, surveyId);
    }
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

  @override
  Future<void> syncPendingChanges() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    for (final draft in await _offlineStore.readPendingDrafts(user.id)) {
      try {
        await _insertSurveyDraft(draft);
        await _offlineStore.clearPendingDraft(user.id, draft.id);
      } catch (_) {
        // Keep the local draft for the next connectivity retry.
      }
    }
    for (final response in await _offlineStore.pendingResponses(user.id)) {
      try {
        await _syncResponse(user.id, response);
      } catch (_) {
        // Keep the response and its answers queued until a later retry.
      }
    }
  }

  Future<void> _insertSurveyDraft(SurveyDetails draft) async {
    try {
      await _client.from('surveys').insert({
        'id': draft.id,
        'created_by': draft.createdBy,
        'title': draft.title,
        'description': draft.description,
        'category': draft.category,
        'deadline': draft.deadline?.toUtc().toIso8601String(),
        'status': 'draft',
      });
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow;
      final existing = await _client
          .from('surveys')
          .select('id')
          .eq('id', draft.id)
          .maybeSingle();
      if (existing == null) rethrow;
    }
  }

  Future<OfflineResponseDraft> _loadRemoteResponseDraft(
    String userId,
    String responseId,
  ) async {
    final row = await _client
        .from('survey_responses')
        .select('survey_id')
        .eq('id', responseId)
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) {
      throw StateError('Response was not found for this account.');
    }
    return OfflineResponseDraft(
      surveyId: row['survey_id'] as String,
      localResponseId: responseId,
      remoteResponseId: responseId,
      answers: const {},
      pendingSync: false,
      submitPending: false,
      submitted: false,
    );
  }

  Future<String> _ensureRemoteResponse(
    String userId,
    OfflineResponseDraft draft,
  ) async {
    if (draft.remoteResponseId != null) return draft.remoteResponseId!;
    final existing = await _client
        .from('survey_responses')
        .select('id')
        .eq('survey_id', draft.surveyId)
        .eq('user_id', userId)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;
    try {
      final row = await _client
          .from('survey_responses')
          .insert({
            'id': draft.localResponseId,
            'survey_id': draft.surveyId,
            'user_id': userId,
          })
          .select('id')
          .single();
      return row['id'] as String;
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow;
      final raced = await _client
          .from('survey_responses')
          .select('id')
          .eq('survey_id', draft.surveyId)
          .eq('user_id', userId)
          .maybeSingle();
      if (raced == null) rethrow;
      return raced['id'] as String;
    }
  }

  Future<void> _syncResponse(String userId, OfflineResponseDraft draft) async {
    final remoteId = await _ensureRemoteResponse(userId, draft);
    for (final answer in draft.answers.values) {
      await _saveRemoteAnswer(
        remoteId,
        answer.questionId,
        answer.text,
        answer.optionIds,
      );
    }
    final latest = await _offlineStore.responseForSurvey(
      userId,
      draft.surveyId,
    );
    if (latest != null && _hasNewerResponseEdits(draft, latest)) {
      await _offlineStore.saveResponse(
        latest.copyWith(remoteResponseId: remoteId, pendingSync: true),
        userId,
      );
      return;
    }
    var submitted = draft.submitted;
    if (draft.submitPending) {
      final current = await _client
          .from('survey_responses')
          .select('submitted_at')
          .eq('id', remoteId)
          .maybeSingle();
      if (current?['submitted_at'] == null) {
        final updated = await _client
            .from('survey_responses')
            .update({'submitted_at': DateTime.now().toUtc().toIso8601String()})
            .eq('id', remoteId)
            .isFilter('submitted_at', null)
            .select('id')
            .maybeSingle();
        if (updated == null) {
          final check = await _client
              .from('survey_responses')
              .select('submitted_at')
              .eq('id', remoteId)
              .maybeSingle();
          if (check?['submitted_at'] == null) {
            throw StateError('Response submission did not complete.');
          }
        }
      }
      submitted = true;
    }
    final latestAfterSubmit = await _offlineStore.responseForSurvey(
      userId,
      draft.surveyId,
    );
    if (latestAfterSubmit != null &&
        _hasNewerResponseEdits(draft, latestAfterSubmit)) {
      await _offlineStore.saveResponse(
        latestAfterSubmit.copyWith(
          remoteResponseId: remoteId,
          pendingSync: true,
        ),
        userId,
      );
      return;
    }
    await _offlineStore.saveResponse(
      draft.copyWith(
        remoteResponseId: remoteId,
        pendingSync: false,
        submitPending: false,
        submitted: submitted,
      ),
      userId,
    );
  }

  bool _hasNewerResponseEdits(
    OfflineResponseDraft synced,
    OfflineResponseDraft latest,
  ) {
    if (synced.submitPending != latest.submitPending ||
        synced.answers.length != latest.answers.length) {
      return true;
    }
    for (final entry in latest.answers.entries) {
      final old = synced.answers[entry.key];
      if (old == null ||
          old.text != entry.value.text ||
          old.optionIds.length != entry.value.optionIds.length ||
          !old.optionIds.containsAll(entry.value.optionIds)) {
        return true;
      }
    }
    return false;
  }

  Future<void> _saveRemoteAnswer(
    String responseId,
    String questionId,
    String? text,
    Set<String> optionIds,
  ) async {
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

  bool _isOfflineError(Object error) {
    if (error is SocketException ||
        error is HttpException ||
        error is TimeoutException) {
      return true;
    }
    final message = error.toString().toLowerCase();
    return message.contains('clientexception') ||
        message.contains('failed to fetch') ||
        message.contains('failed host lookup') ||
        message.contains('network is unreachable') ||
        message.contains('connection refused') ||
        message.contains('connection reset') ||
        message.contains('connection timed out');
  }

  String _newUuid() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
