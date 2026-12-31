import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_auth_repository.dart';

final supabaseClientProvider = Provider<SupabaseClient?>((ref) => null);

final supabaseAuthRepositoryProvider = Provider<AuthRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseAuthRepository(client);
});

final authEventsProvider = StreamProvider<AuthState>((ref) {
  final repository = ref.watch(supabaseAuthRepositoryProvider);
  return repository?.authStateChanges ?? const Stream<AuthState>.empty();
});

final authUserProvider = StreamProvider<User?>((ref) {
  final repository = ref.watch(supabaseAuthRepositoryProvider);
  if (repository == null) return Stream.value(null);
  return repository.userChanges;
});

final profileNameProvider = FutureProvider.autoDispose.family<String?, String>((
  ref,
  userId,
) {
  final repository = ref.watch(supabaseAuthRepositoryProvider);
  return repository?.loadProfileName(userId) ?? Future.value(null);
});
