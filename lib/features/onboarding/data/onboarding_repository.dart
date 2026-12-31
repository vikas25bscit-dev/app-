import 'package:shared_preferences/shared_preferences.dart';

abstract interface class OnboardingRepository {
  Future<bool> hasCompletedOnboarding();

  Future<void> markCompleted();
}

class SharedPreferencesOnboardingRepository implements OnboardingRepository {
  SharedPreferencesOnboardingRepository(this._preferences);

  static const _completedKey = 'onboarding.completed';

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> hasCompletedOnboarding() async {
    return await _preferences.getBool(_completedKey) ?? false;
  }

  @override
  Future<void> markCompleted() {
    return _preferences.setBool(_completedKey, true);
  }
}
