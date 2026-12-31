import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/authentication/application/auth_providers.dart';
import '../data/survey_repository.dart';

final surveyRepositoryProvider = Provider<SurveyRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseSurveyRepository(client);
});
