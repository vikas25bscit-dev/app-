import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/onboarding_repository.dart';

final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => SharedPreferencesOnboardingRepository(SharedPreferencesAsync()),
);

final onboardingProvider = AsyncNotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);

class OnboardingController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    return ref.watch(onboardingRepositoryProvider).hasCompletedOnboarding();
  }

  Future<void> complete() async {
    await ref.read(onboardingRepositoryProvider).markCompleted();
    state = const AsyncData(true);
  }
}
