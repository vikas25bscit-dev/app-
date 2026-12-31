import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:surveyra/app/surveyra_app.dart';
import 'package:surveyra/core/theme/theme_mode_provider.dart';
import 'package:surveyra/core/theme/theme_mode_repository.dart';
import 'package:surveyra/features/authentication/application/auth_providers.dart';
import 'package:surveyra/features/authentication/domain/auth_form_validators.dart';
import 'package:surveyra/features/authentication/data/supabase_auth_repository.dart';
import 'package:surveyra/features/authentication/presentation/auth_page.dart';
import 'package:surveyra/features/authentication/presentation/reset_password_page.dart';
import 'package:surveyra/features/dashboard/application/dashboard_providers.dart';
import 'package:surveyra/features/dashboard/domain/dashboard_summary.dart';
import 'package:surveyra/features/home/presentation/home_page.dart';
import 'package:surveyra/features/history/domain/survey_history_item.dart';
import 'package:surveyra/features/history/presentation/history_page.dart';
import 'package:surveyra/features/history/presentation/response_review_page.dart';
import 'package:surveyra/features/settings/presentation/settings_page.dart';
import 'package:surveyra/features/surveys/application/survey_providers.dart';
import 'package:surveyra/features/surveys/data/survey_repository.dart';
import 'package:surveyra/features/surveys/domain/survey_draft_validators.dart';
import 'package:surveyra/features/surveys/domain/available_survey.dart';
import 'package:surveyra/features/surveys/domain/survey_response_answer.dart';
import 'package:surveyra/features/surveys/presentation/create_survey_page.dart';
import 'package:surveyra/features/surveys/domain/survey_question.dart';
import 'package:surveyra/features/surveys/domain/survey_question_validators.dart';
import 'package:surveyra/features/surveys/presentation/survey_question_editor_page.dart';
import 'package:surveyra/features/surveys/presentation/edit_survey_page.dart';
import 'package:surveyra/features/surveys/presentation/survey_preview_page.dart';
import 'package:surveyra/features/surveys/presentation/surveys_page.dart';
import 'package:surveyra/features/surveys/presentation/take_survey_page.dart';
import 'package:surveyra/features/surveys/presentation/survey_completion_page.dart';
import 'package:surveyra/features/surveys/presentation/admin_results_page.dart';
import 'package:surveyra/features/surveys/domain/survey_result_summary.dart';
import 'package:surveyra/features/surveys/domain/offline_response_draft.dart';
import 'package:surveyra/features/surveys/data/offline_survey_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:surveyra/features/onboarding/application/onboarding_provider.dart';
import 'package:surveyra/features/onboarding/data/onboarding_repository.dart';

