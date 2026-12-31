import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../authentication/application/auth_providers.dart';
import '../../../features/dashboard/application/dashboard_providers.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/survey_providers.dart';
import '../domain/survey_draft_validators.dart';

class EditSurveyPage extends ConsumerStatefulWidget {
  const EditSurveyPage({required this.surveyId, super.key});
  final String surveyId;

  @override
  ConsumerState<EditSurveyPage> createState() => _EditSurveyPageState();
}

class _EditSurveyPageState extends ConsumerState<EditSurveyPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String _category = SurveyDraftValidators.categories.first;
  DateTime? _deadline;
  String? _loadedSurveyId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(dashboardSummaryProvider);
    final details = ref.watch(surveyDetailsProvider(widget.surveyId));
    final auth = ref.watch(authUserProvider);
    final repository = ref.watch(supabaseAuthRepositoryProvider);
    final userId = auth.value?.id ?? repository?.currentUser?.id;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Edit survey'),
      ),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _PageState(
          title: 'Could not verify administrator access',
          message: 'Check your connection and try again.',
        ),
        data: (role) {
          if (role == null || !role.isAdmin) {
            return const _PageState(
              title: 'Administrator access required',
              message: 'Only administrators can edit survey drafts.',
            );
          }
          return details.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => _PageState(
              title: 'Could not load survey',
              message: 'Check your connection and try again.',
              retry: () =>
                  ref.invalidate(surveyDetailsProvider(widget.surveyId)),
            ),
            data: (survey) {
              if (survey == null ||
                  !survey.isDraft ||
                  survey.createdBy != userId) {
                return const _PageState(
                  title: 'Draft is unavailable',
                  message: 'Only the admin who created an editable draft can change it.',
                );
              }
              if (_loadedSurveyId != survey.id) {
                _loadedSurveyId = survey.id;
                _title.text = survey.title;
                _description.text = survey.description;
                _category = survey.category;
                _deadline = survey.deadline?.toLocal();
              }
              return _form();
            },
          );
        },
      ),
    );
  }

  Widget _form() => ListView(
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
                      title: 'Edit survey draft',
                      description:
                          'Changes are saved to your draft in Supabase.',
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    TextFormField(
                      controller: _title,
                      maxLength: 160,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: SurveyDraftValidators.title,
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    TextFormField(
                      controller: _description,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 5000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        alignLabelWithHint: true,
                      ),
                      validator: SurveyDraftValidators.description,
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    DropdownButtonFormField<String>(
                      key: ValueKey('edit-survey-category-$_category'),
                      initialValue: _category,
                      decoration: const InputDecoration(labelText: 'Category'),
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
                              if (value != null) {
                                setState(() => _category = value);
                              }
                            },
                      validator: SurveyDraftValidators.category,
                    ),
                    const SizedBox(height: AppTokens.spaceMd),
                    TextFormField(
                      key: ValueKey(
                        _deadline?.toIso8601String() ?? 'no-deadline',
                      ),
                      initialValue: _formatDeadline(),
                      readOnly: true,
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
                    if (_error != null) ...[
                      const SizedBox(height: AppTokens.spaceMd),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppTokens.spaceLg),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save changes'),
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
    );
    if (!mounted || selected == null) return;
    setState(() => _deadline = selected);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final repository = ref.read(surveyRepositoryProvider);
    if (repository == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await repository.updateSurvey(
        surveyId: widget.surveyId,
        title: _title.text,
        description: _description.text,
        category: _category,
        deadline: _deadline,
      );
      ref.invalidate(surveyListProvider);
      ref.invalidate(surveyDetailsProvider(widget.surveyId));
      ref.invalidate(dashboardSummaryProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Survey changes saved.')));
        await Navigator.of(context).maybePop();
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not save changes. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _PageState extends StatelessWidget {
  const _PageState({required this.title, required this.message, this.retry});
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
