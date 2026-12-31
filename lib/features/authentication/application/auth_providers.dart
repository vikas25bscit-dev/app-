import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_auth_repository.dart';

final supabaseClientProvider = Provider<SupabaseClient?>((ref) => null);

final supabaseAuthRepositoryProvider = Provider<SupabaseAuthRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseAuthRepository(client);
});

final authUserProvider = StreamProvider<User?>((ref) {
  final repository = ref.watch(supabaseAuthRepositoryProvider);
  if (repository == null) return Stream.value(null);
  return repository.authStateChanges.map((state) => state.session?.user);
});
