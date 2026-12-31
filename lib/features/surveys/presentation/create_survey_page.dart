import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/dashboard/application/dashboard_providers.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/survey_providers.dart';
import '../domain/survey_draft_validators.dart';

class CreateSurveyPage extends ConsumerStatefulWidget {
  const CreateSurveyPage({super.key});

  @override
  ConsumerState<CreateSurveyPage> createState() => _CreateSurveyPageState();
}

class _CreateSurveyPageState extends ConsumerState<CreateSurveyPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _category = SurveyDraftValidators.categories.first;
  DateTime? _deadline;
  bool _saving = false;
  String? _savedSurveyId;
  String? _message;
  bool _messageIsError = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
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
        title: const Text('Create survey'),
      ),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _PageMessage(
          title: 'Could not verify administrator access',
          message: 'Check your connection and try again.',
          retry: () => ref.invalidate(dashboardSummaryProvider),
        ),
        data: (value) => value == null || !value.isAdmin
            ? const _PageMessage(
                title: 'Administrator access required',
                message: 'Only Surveyra administrators can create surveys.',
              )
            : _buildForm(),
      ),
    );
  }

  Widget _buildForm() => ListView(
    children: [
      AppResponsiveContent(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: AppSurfaceCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppPageHeader(
                      title: 'Create a survey draft',
                      description: 'Add the basic details now. You can add questions and publish it later.',
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      maxLength: 160,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        hintText:
                            'What would you like to ask your neighborhood?',
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: SurveyDraftValidators.title,
                      onChanged: (_) => _clearFeedback(),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    TextFormField(
                      controller: _descriptionController,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.newline,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 5000,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'Explain the purpose of this survey.',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                      validator: SurveyDraftValidators.description,
                      onChanged: (_) => _clearFeedback(),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    DropdownButtonFormField<String>(
                      key: ValueKey('survey-category-$_category'),
                      initialValue: _category,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: SurveyDraftValidators.categories
                          .map(
                            (category) => DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: _saving
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(() => _category = value);
                              _clearFeedback();
                            },
                      validator: SurveyDraftValidators.category,
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    TextFormField(
                      key: ValueKey(
                        _deadline?.toIso8601String() ?? 'no-deadline',
                      ),
                      readOnly: true,
                      initialValue: _formatDeadline(),
                      decoration: InputDecoration(
                        labelText: 'Deadline (optional)',
                        hintText: 'No deadline',
                        prefixIcon: const Icon(Icons.event_outlined),
                        suffixIcon: _deadline == null
                            ? const Icon(Icons.calendar_month_outlined)
                            : IconButton(
                                tooltip: 'Clear deadline',
                                onPressed: _saving
                                    ? null
                                    : () => setState(() => _deadline = null),
                                icon: const Icon(Icons.close),
                              ),
                      ),
                      onTap: _saving ? null : _chooseDeadline,
                      validator: (_) => SurveyDraftValidators.deadline(
                        _deadline,
                        DateTime.now(),
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceXs),
                    Text(
                      'The draft stays private until an admin publishes it.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_message != null) ...[
                      const SizedBox(height: AppTokens.spaceMd),
                      _FeedbackMessage(
                        message: _message!,
                        isError: _messageIsError,
                      ),
                    ],
                    const SizedBox(height: AppTokens.spaceLg),
                    FilledButton.icon(
                      onPressed: _saving ? null : _saveDraft,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(_saving ? 'Saving draft…' : 'Save as draft'),
                    ),
                    if (_message != null && !_messageIsError)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppTokens.spaceSm,
                        children: [
                          if (_savedSurveyId != null)
                            TextButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => context.push(
                                      '/admin/surveys/$_savedSurveyId/questions',
                                    ),
                              icon: const Icon(Icons.playlist_add),
                              label: const Text('Add questions'),
                            ),
                          TextButton(
                            onPressed: _saving ? null : _resetForm,
                            child: const Text('Create another draft'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  String _formatDeadline() {
    final date = _deadline;
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _chooseDeadline() async {
    final today = DateTime.now();
    final firstDate = DateTime(today.year, today.month, today.day + 1);
    final selected = await showDatePicker(
      context: context,
      initialDate: _deadline ?? firstDate,
      firstDate: firstDate,
      lastDate: DateTime(today.year + 10, today.month, today.day),
      helpText: 'Choose a future deadline',
    );
    if (!mounted || selected == null) return;
    setState(() => _deadline = selected);
    _clearFeedback();
  }

  Future<void> _saveDraft() async {
    if (!_formKey.currentState!.validate()) return;
    final repository = ref.read(surveyRepositoryProvider);
    if (repository == null) {
      setState(() {
        _message = 'Connect Supabase before saving a survey draft.';
        _messageIsError = true;
      });
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
      _messageIsError = false;
    });
    try {
      final surveyId = await repository.createDraft(
        title: _titleController.text,
        description: _descriptionController.text,
        category: _category,
        deadline: _deadline,
      );
      if (mounted) {
        ref.invalidate(dashboardSummaryProvider);
        setState(() {
          _savedSurveyId = surveyId;
          _message =
              'Survey draft saved. You can add questions before publishing.';
          _messageIsError = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _message =
              'Could not save this draft. Check your connection and try again.';
          _messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _titleController.clear();
    _descriptionController.clear();
    setState(() {
      _category = SurveyDraftValidators.categories.first;
      _deadline = null;
      _savedSurveyId = null;
      _message = null;
      _messageIsError = false;
    });
  }

  void _clearFeedback() {
    if (_message == null) return;
    setState(() {
      _message = null;
      _messageIsError = false;
    });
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

class _PageMessage extends StatelessWidget {
  const _PageMessage({required this.title, required this.message, this.retry});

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
