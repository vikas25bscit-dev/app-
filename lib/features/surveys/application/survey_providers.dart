import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../features/authentication/application/auth_providers.dart';
import '../../history/domain/survey_history_item.dart';
import '../data/survey_repository.dart';
import '../data/offline_survey_store.dart';
import '../domain/available_survey.dart';
import '../domain/survey_question.dart';
import '../domain/survey_response_answer.dart';
import '../domain/survey_result_summary.dart';

final offlineSurveyStoreProvider = Provider<OfflineSurveyStore>((ref) {
  return OfflineSurveyStore(
    SharedPreferencesOfflinePreferences(SharedPreferencesAsync()),
  );
});

final surveyRepositoryProvider = Provider<SurveyRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null
      ? null
      : SupabaseSurveyRepository(client, ref.watch(offlineSurveyStoreProvider));
});

final surveyListProvider = FutureProvider.autoDispose<List<SurveyDetails>>((
  ref,
) {
  final repository = ref.watch(surveyRepositoryProvider);
  return repository?.loadSurveys() ?? Future.value(const []);
});

final surveyResultsProvider =
    FutureProvider.autoDispose<List<SurveyResultSummary>>((ref) {
      final repository = ref.watch(surveyRepositoryProvider);
      return repository?.loadSurveyResults() ?? Future.value(const []);
    });

final availableSurveysProvider =
    FutureProvider.autoDispose<List<AvailableSurvey>>((ref) {
      final repository = ref.watch(surveyRepositoryProvider);
      return repository?.loadAvailableSurveys() ?? Future.value(const []);
    });

final responseHistoryProvider =
    FutureProvider.autoDispose<List<SurveyHistoryItem>>((ref) {
      final repository = ref.watch(surveyRepositoryProvider);
      return repository?.loadResponseHistory() ?? Future.value(const []);
    });

final surveyResponseAnswersProvider = FutureProvider.autoDispose
    .family<List<SurveyResponseAnswer>, String>((ref, responseId) {
      final repository = ref.watch(surveyRepositoryProvider);
      return repository?.loadResponseAnswers(responseId) ??
          Future.value(const []);
    });

final surveyDetailsProvider = FutureProvider.autoDispose
    .family<SurveyDetails?, String>((ref, surveyId) {
      final repository = ref.watch(surveyRepositoryProvider);
      return repository?.loadSurvey(surveyId) ?? Future.value(null);
    });

final surveyQuestionsProvider = FutureProvider.autoDispose
    .family<List<SurveyQuestion>, String>((ref, surveyId) {
      final repository = ref.watch(surveyRepositoryProvider);
      if (repository == null) return Future.value(const []);
      return repository.loadQuestions(surveyId);
    });
