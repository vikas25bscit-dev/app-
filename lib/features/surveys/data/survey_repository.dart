import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class SurveyRepository {
  Future<String> createDraft({
    required String title,
    required String description,
    required String category,
    required DateTime? deadline,
  });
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
}
