import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/history/domain/survey_history_item.dart';
import '../../../features/surveys/application/survey_providers.dart';
import '../../../features/surveys/domain/survey_question.dart';
import '../../../features/surveys/domain/survey_response_answer.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';

class ResponseReviewPage extends ConsumerWidget {
  const ResponseReviewPage({required this.item, super.key});

  final SurveyHistoryItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions = ref.watch(surveyQuestionsProvider(item.surveyId));
    final answers = ref.watch(surveyResponseAnswersProvider(item.responseId));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Back to response history',
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Your submitted answers'),
      ),
      body: questions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => const _ReviewMessage(
          title: 'Answers unavailable',
          message: 'Check your connection and try again.',
        ),
        data: (questionItems) => answers.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => const _ReviewMessage(
            title: 'Answers unavailable',
            message: 'Check your connection and try again.',
          ),
          data: (answerItems) =>
              _reviewContent(context, questionItems, answerItems),
        ),
      ),
    );
  }

  Widget _reviewContent(
    BuildContext context,
    List<SurveyQuestion> questions,
    List<SurveyResponseAnswer> answers,
  ) {
    final answersByQuestion = {
      for (final answer in answers) answer.questionId: answer,
    };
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
                      item.surveyTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppTokens.spaceXs),
                    Text('Submitted ${_formatDate(item.submittedAt)}'),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              ...questions.map((question) {
                final answer = answersByQuestion[question.id];
                final text = _answerText(question, answer);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
                  child: AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          question.prompt,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Text(
                          text,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  String _answerText(SurveyQuestion question, SurveyResponseAnswer? answer) {
    if (answer == null || !answer.isAnswered) return 'No answer recorded';
    if (question.questionType == 'short_text') return answer.text!.trim();
    final selectedLabels = question.options
        .where((option) => answer.optionIds.contains(option.id))
        .map((option) => option.label)
        .toList(growable: false);
    return selectedLabels.isEmpty
        ? 'No answer recorded'
        : selectedLabels.join(', ');
  }

  String _formatDate(DateTime value) =>
      '${value.toLocal().day}/${value.toLocal().month}/${value.toLocal().year}';
}

class _ReviewMessage extends StatelessWidget {
  const _ReviewMessage({required this.title, required this.message});

  final String title;
  final String message;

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
        ],
      ),
    ),
  );
}
