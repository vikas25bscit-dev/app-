import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/offline_response_draft.dart';
import '../domain/survey_question.dart';

abstract interface class OfflinePreferences {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
}

class SharedPreferencesOfflinePreferences implements OfflinePreferences {
  const SharedPreferencesOfflinePreferences(this._preferences);

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> getString(String key) => _preferences.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _preferences.setString(key, value);
}

class OfflineSurveyStore {
  OfflineSurveyStore(this._preferences);

  final OfflinePreferences _preferences;
  Future<void> _tail = Future.value();

  String _key(String userId) => 'surveyra.offline.v1.$userId';

  Future<Map<String, dynamic>> _read(String userId) async {
    final encoded = await _preferences.getString(_key(userId));
    if (encoded == null) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(encoded);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : {};
    } on FormatException {
      return <String, dynamic>{};
    }
  }

  Future<void> _mutate(
    String userId,
    void Function(Map<String, dynamic> state) update,
  ) async {
    final previous = _tail;
    final completer = Completer<void>();
    _tail = completer.future;
    await previous;
    try {
      final state = await _read(userId);
      update(state);
      await _preferences.setString(_key(userId), jsonEncode(state));
    } finally {
      completer.complete();
    }
  }

  Future<void> cacheSurveys(String userId, List<SurveyDetails> surveys) =>
      _mutate(userId, (state) {
        state['surveys'] = surveys.map(_surveyJson).toList(growable: false);
      });

  Future<List<SurveyDetails>> readSurveys(String userId) async {
    final state = await _read(userId);
    final rows = state['surveys'];
    final surveys = rows is List
        ? rows
              .whereType<Map>()
              .map(
                (row) => SurveyDetails.fromJson(Map<String, dynamic>.from(row)),
              )
              .toList()
        : <SurveyDetails>[];
    final drafts = await readPendingDrafts(userId);
    final byId = {for (final survey in surveys) survey.id: survey};
    for (final draft in drafts) {
      byId[draft.id] = draft;
    }
    return byId.values.toList(growable: false);
  }

  Future<void> cacheQuestions(
    String userId,
    String surveyId,
    List<SurveyQuestion> questions,
  ) => _mutate(userId, (state) {
    final all = _map(state['questions']);
    all[surveyId] = questions.map(_questionJson).toList(growable: false);
    state['questions'] = all;
  });

  Future<List<SurveyQuestion>> readQuestions(
    String userId,
    String surveyId,
  ) async {
    final all = _map((await _read(userId))['questions']);
    final rows = all[surveyId];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) => SurveyQuestion.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<void> savePendingDraft(String userId, SurveyDetails draft) =>
      _mutate(userId, (state) {
        final rows = (state['pending_drafts'] as List<dynamic>? ?? [])
            .whereType<Map>()
            .toList();
        rows.removeWhere((row) => row['id'] == draft.id);
        rows.add(_surveyJson(draft));
        state['pending_drafts'] = rows;
      });

  Future<List<SurveyDetails>> readPendingDrafts(String userId) async {
    final rows = (await _read(userId))['pending_drafts'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) => SurveyDetails.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<void> clearPendingDraft(String userId, String id) =>
      _mutate(userId, (state) {
        final rows = (state['pending_drafts'] as List<dynamic>? ?? [])
            .whereType<Map>()
            .toList();
        rows.removeWhere((row) => row['id'] == id);
        state['pending_drafts'] = rows;
      });

  Future<OfflineResponseDraft?> responseForSurvey(
    String userId,
    String surveyId,
  ) async {
    final rows = _map((await _read(userId))['responses']);
    final json = rows[surveyId];
    return json is Map
        ? OfflineResponseDraft.fromJson(Map<String, dynamic>.from(json))
        : null;
  }

  Future<OfflineResponseDraft?> responseForId(String userId, String id) async {
    final rows = _map((await _read(userId))['responses']);
    for (final json in rows.values.whereType<Map>()) {
      final draft = OfflineResponseDraft.fromJson(
        Map<String, dynamic>.from(json),
      );
      if (draft.localResponseId == id || draft.remoteResponseId == id) {
        return draft;
      }
    }
    return null;
  }

  Future<List<OfflineResponseDraft>> pendingResponses(String userId) async {
    final rows = _map((await _read(userId))['responses']);
    return rows.values
        .whereType<Map>()
        .map(
          (json) =>
              OfflineResponseDraft.fromJson(Map<String, dynamic>.from(json)),
        )
        .where((draft) => draft.pendingSync)
        .toList(growable: false);
  }

  Future<void> saveResponse(OfflineResponseDraft draft, String userId) =>
      _mutate(userId, (state) {
        final responses = _map(state['responses']);
        responses[draft.surveyId] = draft.toJson();
        state['responses'] = responses;
      });

  Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  Map<String, dynamic> _surveyJson(SurveyDetails survey) => {
    'id': survey.id,
    'created_by': survey.createdBy,
    'title': survey.title,
    'description': survey.description,
    'category': survey.category,
    'status': survey.status,
    'deadline': survey.deadline?.toUtc().toIso8601String(),
    'published_at': survey.publishedAt?.toUtc().toIso8601String(),
  };

  Map<String, dynamic> _questionJson(SurveyQuestion question) => {
    'id': question.id,
    'prompt': question.prompt,
    'question_type': question.questionType,
    'is_required': question.isRequired,
    'position': question.position,
    'survey_options': question.options
        .map(
          (option) => {
            'id': option.id,
            'label': option.label,
            'position': option.position,
          },
        )
        .toList(growable: false),
  };
}
