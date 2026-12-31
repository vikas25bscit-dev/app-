import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/survey_providers.dart';
import '../domain/survey_question.dart';
import '../domain/survey_response_answer.dart';

class TakeSurveyPage extends ConsumerWidget {
  const TakeSurveyPage({required this.surveyId, this.responseId, super.key});

  final String surveyId;
  final String? responseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final survey = ref.watch(surveyDetailsProvider(surveyId));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.canPop() ? context.pop() : null,
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Take survey'),
      ),
      body: survey.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => const _TakeMessage(
          title: 'Survey unavailable',
          message: 'Check your connection and try again.',
        ),
        data: (details) => details == null
            ? const _TakeMessage(
                title: 'Survey unavailable',
                message: 'This survey may have closed or been removed.',
              )
            : _TakeSurveyQuestions(
                surveyId: surveyId,
                responseId: responseId,
                title: details.title,
              ),
      ),
    );
  }
}

class _TakeSurveyQuestions extends ConsumerWidget {
  const _TakeSurveyQuestions({
    required this.surveyId,
    required this.responseId,
    required this.title,
  });

  final String surveyId;
  final String? responseId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions = ref.watch(surveyQuestionsProvider(surveyId));
    return questions.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => const _TakeMessage(
        title: 'Questions unavailable',
        message: 'Check your connection and try again.',
      ),
      data: (items) => items.isEmpty
          ? const _TakeMessage(
              title: 'No questions yet',
              message: 'This survey does not have any questions.',
            )
          : responseId == null
          ? const _TakeMessage(
              title: 'Response unavailable',
              message: 'Return to available surveys and start again.',
            )
          : _TakeSurveyForm(
              key: ValueKey(responseId),
              surveyTitle: title,
              responseId: responseId!,
              questions: items,
            ),
    );
  }
}

class _TakeSurveyForm extends ConsumerStatefulWidget {
  const _TakeSurveyForm({
    required this.surveyTitle,
    required this.responseId,
    required this.questions,
    super.key,
  });

  final String surveyTitle;
  final String responseId;
  final List<SurveyQuestion> questions;

  @override
  ConsumerState<_TakeSurveyForm> createState() => _TakeSurveyFormState();
}

class _TakeSurveyFormState extends ConsumerState<_TakeSurveyForm> {
  late final Future<List<SurveyResponseAnswer>> _initialAnswers;
  final Map<String, SurveyResponseAnswer> _answers = {};
  final Map<String, TextEditingController> _controllers = {};
  Future<void> _saveQueue = Future.value();
  bool _submitting = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _initialAnswers = ref
        .read(surveyRepositoryProvider)!
        .loadResponseAnswers(widget.responseId);
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<SurveyResponseAnswer>>(
    future: _initialAnswers,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const _TakeMessage(
          title: 'Saved answers unavailable',
          message: 'Check your connection and try again.',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_answers.isEmpty && snapshot.data!.isNotEmpty) {
        for (final answer in snapshot.data!) {
          _answers[answer.questionId] = answer;
        }
      }
      for (final question in widget.questions) {
        final answer = _answers[question.id];
        if (question.questionType == 'short_text') {
          _controllers.putIfAbsent(
            question.id,
            () => TextEditingController(text: answer?.text ?? ''),
          );
        }
      }
      final answeredCount = widget.questions
          .where((question) => _answers[question.id]?.isAnswered ?? false)
          .length;
      final progress = answeredCount / widget.questions.length;
      return ListView(
        children: [
          AppResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.surveyTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppTokens.spaceMd),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your progress',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      LinearProgressIndicator(value: progress),
                      const SizedBox(height: AppTokens.spaceXs),
                      Text(
                        '$answeredCount of ${widget.questions.length} answered',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                ...widget.questions.map(
                  (question) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.spaceMd),
                    child: _questionCard(question),
                  ),
                ),
                if (!_submitted)
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: Text(
                        _submitting ? 'Submitting…' : 'Submit survey',
                      ),
                    ),
                  )
                else
                  const AppSurfaceCard(
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: AppTokens.spaceSm),
                        Expanded(
                          child: Text('Your response has been submitted.'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppTokens.spaceLg),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _questionCard(SurveyQuestion question) {
    final answer =
        _answers[question.id] ??
        SurveyResponseAnswer(
          questionId: question.id,
          text: null,
          optionIds: const {},
        );
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
          if (question.questionType == 'single_choice')
            RadioGroup<String>(
              groupValue: answer.optionIds.firstOrNull,
              onChanged: (value) {
                if (!_submitted && value != null) {
                  _updateAnswer(question, {value}, null);
                }
              },
              child: Column(
                children: question.options
                    .map(
                      (option) => RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        value: option.id,
                        title: Text(option.label),
                      ),
                    )
                    .toList(growable: false),
              ),
            )
          else if (question.questionType == 'multiple_choice')
            ...question.options.map(
              (option) => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: answer.optionIds.contains(option.id),
                title: Text(option.label),
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: _submitted
                    ? null
                    : (selected) {
                        final values = {...answer.optionIds};
                        if (selected == true) {
                          values.add(option.id);
                        } else {
                          values.remove(option.id);
                        }
                        _updateAnswer(question, values, null);
                      },
              ),
            )
          else
            TextField(
              controller: _controllers[question.id],
              enabled: !_submitted,
              maxLines: 4,
              maxLength: 10000,
              onChanged: (value) => _updateAnswer(question, const {}, value),
              decoration: const InputDecoration(
                hintText: 'Write your answer',
                alignLabelWithHint: true,
              ),
            ),
        ],
      ),
    );
  }

  void _updateAnswer(
    SurveyQuestion question,
    Set<String> optionIds,
    String? text,
  ) {
    final answer = SurveyResponseAnswer(
      questionId: question.id,
      text: text ?? _answers[question.id]?.text,
      optionIds: optionIds,
    );
    setState(() => _answers[question.id] = answer);
    _saveQueue = _saveQueue
        .then((_) async {
          await ref
              .read(surveyRepositoryProvider)!
              .saveResponseAnswer(
                responseId: widget.responseId,
                questionId: question.id,
                text: question.questionType == 'short_text'
                    ? answer.text
                    : null,
                optionIds: question.questionType == 'short_text'
                    ? const {}
                    : answer.optionIds,
              );
        })
        .catchError((Object error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Could not save this answer. Try again.'),
              ),
            );
          }
        });
  }

  Future<void> _submit() async {
    final missing = widget.questions.where(
      (question) =>
          question.isRequired && !(_answers[question.id]?.isAnswered ?? false),
    );
    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Answer the required question: ${missing.first.prompt}',
          ),
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await _saveQueue;
      await ref
          .read(surveyRepositoryProvider)!
          .submitResponse(widget.responseId);
      if (mounted) {
        setState(() {
          _submitted = true;
          _submitting = false;
        });
      }
      ref.invalidate(availableSurveysProvider);
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not submit your survey. Try again.'),
          ),
        );
      }
    }
  }
}

class _TakeMessage extends StatelessWidget {
  const _TakeMessage({required this.title, required this.message});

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
