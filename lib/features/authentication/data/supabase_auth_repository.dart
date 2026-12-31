import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthRepository {
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Stream<User?> get userChanges => Stream<User?>.multi((controller) {
    controller.add(currentUser);
    final subscription = authStateChanges.listen(
      (authState) => controller.add(authState.session?.user),
      onError: controller.addError,
    );
    controller.onCancel = subscription.cancel;
  });

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) {
    return _client.auth.signUp(email: email.trim(), password: password);
  }

  Future<void> signOut() => _client.auth.signOut();
}
