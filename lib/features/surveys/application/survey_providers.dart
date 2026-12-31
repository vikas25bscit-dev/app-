import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/authentication/application/auth_providers.dart';
import '../data/survey_repository.dart';
import '../domain/survey_question.dart';

final surveyRepositoryProvider = Provider<SurveyRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseSurveyRepository(client);
});

final surveyQuestionsProvider = FutureProvider.autoDispose
    .family<List<SurveyQuestion>, String>((ref, surveyId) {
      final repository = ref.watch(surveyRepositoryProvider);
      if (repository == null) return Future.value(const []);
      return repository.loadQuestions(surveyId);
    });
