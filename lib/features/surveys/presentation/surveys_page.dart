import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/dashboard/application/dashboard_providers.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';

class SurveysPage extends ConsumerWidget {
  const SurveysPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    final isAdmin = summary.value?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(isAdmin ? 'Survey management' : 'Surveys')),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _SurveyMessage(
          title: 'Surveys are unavailable',
          message: 'Check your connection and try again.',
          retry: () => ref.invalidate(dashboardSummaryProvider),
        ),
        data: (value) => value?.isAdmin == true
            ? const _AdminSurveyLanding()
            : const _CommunitySurveyLanding(),
      ),
    );
  }
}

class _AdminSurveyLanding extends StatelessWidget {
  const _AdminSurveyLanding();

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      AppResponsiveContent(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppPageHeader(
              title: 'Survey management',
              description: 'Create a draft, add questions, then publish it for your community.',
            ),
            const SizedBox(height: AppTokens.spaceLg),
            AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.edit_note_outlined,
                    size: 36,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  Text(
                    'Start a new survey',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  const Text(
                    'Save it as a draft while you prepare questions and review the details.',
                  ),
                  const SizedBox(height: AppTokens.spaceLg),
                  FilledButton.icon(
                    onPressed: () => context.push('/admin/surveys/create'),
                    icon: const Icon(Icons.add),
                    label: const Text('Create survey'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _CommunitySurveyLanding extends StatelessWidget {
  const _CommunitySurveyLanding();

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      AppResponsiveContent(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppPageHeader(
              title: 'Community surveys',
              description:
                  'Share your perspective on the things happening nearby.',
            ),
            const SizedBox(height: AppTokens.spaceLg),
            const AppEmptyState(
              icon: Icons.poll_outlined,
              title: 'No published surveys yet',
              message: 'When a survey is published for your neighborhood, it will show up here.',
            ),
          ],
        ),
      ),
    ],
  );
}

class _SurveyMessage extends StatelessWidget {
  const _SurveyMessage({
    required this.title,
    required this.message,
    this.retry,
  });
  final String title;
  final String message;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppTokens.spaceLg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppTokens.spaceSm),
          Text(message, textAlign: TextAlign.center),
          if (retry != null) ...[
            const SizedBox(height: AppTokens.spaceMd),
            OutlinedButton.icon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ],
      ),
    ),
  );
}