void main() {
  testWidgets('first launch shows onboarding and completes setup', (
    tester,
  ) async {
    final onboardingRepository = _InMemoryOnboardingRepository();
    final themeRepository = _InMemoryThemeModeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(onboardingRepository),
          themeModeRepositoryProvider.overrideWithValue(themeRepository),
        ],
        child: const SurveyraApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Better decisions begin with listening.'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(
      find.text('Take part in the conversations that matter.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.text('Your neighborhood, your voice.'), findsOneWidget);
    expect(onboardingRepository.completed, isTrue);

    await tester.tap(find.text('Surveys').last);
    await tester.pumpAndSettle();
    expect(find.text('No surveys available'), findsOneWidget);

    await tester.tap(find.text('History').last);
    await tester.pumpAndSettle();
    expect(find.text('Your responses'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Supabase is not configured yet'), findsOneWidget);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Appearance settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(themeRepository.savedMode, ThemeMode.dark);
  });

  testWidgets('bottom navigation reaches all four destinations', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(
            _InMemoryOnboardingRepository(completed: true),
          ),
          themeModeRepositoryProvider.overrideWithValue(
            _InMemoryThemeModeRepository(),
          ),
          supabaseAuthRepositoryProvider.overrideWithValue(
            _InMemoryAuthRepository(),
          ),
        ],
        child: const SurveyraApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Your neighborhood, your voice.'), findsOneWidget);

    await tester.tap(find.text('Surveys').last);
    await tester.pumpAndSettle();
    expect(find.text('Available surveys'), findsOneWidget);

    await tester.tap(find.text('History').last);
    await tester.pumpAndSettle();
    expect(find.text('Your responses'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    final emailField = find.byType(TextFormField).first;
    await tester.enterText(emailField, 'neighbor@example.org');

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('Your neighborhood, your voice.'), findsOneWidget);
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('neighbor@example.org'), findsOneWidget);
  });

  testWidgets('skip completes onboarding and persists first-launch state', (
    tester,
  ) async {
    final onboardingRepository = _InMemoryOnboardingRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(onboardingRepository),
          themeModeRepositoryProvider.overrideWithValue(
            _InMemoryThemeModeRepository(),
          ),
        ],
        child: const SurveyraApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(onboardingRepository.completed, isTrue);
    expect(find.text('Your neighborhood, your voice.'), findsOneWidget);
  });

  testWidgets('returning users skip onboarding and wide layout uses a rail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(
            _InMemoryOnboardingRepository(completed: true),
          ),
          themeModeRepositoryProvider.overrideWithValue(
            _InMemoryThemeModeRepository(),
          ),
        ],
        child: const SurveyraApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Your neighborhood, your voice.'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('account route guides setup when Supabase is not configured', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingRepositoryProvider.overrideWithValue(
            _InMemoryOnboardingRepository(completed: true),
          ),
          themeModeRepositoryProvider.overrideWithValue(
            _InMemoryThemeModeRepository(),
          ),
          supabaseClientProvider.overrideWithValue(null),
        ],
        child: const SurveyraApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();

    expect(find.text('Supabase is not configured yet'), findsOneWidget);
    expect(find.textContaining('SUPABASE_PUBLISHABLE_KEY'), findsOneWidget);
  });

  test('theme mode is restored and saved through its repository', () async {
    final repository = _InMemoryThemeModeRepository(ThemeMode.dark);
    final container = ProviderContainer(
      overrides: [themeModeRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    expect(await container.read(themeModeProvider.future), ThemeMode.dark);

    await container
        .read(themeModeProvider.notifier)
        .setThemeMode(ThemeMode.light);

    expect(repository.savedMode, ThemeMode.light);
    expect(container.read(themeModeProvider).value, ThemeMode.light);
  });

  test('login form validates email and requires a password', () {
    expect(AuthFormValidators.email(''), isNotNull);
    expect(AuthFormValidators.email('not-an-email'), isNotNull);
    expect(AuthFormValidators.email('neighbor@example.org'), isNull);
    expect(AuthFormValidators.password(''), isNotNull);
    expect(AuthFormValidators.password('correct-horse'), isNull);
  });

  test('registration validates name, password strength, and confirmation', () {
    expect(AuthFormValidators.fullName(' '), isNotNull);
    expect(AuthFormValidators.fullName('A'), isNotNull);
    expect(AuthFormValidators.fullName('Mira Chen'), isNull);
    expect(AuthFormValidators.registrationPassword('short'), isNotNull);
    expect(AuthFormValidators.registrationPassword('neighborhood8'), isNull);
    expect(AuthFormValidators.confirmPassword('', 'neighborhood8'), isNotNull);
    expect(
      AuthFormValidators.confirmPassword('different8', 'neighborhood8'),
      'Passwords do not match.',
    );
    expect(
      AuthFormValidators.confirmPassword('neighborhood8', 'neighborhood8'),
      isNull,
    );
  });

  testWidgets(
    'forgot password validates email and requests a private reset link',
    (tester) async {
      final repository = _InMemoryAuthRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseAuthRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(home: AuthPage()),
        ),
      );
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email address.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'neighbor@example.org',
      );
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(repository.resetEmail, 'neighbor@example.org');
      expect(repository.resetRedirect, isNotEmpty);
      expect(find.textContaining('If an account exists'), findsOneWidget);
    },
  );

  testWidgets('reset password confirms and submits the new password', (
    tester,
  ) async {
    final repository = _InMemoryAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseAuthRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: ResetPasswordPage()),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'neighborhood8');
    await tester.enterText(find.byType(TextFormField).last, 'neighborhood8');
    await tester.tap(find.text('Update password'));
    await tester.pumpAndSettle();
    expect(repository.updatedPassword, 'neighborhood8');
    expect(
      find.text('Password updated. You can continue using Surveyra.'),
      findsOneWidget,
    );
  });

  testWidgets('restored session is displayed and can be signed out', (
    tester,
  ) async {
    final user = User.fromJson({
      'id': 'test-user',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'aud': 'authenticated',
      'created_at': '2026-01-01T00:00:00.000Z',
      'email': 'neighbor@example.org',
    });
    final repository = _InMemoryAuthRepository(user: user);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseAuthRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: AuthPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('neighbor@example.org'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(repository.didSignOut, isTrue);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('community dashboard shows member stats and actions', (
    tester,
  ) async {
    const summary = DashboardSummary(
      role: DashboardRole.communityMember,
      stats: {'available_surveys': 4, 'submitted_responses': 2},
      recentActivity: [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => summary),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Open surveys'), findsOneWidget);
    expect(find.text('Your responses'), findsOneWidget);
    expect(find.text('Browse surveys'), findsOneWidget);
    expect(find.text('Response history'), findsOneWidget);
    expect(find.text('Admin dashboard'), findsNothing);
  });

  testWidgets('admin dashboard shows admin stats and recent member activity', (
    tester,
  ) async {
    final summary = DashboardSummary(
      role: DashboardRole.admin,
      stats: const {
        'total_surveys': 3,
        'published_surveys': 2,
        'total_responses': 9,
      },
      recentActivity: [
        DashboardActivity(
          surveyTitle: 'Park improvement',
          memberName: 'Mira Chen',
          occurredAt: DateTime.utc(2026, 12, 30),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => summary),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('All surveys'), findsOneWidget);
    expect(find.text('Published'), findsOneWidget);
    expect(find.text('Responses'), findsOneWidget);
    expect(find.text('Create survey'), findsOneWidget);
    expect(find.text('Mira Chen responded'), findsOneWidget);
    expect(find.text('Open surveys'), findsNothing);
  });

  testWidgets('community member cannot open the admin dashboard route', (
    tester,
  ) async {
    const summary = DashboardSummary(
      role: DashboardRole.communityMember,
      stats: {'available_surveys': 0, 'submitted_responses': 0},
      recentActivity: [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => summary),
        ],
        child: const MaterialApp(home: AdminDashboardPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Administrator access required'), findsOneWidget);
    expect(find.text('All surveys'), findsNothing);
  });

  testWidgets('profile name can be edited and saved with validation feedback', (
    tester,
  ) async {
    final repository = _InMemoryAuthRepository(
      user: _testUser(),
      profileName: 'Mira Chen',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseAuthRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: AuthPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mira Chen'), findsOneWidget);

    final nameField = find.byType(TextFormField).first;
    await tester.enterText(nameField, 'Mira Park');
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(repository.profileName, 'Mira Park');
    expect(find.text('Profile details saved.'), findsOneWidget);

    await tester.enterText(nameField, 'A');
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter your name (at least 2 characters).'),
      findsOneWidget,
    );
  });

  testWidgets(
    'settings saves theme, signs out, and shows account empty state',
    (tester) async {
      final authRepository = _InMemoryAuthRepository(user: _testUser());
      final themeRepository = _InMemoryThemeModeRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseAuthRepositoryProvider.overrideWithValue(authRepository),
            themeModeRepositoryProvider.overrideWithValue(themeRepository),
          ],
          child: const MaterialApp(home: SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Signed in as'), findsOneWidget);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(themeRepository.savedMode, ThemeMode.dark);
      expect(find.text('Appearance preference saved.'), findsOneWidget);

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(authRepository.didSignOut, isTrue);
      expect(find.text('No account is signed in.'), findsOneWidget);
      expect(find.text('Signed out successfully.'), findsOneWidget);
    },
  );

  testWidgets('admin can validate and save a survey draft', (tester) async {
    final repository = _InMemorySurveyRepository();
    const adminSummary = DashboardSummary(
      role: DashboardRole.admin,
      stats: {'total_surveys': 0, 'published_surveys': 0, 'total_responses': 0},
      recentActivity: [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => adminSummary),
          surveyRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: CreateSurveyPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save as draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save as draft'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a title with at least 3 characters.'),
      findsOneWidget,
    );
    expect(
      find.text('Enter a short description for this survey.'),
      findsOneWidget,
    );
    expect(repository.savedTitle, isNull);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Park improvements',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Collect ideas for the neighborhood park.',
    );
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Safety').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save as draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save as draft'));
    await tester.pumpAndSettle();

    expect(repository.savedTitle, 'Park improvements');
    expect(repository.savedCategory, 'Safety');
    expect(repository.savedDeadline, isNull);
    expect(
      find.text('Survey draft saved. You can add questions before publishing.'),
      findsOneWidget,
    );
  });

  testWidgets('community member cannot open survey creation', (tester) async {
    const memberSummary = DashboardSummary(
      role: DashboardRole.communityMember,
      stats: {'available_surveys': 0, 'submitted_responses': 0},
      recentActivity: [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => memberSummary),
        ],
        child: const MaterialApp(home: CreateSurveyPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Administrator access required'), findsOneWidget);
    expect(find.text('Save as draft'), findsNothing);
  });

  test(
    'survey draft validation rejects expired deadlines and invalid text',
    () {
      final today = DateTime(2026, 12, 31);
      expect(SurveyDraftValidators.title('Hi'), isNotNull);
      expect(SurveyDraftValidators.title('Park improvements'), isNull);
      expect(SurveyDraftValidators.description(''), isNotNull);
      expect(SurveyDraftValidators.category('Unknown'), isNotNull);
      expect(SurveyDraftValidators.deadline(today, today), isNotNull);
      expect(
        SurveyDraftValidators.deadline(
          today.add(const Duration(days: 1)),
          today,
        ),
        isNull,
      );
    },
  );

  testWidgets('admin creates a required text question', (tester) async {
    final repository = _InMemorySurveyRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith(
            (ref) async => const DashboardSummary(
              role: DashboardRole.admin,
              stats: {
                'total_surveys': 1,
                'published_surveys': 0,
                'total_responses': 0,
              },
              recentActivity: [],
            ),
          ),
          surveyRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: SurveyQuestionEditorPage(surveyId: 'draft-id'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'How do you use this park?',
    );
    await tester.ensureVisible(find.text('Add question'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add question'));
    await tester.pumpAndSettle();
    expect(repository.savedQuestionType, 'short_text');
    expect(repository.savedRequired, isTrue);
    expect(repository.savedOptions, isEmpty);
    expect(find.text('How do you use this park?'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget);
  });

  testWidgets('admin configures multiple-choice options as optional', (
    tester,
  ) async {
    final repository = _InMemorySurveyRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith(
            (ref) async => const DashboardSummary(
              role: DashboardRole.admin,
              stats: {
                'total_surveys': 1,
                'published_surveys': 0,
                'total_responses': 0,
              },
              recentActivity: [],
            ),
          ),
          surveyRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: SurveyQuestionEditorPage(surveyId: 'draft-id'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Which park do you visit?',
    );
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Multiple choice').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'North Park');
    await tester.enterText(find.byType(TextFormField).at(2), 'Riverside Park');
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.ensureVisible(find.text('Add question'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add question'));
    await tester.pumpAndSettle();
    expect(repository.savedQuestionType, 'multiple_choice');
    expect(repository.savedRequired, isFalse);
    expect(repository.savedOptions, ['North Park', 'Riverside Park']);
    expect(find.text('Optional'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'Choose your preferred park.',
    );
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Single choice').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'North Park');
    await tester.enterText(find.byType(TextFormField).at(2), 'Riverside Park');
    await tester.ensureVisible(find.text('Add question'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add question'));
    await tester.pumpAndSettle();
    expect(repository.questions.last.questionType, 'single_choice');
    expect(repository.questions.last.options, hasLength(2));
  });

  test('question validation requires unique options for choice questions', () {
    expect(SurveyQuestionValidators.prompt(''), isNotNull);
    expect(SurveyQuestionValidators.options([], 'single_choice'), isNotNull);
    expect(
      SurveyQuestionValidators.options(['Yes', ' yes '], 'multiple_choice'),
      'Answer options must be unique.',
    );
    expect(SurveyQuestionValidators.options([], 'short_text'), isNull);
  });

  testWidgets('admin edits a question and saves the change', (tester) async {
    final repository = _InMemorySurveyRepository();
    repository.questions.add(_sampleQuestion('q1', 'Original question', 1));
    await tester.pumpWidget(_questionEditorApp(repository));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Edit question'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit question'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Updated question');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(repository.updateCalls, 1);
    expect(repository.questions.single.prompt, 'Updated question');
    expect(find.text('Question changes saved.'), findsOneWidget);
  });

  testWidgets('admin confirms question reorder and deletion', (tester) async {
    final repository = _InMemorySurveyRepository()
      ..questions.addAll([
        _sampleQuestion('q1', 'First question', 1),
        _sampleQuestion('q2', 'Second question', 2),
      ]);
    await tester.pumpWidget(_questionEditorApp(repository));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Move question down').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move question down').first);
    await tester.pumpAndSettle();
    expect(find.text('Change question order?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.reorderCalls, 0);

    await tester.tap(find.byTooltip('Move question down').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move question'));
    await tester.pumpAndSettle();
    expect(repository.reorderCalls, 1);
    expect(repository.questions.first.id, 'q2');

    await tester.ensureVisible(find.byTooltip('Delete question').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete question').first);
    await tester.pumpAndSettle();
    expect(find.text('Delete question?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.deleteCalls, 0);

    await tester.tap(find.byTooltip('Delete question').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete question'));
    await tester.pumpAndSettle();
    expect(repository.deleteCalls, 1);
    expect(repository.questions.single.id, 'q1');
  });

  testWidgets(
    'admin edits, publishes, closes, and deletes a survey with confirmation',
    (tester) async {
      final repository = _InMemorySurveyRepository()
        ..surveys.add(_sampleSurvey('s1', 'Park survey', status: 'draft'));
      await tester.pumpWidget(_surveyManagementApp(repository));
      await tester.pumpAndSettle();
      expect(find.text('Park survey'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);

      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(find.text('Publish survey?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.publishCalls, 0);

      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publish').last);
      await tester.pumpAndSettle();
      expect(repository.publishCalls, 1);
      expect(find.text('Published'), findsOneWidget);

      await tester.tap(find.text('Close survey'));
      await tester.pumpAndSettle();
      expect(find.text('Close survey?'), findsOneWidget);
      await tester.tap(find.text('Close survey').last);
      await tester.pumpAndSettle();
      expect(repository.closeCalls, 1);
      expect(find.text('Closed'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete survey?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.deleteSurveyCalls, 0);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete survey').last);
      await tester.pumpAndSettle();
      expect(repository.deleteSurveyCalls, 1);
      expect(find.text('No surveys yet'), findsOneWidget);
    },
  );

  testWidgets('draft metadata edits save through the survey repository', (
    tester,
  ) async {
    final repository = _InMemorySurveyRepository()
      ..surveys.add(_sampleSurvey('s1', 'Park survey', status: 'draft'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => _adminSummary),
          surveyRepositoryProvider.overrideWithValue(repository),
          supabaseAuthRepositoryProvider.overrideWithValue(
            _InMemoryAuthRepository(user: _testUser()),
          ),
        ],
        child: const MaterialApp(home: EditSurveyPage(surveyId: 's1')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Updated park survey',
    );
    await tester.ensureVisible(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(repository.surveys.single.title, 'Updated park survey');
    expect(find.text('Survey changes saved.'), findsOneWidget);
  });

  testWidgets(
    'members see published surveys and can preview visible questions',
    (tester) async {
      final repository = _InMemorySurveyRepository()
        ..surveys.add(_sampleSurvey('s1', 'Park survey', status: 'published'))
        ..questions.add(_sampleQuestion('q1', 'What should improve?', 1));
      const memberSummary = DashboardSummary(
        role: DashboardRole.communityMember,
        stats: {'available_surveys': 1, 'submitted_responses': 0},
        recentActivity: [],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardSummaryProvider.overrideWith((ref) async => memberSummary),
            surveyRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(home: SurveysPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Park survey'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Start survey'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Parks'));
      await tester.pumpAndSettle();
      expect(find.text('Park survey'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Safety'));
      await tester.pumpAndSettle();
      expect(find.text('No matching surveys'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardSummaryProvider.overrideWith((ref) async => memberSummary),
            surveyRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(home: SurveyPreviewPage(surveyId: 's1')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('What should improve?'), findsOneWidget);
      expect(find.text('Required'), findsOneWidget);
    },
  );

  testWidgets('member can answer each question type and submit a response', (
    tester,
  ) async {
    final repository = _InMemorySurveyRepository()
      ..surveys.add(
        _sampleSurvey('s2', 'Neighborhood check-in', status: 'published'),
      )
      ..questions.addAll([
        _sampleQuestion('text-q', 'What should change?', 1),
        _choiceQuestion('single-q', 'Pick one priority', 2, 'single_choice', [
          ('single-a', 'Single A'),
          ('single-b', 'Single B'),
        ]),
        _choiceQuestion('multi-q', 'Pick all interests', 3, 'multiple_choice', [
          ('multi-a', 'Multi A'),
          ('multi-b', 'Multi B'),
        ]),
      ]);
    final router = GoRouter(
      initialLocation: '/surveys/s2/take?responseId=response-s2',
      routes: [
        GoRoute(
          path: '/surveys/:surveyId/take',
          builder: (context, state) => TakeSurveyPage(
            surveyId: state.pathParameters['surveyId']!,
            responseId: state.uri.queryParameters['responseId'],
          ),
        ),
        GoRoute(
          path: '/surveys/:surveyId/complete',
          builder: (context, state) =>
              SurveyCompletionPage(surveyId: state.pathParameters['surveyId']!),
        ),
        GoRoute(
          path: '/history',
          builder: (context, state) =>
              const Scaffold(body: Text('History destination')),
        ),
        GoRoute(
          path: '/surveys',
          builder: (context, state) =>
              const Scaffold(body: Text('Available surveys destination')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [surveyRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('0 of 3 answered'), findsOneWidget);
    expect(find.text('Question 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 3'), findsOneWidget);
    expect(
      find.text('Answer “What should change?” before continuing.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, 'More green space');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Question 2 of 3'), findsOneWidget);
    await tester.tap(find.text('Single A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Question 3 of 3'), findsOneWidget);
    await tester.tap(find.text('Multi A'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3 answered'), findsOneWidget);
    expect(repository.responseAnswers['single-q']?.optionIds, {'single-a'});
    expect(repository.responseAnswers['multi-q']?.optionIds, {'multi-a'});
    expect(repository.responseAnswers['text-q']?.text, 'More green space');

    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(repository.submittedResponses, 1);
    expect(
      find.text('Thank you for sharing your perspective.'),
      findsOneWidget,
    );
    expect(
      find.text('Your response has been submitted and added to your history.'),
      findsOneWidget,
    );
    await tester.tap(find.text('View response history'));
    await tester.pumpAndSettle();
    expect(find.text('History destination'), findsOneWidget);
    await expectLater(
      repository.submitResponse('response-s2'),
      throwsStateError,
    );
  });

  testWidgets(
    'a previously submitted response opens completion without resubmitting',
    (tester) async {
      final repository = _InMemorySurveyRepository()
        ..surveys.add(
          _sampleSurvey('s3', 'Completed survey', status: 'published'),
        )
        ..questions.add(_sampleQuestion('q3', 'Previously answered?', 1))
        ..submittedResponseIds.add('response-s3');
      final router = GoRouter(
        initialLocation: '/surveys/s3/take?responseId=response-s3',
        routes: [
          GoRoute(
            path: '/surveys/:surveyId/take',
            builder: (context, state) => TakeSurveyPage(
              surveyId: state.pathParameters['surveyId']!,
              responseId: state.uri.queryParameters['responseId'],
            ),
          ),
          GoRoute(
            path: '/surveys/:surveyId/complete',
            builder: (context, state) => SurveyCompletionPage(
              surveyId: state.pathParameters['surveyId']!,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [surveyRepositoryProvider.overrideWithValue(repository)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Thank you for sharing your perspective.'),
        findsOneWidget,
      );
      expect(repository.submittedResponses, 0);
    },
  );

  testWidgets('history shows submission dates and reviews only saved answers', (
    tester,
  ) async {
    final item = SurveyHistoryItem(
      responseId: 'response-history',
      surveyId: 'history-survey',
      surveyTitle: 'Closed park survey',
      submittedAt: DateTime.utc(2026, 11, 12),
    );
    final repository = _InMemorySurveyRepository()
      ..surveys.add(
        _sampleSurvey(
          'history-survey',
          'Closed park survey',
          status: 'archived',
        ),
      )
      ..questions.add(
        _choiceQuestion(
          'history-q',
          'Which area needs care?',
          1,
          'single_choice',
          [
            ('history-option', 'North playground'),
            ('other-option', 'South path'),
          ],
        ),
      )
      ..historyItems.add(item)
      ..responseAnswers['history-q'] = const SurveyResponseAnswer(
        questionId: 'history-q',
        text: null,
        optionIds: {'history-option'},
      );
    final router = GoRouter(
      initialLocation: '/history',
      routes: [
        GoRoute(
          path: '/history',
          builder: (context, state) => const HistoryPage(),
          routes: [
            GoRoute(
              path: ':responseId/review',
              builder: (context, state) => ResponseReviewPage(
                item: SurveyHistoryItem(
                  responseId: state.pathParameters['responseId']!,
                  surveyId: state.uri.queryParameters['surveyId']!,
                  surveyTitle: state.uri.queryParameters['surveyTitle']!,
                  submittedAt: DateTime.parse(
                    state.uri.queryParameters['submittedAt']!,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [surveyRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Closed park survey'), findsOneWidget);
    expect(find.text('Submitted 12/11/2026'), findsOneWidget);
    await tester.tap(find.text('Closed park survey'));
    await tester.pumpAndSettle();
    expect(find.text('Which area needs care?'), findsOneWidget);
    expect(find.text('North playground'), findsOneWidget);
  });

  testWidgets('admin results show statistics and support search and filters', (
    tester,
  ) async {
    final repository = _InMemorySurveyRepository()
      ..resultSummaries.addAll(const [
        SurveyResultSummary(
          surveyId: 'result-1',
          title: 'Park improvements',
          description: 'Gather ideas for local parks.',
          category: 'Parks',
          status: 'published',
          submittedResponses: 8,
          inProgressResponses: 2,
        ),
        SurveyResultSummary(
          surveyId: 'result-2',
          title: 'Bus routes',
          description: 'Review transport routes.',
          category: 'Transport',
          status: 'archived',
          submittedResponses: 3,
          inProgressResponses: 0,
        ),
      ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => _adminSummary),
          surveyRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: AdminResultsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Survey results'), findsNWidgets(2));
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);
    expect(find.text('2'), findsNWidgets(2));
    expect(find.text('Park improvements'), findsOneWidget);
    expect(find.text('8 submitted'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Closed'));
    await tester.pumpAndSettle();
    expect(find.text('Bus routes'), findsOneWidget);
    expect(find.text('Park improvements'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'park');
    await tester.pumpAndSettle();
    expect(find.text('Park improvements'), findsOneWidget);
    expect(find.text('Bus routes'), findsNothing);
  });

  testWidgets('community members cannot load admin results', (tester) async {
    final repository = _InMemorySurveyRepository();
    const memberSummary = DashboardSummary(
      role: DashboardRole.communityMember,
      stats: {'available_surveys': 0, 'submitted_responses': 0},
      recentActivity: [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => memberSummary),
          surveyRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: AdminResultsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Administrator access required'), findsOneWidget);
    expect(repository.resultLoadCalls, 0);
  });

  test(
    'offline store keeps cached surveys, questions, and pending answers',
    () async {
      final preferences = _MemoryOfflinePreferences();
      final store = OfflineSurveyStore(preferences);
      const survey = SurveyDetails(
        id: 'offline-survey',
        createdBy: 'member-1',
        title: 'Cached neighborhood survey',
        description: 'Cached for offline participation.',
        category: 'Community',
        status: 'published',
        deadline: null,
        publishedAt: null,
      );
      const question = SurveyQuestion(
        id: 'offline-question',
        prompt: 'What should improve?',
        questionType: 'short_text',
        isRequired: true,
        position: 1,
        options: [],
      );
      await store.cacheSurveys('member-1', const [survey]);
      await store.cacheQuestions('member-1', survey.id, const [question]);
      const queued = OfflineResponseDraft(
        surveyId: 'offline-survey',
        localResponseId: 'stable-local-response-id',
        remoteResponseId: null,
        answers: {
          'offline-question': SurveyResponseAnswer(
            questionId: 'offline-question',
            text: 'More trees',
            optionIds: {},
          ),
        },
        pendingSync: true,
        submitPending: true,
        submitted: true,
      );
      await store.saveResponse(queued, 'member-1');

      final restoredStore = OfflineSurveyStore(preferences);
      expect(
        (await restoredStore.readSurveys('member-1')).single.title,
        'Cached neighborhood survey',
      );
      expect(
        (await restoredStore.readQuestions(
          'member-1',
          survey.id,
        )).single.prompt,
        'What should improve?',
      );
      final restored = (await restoredStore.pendingResponses('member-1'))
          .single;
      expect(restored.localResponseId, 'stable-local-response-id');
      expect(restored.submitPending, isTrue);
      expect(restored.answers['offline-question']?.text, 'More trees');
      expect(await restoredStore.pendingResponses('another-member'), isEmpty);
    },
  );
}

const _adminSummary = DashboardSummary(
  role: DashboardRole.admin,
  stats: {'total_surveys': 1, 'published_surveys': 0, 'total_responses': 0},
  recentActivity: [],
);

Widget _surveyManagementApp(_InMemorySurveyRepository repository) =>
    ProviderScope(
      overrides: [
        dashboardSummaryProvider.overrideWith((ref) async => _adminSummary),
        surveyRepositoryProvider.overrideWithValue(repository),
        supabaseAuthRepositoryProvider.overrideWithValue(
          _InMemoryAuthRepository(user: _testUser()),
        ),
      ],
      child: const MaterialApp(home: SurveysPage()),
    );

SurveyDetails _sampleSurvey(
  String id,
  String title, {
  required String status,
}) => SurveyDetails(
  id: id,
  createdBy: 'test-user',
  title: title,
  description: 'A neighborhood survey.',
  category: 'Parks',
  status: status,
  deadline: null,
  publishedAt: status == 'published' ? DateTime.utc(2026, 12, 31) : null,
);

Widget _questionEditorApp(_InMemorySurveyRepository repository) =>
    ProviderScope(
      overrides: [
        dashboardSummaryProvider.overrideWith(
          (ref) async => const DashboardSummary(
            role: DashboardRole.admin,
            stats: {
              'total_surveys': 1,
              'published_surveys': 0,
              'total_responses': 0,
            },
            recentActivity: [],
          ),
        ),
        surveyRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(
        home: SurveyQuestionEditorPage(surveyId: 'draft-id'),
      ),
    );

SurveyQuestion _sampleQuestion(String id, String prompt, int position) =>
    SurveyQuestion(
      id: id,
      prompt: prompt,
      questionType: 'short_text',
      isRequired: true,
      position: position,
      options: const [],
    );

SurveyQuestion _choiceQuestion(
  String id,
  String prompt,
  int position,
  String type,
  List<(String, String)> options,
) => SurveyQuestion(
  id: id,
  prompt: prompt,
  questionType: type,
  isRequired: true,
  position: position,
  options: options.indexed
      .map(
        (item) => SurveyQuestionOption(
          id: item.$2.$1,
          label: item.$2.$2,
          position: item.$1 + 1,
        ),
      )
      .toList(),
);

User _testUser() => User.fromJson({
  'id': 'test-user',
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'aud': 'authenticated',
  'created_at': '2026-01-01T00:00:00.000Z',
  'email': 'neighbor@example.org',
})!;

class _InMemorySurveyRepository implements SurveyRepository {
  final List<SurveyDetails> surveys = [];
  String? savedTitle;
  String? savedDescription;
  String? savedCategory;
  DateTime? savedDeadline;
  String? savedQuestionType;
  bool? savedRequired;
  List<String> savedOptions = const [];
  final List<SurveyQuestion> questions = [];
  int reorderCalls = 0;
  int deleteCalls = 0;
  int updateCalls = 0;
  int publishCalls = 0;
  int closeCalls = 0;
  int deleteSurveyCalls = 0;
  final Map<String, String> responseIds = {};
  final Map<String, SurveyResponseAnswer> responseAnswers = {};
  final List<SurveyHistoryItem> historyItems = [];
  final List<SurveyResultSummary> resultSummaries = [];
  int resultLoadCalls = 0;
  final Set<String> submittedResponseIds = {};
  int submittedResponses = 0;

  @override
  Future<List<AvailableSurvey>> loadAvailableSurveys() async => surveys
      .where((survey) => survey.isPublished)
      .map(
        (survey) => AvailableSurvey(
          survey: survey,
          responseId: responseIds[survey.id],
          submittedAt: null,
        ),
      )
      .toList();

  @override
  Future<String> startResponse(String surveyId) async =>
      responseIds.putIfAbsent(surveyId, () => 'response-$surveyId');

  @override
  Future<List<SurveyResponseAnswer>> loadResponseAnswers(
    String responseId,
  ) async => responseAnswers.values.toList();

  @override
  Future<void> saveResponseAnswer({
    required String responseId,
    required String questionId,
    required String? text,
    required Set<String> optionIds,
  }) async {
    responseAnswers[questionId] = SurveyResponseAnswer(
      questionId: questionId,
      text: text,
      optionIds: optionIds,
    );
  }

  @override
  Future<bool> submitResponse(String responseId) async {
    if (!submittedResponseIds.add(responseId)) {
      throw StateError('This survey response was already submitted.');
    }
    submittedResponses++;
    return true;
  }

  @override
  Future<bool> hasSubmittedResponse(String responseId) async =>
      submittedResponseIds.contains(responseId);

  @override
  Future<bool> responsePendingSync(String responseId) async => false;

  @override
  Future<void> syncPendingChanges() async {}

  @override
  Future<List<SurveyHistoryItem>> loadResponseHistory() async => historyItems;

  @override
  Future<List<SurveyDetails>> loadSurveys() async => surveys;

  @override
  Future<List<SurveyResultSummary>> loadSurveyResults() async {
    resultLoadCalls++;
    return resultSummaries;
  }

  @override
  Future<SurveyDetails?> loadSurvey(String surveyId) async {
    for (final survey in surveys) {
      if (survey.id == surveyId) return survey;
    }
    return null;
  }

  @override
  Future<String> createDraft({
    required String title,
    required String description,
    required String category,
    required DateTime? deadline,
  }) async {
    savedTitle = title;
    savedDescription = description;
    savedCategory = category;
    savedDeadline = deadline;
    surveys.add(
      SurveyDetails(
        id: 'draft-id',
        createdBy: 'test-user',
        title: title,
        description: description,
        category: category,
        status: 'draft',
        deadline: deadline,
        publishedAt: null,
      ),
    );
    return 'draft-id';
  }

  @override
  Future<void> updateSurvey({
    required String surveyId,
    required String title,
    required String description,
    required String category,
    required DateTime? deadline,
  }) async {
    final index = surveys.indexWhere((survey) => survey.id == surveyId);
    if (index < 0) return;
    final survey = surveys[index];
    surveys[index] = SurveyDetails(
      id: survey.id,
      createdBy: survey.createdBy,
      title: title,
      description: description,
      category: category,
      status: survey.status,
      deadline: deadline,
      publishedAt: survey.publishedAt,
    );
  }

  @override
  Future<void> publishSurvey(String surveyId) async {
    publishCalls++;
    _setSurveyStatus(surveyId, 'published');
  }

  @override
  Future<void> closeSurvey(String surveyId) async {
    closeCalls++;
    _setSurveyStatus(surveyId, 'archived');
  }

  @override
  Future<void> deleteSurvey(String surveyId) async {
    deleteSurveyCalls++;
    surveys.removeWhere((survey) => survey.id == surveyId);
  }

  void _setSurveyStatus(String surveyId, String status) {
    final index = surveys.indexWhere((survey) => survey.id == surveyId);
    if (index < 0) return;
    final survey = surveys[index];
    surveys[index] = SurveyDetails(
      id: survey.id,
      createdBy: survey.createdBy,
      title: survey.title,
      description: survey.description,
      category: survey.category,
      status: status,
      deadline: survey.deadline,
      publishedAt: status == 'published' ? DateTime.now() : survey.publishedAt,
    );
  }

  @override
  Future<List<SurveyQuestion>> loadQuestions(String surveyId) async =>
      questions;

  @override
  Future<void> createQuestion({
    required String surveyId,
    required String prompt,
    required String questionType,
    required bool isRequired,
    required List<String> options,
  }) async {
    savedQuestionType = questionType;
    savedRequired = isRequired;
    savedOptions = options;
    questions.add(
      SurveyQuestion(
        id: 'question-${questions.length + 1}',
        prompt: prompt,
        questionType: questionType,
        isRequired: isRequired,
        position: questions.length + 1,
        options: options.indexed
            .map(
              (item) => SurveyQuestionOption(
                id: 'option-${item.$1 + 1}',
                label: item.$2,
                position: item.$1 + 1,
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Future<void> updateQuestion({
    required String questionId,
    required String prompt,
    required String questionType,
    required bool isRequired,
    required List<String> options,
  }) async {
    updateCalls++;
    final index = questions.indexWhere((question) => question.id == questionId);
    if (index < 0) return;
    final old = questions[index];
    questions[index] = SurveyQuestion(
      id: old.id,
      prompt: prompt,
      questionType: questionType,
      isRequired: isRequired,
      position: old.position,
      options: options.indexed
          .map(
            (item) => SurveyQuestionOption(
              id: 'updated-option-${item.$1 + 1}',
              label: item.$2,
              position: item.$1 + 1,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<void> deleteQuestion(String questionId) async {
    deleteCalls++;
    questions.removeWhere((question) => question.id == questionId);
    for (var index = 0; index < questions.length; index++) {
      final question = questions[index];
      questions[index] = SurveyQuestion(
        id: question.id,
        prompt: question.prompt,
        questionType: question.questionType,
        isRequired: question.isRequired,
        position: index + 1,
        options: question.options,
      );
    }
  }

  @override
  Future<void> reorderQuestions(
    String surveyId,
    List<String> questionIds,
  ) async {
    reorderCalls++;
    final byId = {for (final question in questions) question.id: question};
    questions
      ..clear()
      ..addAll(
        questionIds.indexed.map((item) {
          final question = byId[item.$2]!;
          return SurveyQuestion(
            id: question.id,
            prompt: question.prompt,
            questionType: question.questionType,
            isRequired: question.isRequired,
            position: item.$1 + 1,
            options: question.options,
          );
        }),
      );
  }
}

class _MemoryOfflinePreferences implements OfflinePreferences {
  final Map<String, String> values = {};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }
}

class _InMemoryAuthRepository implements AuthRepository {
  _InMemoryAuthRepository({this.user, this.profileName});
  User? user;
  String? profileName;
  final _changes = StreamController<User?>.broadcast();
  String? resetEmail;
  String? resetRedirect;
  String? updatedPassword;
  bool didSignOut = false;
  @override
  User? get currentUser => user;
  @override
  Stream<AuthState> get authStateChanges => const Stream.empty();
  @override
  Stream<User?> get userChanges => Stream<User?>.multi((controller) {
    controller.add(user);
    final subscription = _changes.stream.listen(controller.add);
    controller.onCancel = subscription.cancel;
  });
  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}
  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async => true;
  @override
  Future<void> sendPasswordReset({
    required String email,
    required String redirectTo,
  }) async {
    resetEmail = email;
    resetRedirect = redirectTo;
  }

  @override
  Future<void> updatePassword(String password) async {
    updatedPassword = password;
  }

  @override
  Future<String?> loadProfileName(String userId) async => profileName;

  @override
  Future<void> updateProfileName(String fullName) async {
    profileName = fullName.trim();
  }

  @override
  Future<void> signOut() async {
    didSignOut = true;
    user = null;
    _changes.add(null);
  }
}

class _InMemoryThemeModeRepository implements ThemeModeRepository {
  _InMemoryThemeModeRepository([this.savedMode = ThemeMode.system]);

  ThemeMode savedMode;

  @override
  Future<ThemeMode> load() async => savedMode;

  @override
  Future<void> save(ThemeMode mode) async {
    savedMode = mode;
  }
}

class _InMemoryOnboardingRepository implements OnboardingRepository {
  _InMemoryOnboardingRepository({this.completed = false});

  bool completed;

  @override
  Future<bool> hasCompletedOnboarding() async => completed;

  @override
  Future<void> markCompleted() async {
    completed = true;
  }
}
