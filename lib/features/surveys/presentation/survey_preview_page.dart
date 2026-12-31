import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/survey_providers.dart';
import '../domain/survey_question.dart';

class SurveyPreviewPage extends ConsumerWidget {
  const SurveyPreviewPage({required this.surveyId, super.key});
  final String surveyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final survey = ref.watch(surveyDetailsProvider(surveyId));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Survey preview'),
      ),
      body: survey.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _PreviewMessage(
          title: 'Preview unavailable',
          message: 'Check your connection and try again.',
          retry: () => ref.invalidate(surveyDetailsProvider(surveyId)),
        ),
        data: (details) => details == null
            ? const _PreviewMessage(
                title: 'Survey is not available',
                message: 'This survey may be unpublished or no longer exist.',
              )
            : _buildPreview(context, ref, details),
      ),
    );
  }

  Widget _buildPreview(
    BuildContext context,
    WidgetRef ref,
    SurveyDetails details,
  ) {
    final questions = ref.watch(surveyQuestionsProvider(surveyId));
    return ListView(
      children: [
        AppResponsiveContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      details.title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Text(details.description),
                    const SizedBox(height: AppTokens.spaceMd),
                    Wrap(
                      spacing: AppTokens.spaceSm,
                      runSpacing: AppTokens.spaceXs,
                      children: [
                        Chip(label: Text(details.category)),
                        Chip(label: Text(details.statusLabel)),
                        if (details.deadline != null)
                          Chip(
                            label: Text('Closes ${_date(details.deadline!)}'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              Text('Questions', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppTokens.spaceSm),
              questions.when(
                loading: () => const AppSurfaceCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stack) => _PreviewMessage(
                  title: 'Could not load questions',
                  message: 'Check your connection and try again.',
                  retry: () =>
                      ref.invalidate(surveyQuestionsProvider(surveyId)),
                ),
                data: (items) => items.isEmpty
                    ? const AppSurfaceCard(
                        child: Text(
                          'This survey does not have any questions yet.',
                        ),
                      )
                    : Column(
                        children: items
                            .map(
                              (question) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppTokens.spaceSm,
                                ),
                                child: _PreviewQuestion(question: question),
                              ),
                            )
                            .toList(growable: false),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _date(DateTime value) =>
      '${value.toLocal().day}/${value.toLocal().month}/${value.toLocal().year}';
}

class _PreviewQuestion extends StatelessWidget {
  const _PreviewQuestion({required this.question});
  final SurveyQuestion question;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(child: Text('${question.position}')),
            const SizedBox(width: AppTokens.spaceSm),
            Expanded(
              child: Text(
                question.prompt,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Chip(label: Text(question.isRequired ? 'Required' : 'Optional')),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSm),
        Text(question.typeLabel, style: Theme.of(context).textTheme.bodySmall),
        if (question.options.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceSm),
          ...question.options.map(
            (option) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                question.questionType == 'multiple_choice'
                    ? Icons.check_box_outline_blank
                    : Icons.radio_button_unchecked,
              ),
              title: Text(option.label),
            ),
          ),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: AppTokens.spaceMd),
            child: TextField(
              enabled: false,
              decoration: InputDecoration(hintText: 'Text response'),
            ),
          ),
      ],
    ),
  );
}

class _PreviewMessage extends StatelessWidget {
  const _PreviewMessage({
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
