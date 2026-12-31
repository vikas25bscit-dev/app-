import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/authentication/application/auth_providers.dart';
import '../../../features/dashboard/application/dashboard_providers.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/survey_providers.dart';
import '../data/survey_repository.dart';
import '../domain/available_survey.dart';
import '../domain/survey_draft_validators.dart';
import '../domain/survey_question.dart';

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
        error: (error, stack) => _PageMessage(
          title: 'Surveys are unavailable',
          message: 'Check your connection and try again.',
          retry: () => ref.invalidate(dashboardSummaryProvider),
        ),
        data: (value) => _SurveyList(isAdmin: value?.isAdmin ?? false),
      ),
    );
  }
}

class _SurveyList extends ConsumerWidget {
  const _SurveyList({required this.isAdmin});
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isAdmin) return const _AvailableSurveyContent();
    final surveys = ref.watch(surveyListProvider);
    final auth = ref.watch(authUserProvider);
    final repository = ref.watch(supabaseAuthRepositoryProvider);
    final currentUserId = auth.value?.id ?? repository?.currentUser?.id;
    return ListView(
      children: [
        AppResponsiveContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppPageHeader(
                title: isAdmin ? 'Survey management' : 'Community surveys',
                description: isAdmin
                    ? 'Preview, update, publish, and close your neighborhood surveys.'
                    : 'Share your perspective on the things happening nearby.',
              ),
              if (isAdmin) ...[
                const SizedBox(height: AppTokens.spaceMd),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: () => context.push('/admin/surveys/create'),
                    icon: const Icon(Icons.add),
                    label: const Text('Create survey'),
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceLg),
              surveys.when(
                loading: () => const AppSurfaceCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stack) => _PageMessage(
                  title: 'Could not load surveys',
                  message: 'Check your connection and try again.',
                  retry: () => ref.invalidate(surveyListProvider),
                ),
                data: (items) => items.isEmpty
                    ? Column(
                        children: [
                          AppEmptyState(
                            icon: isAdmin
                                ? Icons.edit_note_outlined
                                : Icons.poll_outlined,
                            title: isAdmin
                                ? 'No surveys yet'
                                : 'No published surveys yet',
                            message: isAdmin
                                ? 'Create a draft to start preparing a neighborhood survey.'
                                : 'When a survey is published for your neighborhood, it will show up here.',
                          ),
                          if (isAdmin) ...[
                            const SizedBox(height: AppTokens.spaceMd),
                            FilledButton.icon(
                              onPressed: () =>
                                  context.push('/admin/surveys/create'),
                              icon: const Icon(Icons.add),
                              label: const Text('Create survey'),
                            ),
                          ],
                        ],
                      )
                    : Column(
                        children: items
                            .map(
                              (survey) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppTokens.spaceMd,
                                ),
                                child: _SurveyCard(
                                  survey: survey,
                                  isAdmin: isAdmin,
                                  canManage:
                                      isAdmin &&
                                      currentUserId == survey.createdBy,
                                  onPublish: () => _confirmAction(
                                    context,
                                    ref,
                                    survey,
                                    'Publish survey?',
                                    'Members will be able to see and answer “${survey.title}”.',
                                    'Publish',
                                    (repo) => repo.publishSurvey(survey.id),
                                  ),
                                  onClose: () => _confirmAction(
                                    context,
                                    ref,
                                    survey,
                                    'Close survey?',
                                    '“${survey.title}” will no longer be visible to members.',
                                    'Close survey',
                                    (repo) => repo.closeSurvey(survey.id),
                                  ),
                                  onDelete: () => _confirmAction(
                                    context,
                                    ref,
                                    survey,
                                    'Delete survey?',
                                    '“${survey.title}” and its questions will be deleted. Surveys with responses cannot be deleted.',
                                    'Delete survey',
                                    (repo) => repo.deleteSurvey(survey.id),
                                    destructive: true,
                                  ),
                                ),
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

  Future<void> _confirmAction(
    BuildContext context,
    WidgetRef ref,
    SurveyDetails survey,
    String title,
    String message,
    String confirmLabel,
    Future<void> Function(SurveyRepository repository) action, {
    bool destructive = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final repository = ref.read(surveyRepositoryProvider);
    if (repository == null) return;
    try {
      await action(repository);
      ref.invalidate(surveyListProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$confirmLabel successful.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save this survey change. Try again.'),
          ),
        );
      }
    }
  }
}

class _AvailableSurveyContent extends ConsumerStatefulWidget {
  const _AvailableSurveyContent();

  @override
  ConsumerState<_AvailableSurveyContent> createState() =>
      _AvailableSurveyContentState();
}

class _AvailableSurveyContentState
    extends ConsumerState<_AvailableSurveyContent> {
  final _searchController = TextEditingController();
  String _query = '';
  String _category = 'All';
  String? _startingSurveyId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surveys = ref.watch(availableSurveysProvider);
    return ListView(
      children: [
        AppResponsiveContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppPageHeader(
                title: 'Available surveys',
                description:
                    'Find a neighborhood survey and share your perspective.',
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search surveys',
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', ...SurveyDraftValidators.categories]
                      .map(
                        (category) => Padding(
                          padding: const EdgeInsets.only(
                            right: AppTokens.spaceXs,
                          ),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: _category == category,
                            onSelected: (_) =>
                                setState(() => _category = category),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              surveys.when(
                loading: () => const AppSurfaceCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stack) => _PageMessage(
                  title: 'Could not load surveys',
                  message: 'Check your connection and try again.',
                  retry: () => ref.invalidate(availableSurveysProvider),
                ),
                data: (items) {
                  final filtered = items.where((item) {
                    final survey = item.survey;
                    final matchesCategory =
                        _category == 'All' || survey.category == _category;
                    final needle = _query.toLowerCase();
                    final matchesQuery =
                        needle.isEmpty ||
                        survey.title.toLowerCase().contains(needle) ||
                        survey.description.toLowerCase().contains(needle) ||
                        survey.category.toLowerCase().contains(needle);
                    return matchesCategory && matchesQuery;
                  }).toList();
                  if (filtered.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.poll_outlined,
                      title: items.isEmpty
                          ? 'No surveys available'
                          : 'No matching surveys',
                      message: items.isEmpty
                          ? 'Published neighborhood surveys will appear here.'
                          : 'Try another search or category.',
                    );
                  }
                  return Column(
                    children: filtered
                        .map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppTokens.spaceMd,
                            ),
                            child: _AvailableSurveyCard(
                              item: item,
                              isStarting: _startingSurveyId == item.survey.id,
                              onAction: item.isClosed || item.isCompleted
                                  ? null
                                  : () => _openSurvey(item),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openSurvey(AvailableSurvey item) async {
    final id = item.survey.id;
    setState(() => _startingSurveyId = id);
    try {
      final responseId =
          item.responseId ??
          await ref.read(surveyRepositoryProvider)!.startResponse(id);
      ref.invalidate(availableSurveysProvider);
      if (mounted) context.push('/surveys/$id/preview?responseId=$responseId');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not start this survey. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _startingSurveyId = null);
    }
  }
}

class _AvailableSurveyCard extends StatelessWidget {
  const _AvailableSurveyCard({
    required this.item,
    required this.isStarting,
    required this.onAction,
  });
  final AvailableSurvey item;
  final bool isStarting;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final survey = item.survey;
    final deadline = survey.deadline;
    final deadlineText = deadline == null
        ? 'No deadline'
        : 'Deadline ${deadline.toLocal().day}/${deadline.toLocal().month}/${deadline.toLocal().year}';
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.spaceSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(survey.title, style: Theme.of(context).textTheme.titleLarge),
              Chip(label: Text(item.statusLabel)),
            ],
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(survey.description),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            children: [
              Chip(label: Text(survey.category)),
              Chip(label: Text(deadlineText)),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          FilledButton.icon(
            onPressed: isStarting ? null : onAction,
            icon: isStarting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    item.isInProgress ? Icons.play_arrow : Icons.edit_outlined,
                  ),
            label: Text(
              isStarting
                  ? 'Opening…'
                  : item.isCompleted
                  ? 'Completed'
                  : item.isClosed
                  ? 'Survey closed'
                  : item.actionLabel,
            ),
          ),
        ],
      ),
    );
  }
}

class _SurveyCard extends StatelessWidget {
  const _SurveyCard({
    required this.survey,
    required this.isAdmin,
    required this.canManage,
    required this.onPublish,
    required this.onClose,
    required this.onDelete,
  });

  final SurveyDetails survey;
  final bool isAdmin;
  final bool canManage;
  final VoidCallback onPublish;
  final VoidCallback onClose;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final deadline = survey.deadline;
    final deadlineText = deadline == null
        ? 'No deadline'
        : 'Deadline ${deadline.toLocal().day}/${deadline.toLocal().month}/${deadline.toLocal().year}';
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            children: [
              Text(survey.title, style: Theme.of(context).textTheme.titleLarge),
              Chip(label: Text(survey.statusLabel)),
            ],
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(survey.description),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            children: [
              Chip(label: Text(survey.category)),
              Chip(label: Text(deadlineText)),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            children: [
              OutlinedButton.icon(
                onPressed: () => context.push('/surveys/${survey.id}/preview'),
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Preview'),
              ),
              if (canManage && survey.isDraft) ...[
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/admin/surveys/${survey.id}/edit'),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      context.push('/admin/surveys/${survey.id}/questions'),
                  icon: const Icon(Icons.format_list_bulleted_add),
                  label: const Text('Questions'),
                ),
                FilledButton.icon(
                  onPressed: onPublish,
                  icon: const Icon(Icons.publish_outlined),
                  label: const Text('Publish'),
                ),
              ],
              if (canManage && survey.isPublished)
                OutlinedButton.icon(
                  onPressed: onClose,
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('Close survey'),
                ),
              if (canManage)
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
            ],
          ),
        ],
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
