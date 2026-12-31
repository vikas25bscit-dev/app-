import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class AuthRepository {
  User? get currentUser;
  Stream<AuthState> get authStateChanges;
  Stream<User?> get userChanges;
  Future<void> signIn({required String email, required String password});
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  });
  Future<void> sendPasswordReset({
    required String email,
    required String redirectTo,
  });
  Future<void> updatePassword(String password);
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  User? get currentUser => _client.auth.currentUser;

  @override
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  @override
  Stream<User?> get userChanges => Stream<User?>.multi((controller) {
    controller.add(currentUser);
    final subscription = authStateChanges.listen(
      (authState) => controller.add(authState.session?.user),
      onError: controller.addError,
    );
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    // Only the name is user supplied. The database trigger assigns the role.
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
    return response.session != null;
  }

  @override
  Future<void> sendPasswordReset({
    required String email,
    required String redirectTo,
  }) =>
      _client.auth.resetPasswordForEmail(email.trim(), redirectTo: redirectTo);

  @override
  Future<void> updatePassword(String password) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
