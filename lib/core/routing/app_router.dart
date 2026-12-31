import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/history/presentation/history_page.dart';
import '../../features/history/presentation/response_review_page.dart';
import '../../features/history/domain/survey_history_item.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/authentication/presentation/auth_page.dart';
import '../../features/authentication/presentation/reset_password_page.dart';
import '../../features/onboarding/presentation/onboarding_page.dart';
import '../../features/onboarding/presentation/splash_page.dart';
import '../../features/surveys/presentation/surveys_page.dart';
import '../../features/surveys/presentation/create_survey_page.dart';
import '../../features/surveys/presentation/survey_question_editor_page.dart';
import '../../features/surveys/presentation/survey_preview_page.dart';
import '../../features/surveys/presentation/take_survey_page.dart';
import '../../features/surveys/presentation/survey_completion_page.dart';
import '../../features/surveys/presentation/edit_survey_page.dart';
import '../../features/surveys/presentation/admin_results_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../shared/widgets/app_navigation_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/launch',
    routes: [
      GoRoute(path: '/launch', builder: (context, state) => const SplashPage()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppNavigationShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (context, state) => const HomePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/surveys',
                builder: (context, state) => const SurveysPage(),
              ),
            ],
          ),
          StatefulShellBranch(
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
                        surveyTitle:
                            state.uri.queryParameters['surveyTitle'] ??
                            'Survey response',
                        submittedAt: DateTime.parse(
                          state.uri.queryParameters['submittedAt']!,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const AuthPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(path: '/account', builder: (context, state) => const AuthPage()),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardPage(),
      ),
      GoRoute(
        path: '/admin/results',
        builder: (context, state) => const AdminResultsPage(),
      ),
      GoRoute(
        path: '/admin/surveys/create',
        builder: (context, state) => const CreateSurveyPage(),
      ),
      GoRoute(
        path: '/admin/surveys/:surveyId/questions',
        builder: (context, state) => SurveyQuestionEditorPage(
          surveyId: state.pathParameters['surveyId']!,
        ),
      ),
      GoRoute(
        path: '/admin/surveys/:surveyId/edit',
        builder: (context, state) =>
            EditSurveyPage(surveyId: state.pathParameters['surveyId']!),
      ),
      GoRoute(
        path: '/surveys/:surveyId/preview',
        builder: (context, state) =>
            SurveyPreviewPage(surveyId: state.pathParameters['surveyId']!),
      ),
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
          pendingSync: state.uri.queryParameters['pending'] == 'true',
        ),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => const ResetPasswordPage(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
