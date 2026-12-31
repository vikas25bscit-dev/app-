import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/dashboard/application/dashboard_providers.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/survey_providers.dart';
import '../domain/survey_question.dart';
import '../domain/survey_question_validators.dart';

class SurveyQuestionEditorPage extends ConsumerStatefulWidget {
  const SurveyQuestionEditorPage({required this.surveyId, super.key});

  final String surveyId;

  @override
  ConsumerState<SurveyQuestionEditorPage> createState() =>
      _SurveyQuestionEditorPageState();
}

class _SurveyQuestionEditorPageState
    extends ConsumerState<SurveyQuestionEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _promptController = TextEditingController();
  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];
  String _questionType = 'short_text';
  bool _isRequired = true;
  bool _saving = false;
  String? _feedback;
  bool _feedbackIsError = false;

  @override
  void dispose() {
    _promptController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(dashboardSummaryProvider);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Survey questions'),
      ),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _PageStateMessage(
          title: 'Could not verify administrator access',
          message: 'Check your connection and try again.',
          onRetry: () => ref.invalidate(dashboardSummaryProvider),
        ),
        data: (value) => value == null || !value.isAdmin
            ? const _PageStateMessage(
                title: 'Administrator access required',
                message:
                    'Only Surveyra administrators can edit survey questions.',
              )
            : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final questions = ref.watch(surveyQuestionsProvider(widget.surveyId));
    return ListView(
      children: [
        AppResponsiveContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppPageHeader(
                title: 'Build your survey',
                description: 'Add text or choice questions and choose which answers are required.',
              ),
              const SizedBox(height: AppTokens.spaceLg),
              AppSurfaceCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'New question',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      TextFormField(
                        controller: _promptController,
                        textCapitalization: TextCapitalization.sentences,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          labelText: 'Question text',
                          hintText: 'What would you like to ask?',
                          prefixIcon: Icon(Icons.help_outline),
                        ),
                        validator: SurveyQuestionValidators.prompt,
                        onChanged: (_) => _clearFeedback(),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      DropdownButtonFormField<String>(
                        key: ValueKey('question-type-$_questionType'),
                        initialValue: _questionType,
                        decoration: const InputDecoration(
                          labelText: 'Answer type',
                          prefixIcon: Icon(Icons.format_list_bulleted),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'short_text',
                            child: Text('Text response'),
                          ),
                          DropdownMenuItem(
                            value: 'single_choice',
                            child: Text('Single choice'),
                          ),
                          DropdownMenuItem(
                            value: 'multiple_choice',
                            child: Text('Multiple choice'),
                          ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() => _questionType = value);
                                _clearFeedback();
                              },
                      ),
                      if (_questionType != 'short_text') ...[
                        const SizedBox(height: AppTokens.spaceMd),
                        Text(
                          'Answer options',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppTokens.spaceXs),
                        for (
                          var index = 0;
                          index < _optionControllers.length;
                          index++
                        )
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppTokens.spaceSm,
                            ),
                            child: TextFormField(
                              key: ValueKey(
                                'survey-option-$index-${_optionControllers.length}',
                              ),
                              controller: _optionControllers[index],
                              textCapitalization: TextCapitalization.sentences,
                              maxLength: 500,
                              decoration: InputDecoration(
                                labelText: 'Option ${index + 1}',
                                prefixIcon: const Icon(
                                  Icons.radio_button_unchecked,
                                ),
                                counterText: '',
                                suffixIcon: _optionControllers.length <= 2
                                    ? null
                                    : IconButton(
                                        tooltip: 'Remove option ${index + 1}',
                                        onPressed: _saving
                                            ? null
                                            : () => _removeOption(index),
                                        icon: const Icon(Icons.close),
                                      ),
                              ),
                              validator: SurveyQuestionValidators.option,
                              onChanged: (_) => _clearFeedback(),
                            ),
                          ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed:
                                _saving || _optionControllers.length >= 10
                                ? null
                                : _addOption,
                            icon: const Icon(Icons.add),
                            label: const Text('Add option'),
                          ),
                        ),
                      ],
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Required question'),
                        subtitle: Text(
                          _isRequired
                              ? 'Members must answer this question.'
                              : 'Members may skip this question.',
                        ),
                        value: _isRequired,
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _isRequired = value),
                      ),
                      if (_feedback != null) ...[
                        const SizedBox(height: AppTokens.spaceSm),
                        _FeedbackMessage(
                          message: _feedback!,
                          isError: _feedbackIsError,
                        ),
                      ],
                      const SizedBox(height: AppTokens.spaceMd),
                      FilledButton.icon(
                        onPressed: _saving ? null : _addQuestion,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.add),
                        label: Text(
                          _saving ? 'Adding question…' : 'Add question',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              Text(
                'Questions in this draft',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              if (_saving) const LinearProgressIndicator(),
              questions.when(
                loading: () => const AppSurfaceCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stack) => AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Could not load the draft questions.'),
                      TextButton.icon(
                        onPressed: () => ref.invalidate(
                          surveyQuestionsProvider(widget.surveyId),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
                data: (items) => items.isEmpty
                    ? const AppSurfaceCard(
                        child: Text(
                          'No questions yet. Add the first question above.',
                        ),
                      )
                    : Column(
                        children: items
                            .asMap()
                            .entries
                            .map((entry) {
                              final index = entry.key;
                              final question = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppTokens.spaceSm,
                                ),
                                child: _QuestionCard(
                                  question: question,
                                  canMoveUp: index > 0,
                                  canMoveDown: index < items.length - 1,
                                  enabled: !_saving,
                                  onEdit: () => _editQuestion(question),
                                  onDelete: () => _confirmDelete(question),
                                  onMoveUp: () => _confirmMove(index, -1),
                                  onMoveDown: () => _confirmMove(index, 1),
                                ),
                              );
                            })
                            .toList(growable: false),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _addOption() {
    setState(() => _optionControllers.add(TextEditingController()));
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= 2) return;
    final controller = _optionControllers.removeAt(index);
    controller.dispose();
    setState(() {});
  }

  Future<void> _addQuestion() async {
    if (!_formKey.currentState!.validate()) return;
    final optionValues = _questionType == 'short_text'
        ? const <String>[]
        : _optionControllers
              .map((controller) => controller.text.trim())
              .toList();
    final optionError = SurveyQuestionValidators.options(
      optionValues,
      _questionType,
    );
    if (optionError != null) {
      setState(() {
        _feedback = optionError;
        _feedbackIsError = true;
      });
      return;
    }
    final repository = ref.read(surveyRepositoryProvider);
    if (repository == null) {
      setState(() {
        _feedback = 'Connect Supabase before adding questions.';
        _feedbackIsError = true;
      });
      return;
    }
    setState(() {
      _saving = true;
      _feedback = null;
      _feedbackIsError = false;
    });
    try {
      await repository.createQuestion(
        surveyId: widget.surveyId,
        prompt: _promptController.text,
        questionType: _questionType,
        isRequired: _isRequired,
        options: optionValues,
      );
      ref.invalidate(surveyQuestionsProvider(widget.surveyId));
      if (mounted) {
        _promptController.clear();
        for (final option in _optionControllers) {
          option.clear();
        }
        setState(() {
          _feedback = 'Question added to the draft.';
          _feedbackIsError = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _feedback =
              'Could not add this question. Check the draft and try again.';
          _feedbackIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editQuestion(SurveyQuestion question) async {
    final edit = await showDialog<_QuestionEditDraft>(
      context: context,
      builder: (context) => _QuestionEditDialog(question: question),
    );
    if (edit == null) return;
    final repository = ref.read(surveyRepositoryProvider);
    if (repository == null) return;
    await _performQuestionChange(
      () => repository.updateQuestion(
        questionId: question.id,
        prompt: edit.prompt,
        questionType: edit.questionType,
        isRequired: edit.isRequired,
        options: edit.options,
      ),
      'Question changes saved.',
    );
  }

  Future<void> _confirmDelete(SurveyQuestion question) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Delete question?'),
        content: Text(
          '“${question.prompt}” and its answer options will be removed from this draft.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete question'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final repository = ref.read(surveyRepositoryProvider);
    if (repository == null) return;
    await _performQuestionChange(
      () => repository.deleteQuestion(question.id),
      'Question deleted.',
    );
  }

  Future<void> _confirmMove(int currentIndex, int direction) async {
    final questions = ref.read(surveyQuestionsProvider(widget.surveyId)).value;
    if (questions == null) return;
    final destination = currentIndex + direction;
    if (destination < 0 || destination >= questions.length) return;
    final question = questions[currentIndex];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.swap_vert),
        title: const Text('Change question order?'),
        content: Text(
          'Move “${question.prompt}” to position ${destination + 1}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Move question'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final reordered = [...questions];
    final moved = reordered.removeAt(currentIndex);
    reordered.insert(destination, moved);
    final repository = ref.read(surveyRepositoryProvider);
    if (repository == null) return;
    await _performQuestionChange(
      () => repository.reorderQuestions(
        widget.surveyId,
        reordered.map((item) => item.id).toList(growable: false),
      ),
      'Question order saved.',
    );
  }

  Future<void> _performQuestionChange(
    Future<void> Function() change,
    String successMessage,
  ) async {
    setState(() {
      _saving = true;
      _feedback = null;
      _feedbackIsError = false;
    });
    try {
      await change();
      ref.invalidate(surveyQuestionsProvider(widget.surveyId));
      if (mounted) setState(() => _feedback = successMessage);
    } catch (_) {
      if (mounted) {
        setState(() {
          _feedback =
              'Could not save this change. Check the draft and try again.';
          _feedbackIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _clearFeedback() {
    if (_feedback == null) return;
    setState(() {
      _feedback = null;
      _feedbackIsError = false;
    });
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.enabled,
    required this.onEdit,
    required this.onDelete,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final SurveyQuestion question;
  final bool canMoveUp;
  final bool canMoveDown;
  final bool enabled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;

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
            const SizedBox(width: AppTokens.spaceSm),
            Chip(label: Text(question.isRequired ? 'Required' : 'Optional')),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSm),
        Row(
          children: [
            Expanded(
              child: Text(
                question.typeLabel,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            IconButton(
              tooltip: 'Move question up',
              onPressed: enabled && canMoveUp ? onMoveUp : null,
              icon: const Icon(Icons.arrow_upward),
            ),
            IconButton(
              tooltip: 'Move question down',
              onPressed: enabled && canMoveDown ? onMoveDown : null,
              icon: const Icon(Icons.arrow_downward),
            ),
            IconButton(
              tooltip: 'Edit question',
              onPressed: enabled ? onEdit : null,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete question',
              onPressed: enabled ? onDelete : null,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        if (question.options.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceXs,
            runSpacing: AppTokens.spaceXs,
            children: question.options
                .map((option) => Chip(label: Text(option.label)))
                .toList(),
          ),
        ],
      ],
    ),
  );
}

class _QuestionEditDraft {
  const _QuestionEditDraft({
    required this.prompt,
    required this.questionType,
    required this.isRequired,
    required this.options,
  });

  final String prompt;
  final String questionType;
  final bool isRequired;
  final List<String> options;
}

class _QuestionEditDialog extends StatefulWidget {
  const _QuestionEditDialog({required this.question});
  final SurveyQuestion question;

  @override
  State<_QuestionEditDialog> createState() => _QuestionEditDialogState();
}

class _QuestionEditDialogState extends State<_QuestionEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _prompt;
  late final List<TextEditingController> _options;
  late String _questionType;
  late bool _isRequired;

  @override
  void initState() {
    super.initState();
    _prompt = TextEditingController(text: widget.question.prompt);
    _questionType = widget.question.questionType;
    _isRequired = widget.question.isRequired;
    final optionLabels = widget.question.options
        .map((option) => option.label)
        .toList();
    if (_questionType != 'short_text' && optionLabels.length < 2) {
      optionLabels.addAll(List.filled(2 - optionLabels.length, ''));
    }
    _options = optionLabels
        .map((label) => TextEditingController(text: label))
        .toList();
  }

  @override
  void dispose() {
    _prompt.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit question'),
    content: SizedBox(
      width: 540,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _prompt,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Question text'),
                validator: SurveyQuestionValidators.prompt,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              DropdownButtonFormField<String>(
                key: ValueKey('edit-question-type-$_questionType'),
                initialValue: _questionType,
                decoration: const InputDecoration(labelText: 'Answer type'),
                items: const [
                  DropdownMenuItem(
                    value: 'short_text',
                    child: Text('Text response'),
                  ),
                  DropdownMenuItem(
                    value: 'single_choice',
                    child: Text('Single choice'),
                  ),
                  DropdownMenuItem(
                    value: 'multiple_choice',
                    child: Text('Multiple choice'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _questionType = value;
                    if (value != 'short_text' && _options.length < 2) {
                      _options.addAll(
                        List.generate(
                          2 - _options.length,
                          (_) => TextEditingController(),
                        ),
                      );
                    }
                  });
                },
              ),
              if (_questionType != 'short_text') ...[
                const SizedBox(height: AppTokens.spaceMd),
                for (var index = 0; index < _options.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
                    child: TextFormField(
                      key: ValueKey('edit-option-$index-${_options.length}'),
                      controller: _options[index],
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: 'Option ${index + 1}',
                        counterText: '',
                        suffixIcon: _options.length <= 2
                            ? null
                            : IconButton(
                                tooltip: 'Remove option ${index + 1}',
                                onPressed: () => setState(() {
                                  _options.removeAt(index).dispose();
                                }),
                                icon: const Icon(Icons.close),
                              ),
                      ),
                      validator: SurveyQuestionValidators.option,
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _options.length >= 10
                        ? null
                        : () => setState(
                            () => _options.add(TextEditingController()),
                          ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add option'),
                  ),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Required question'),
                value: _isRequired,
                onChanged: (value) => setState(() => _isRequired = value),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save changes')),
    ],
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final options = _questionType == 'short_text'
        ? const <String>[]
        : _options.map((option) => option.text.trim()).toList();
    final error = SurveyQuestionValidators.options(options, _questionType);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.of(context).pop(
      _QuestionEditDraft(
        prompt: _prompt.text.trim(),
        questionType: _questionType,
        isRequired: _isRequired,
        options: options,
      ),
    );
  }
}

class _FeedbackMessage extends StatelessWidget {
  const _FeedbackMessage({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: isError ? colors.errorContainer : colors.primaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.controlRadius),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isError ? colors.onErrorContainer : colors.onPrimaryContainer,
        ),
      ),
    );
  }
}

class _PageStateMessage extends StatelessWidget {
  const _PageStateMessage({
    required this.title,
    required this.message,
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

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
          if (onRetry != null) ...[
            const SizedBox(height: AppTokens.spaceMd),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ],
      ),
    ),
  );
}
