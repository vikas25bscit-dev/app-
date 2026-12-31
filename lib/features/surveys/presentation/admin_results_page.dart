import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/dashboard/application/dashboard_providers.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../application/survey_providers.dart';
import '../domain/survey_result_summary.dart';

class AdminResultsPage extends ConsumerWidget {
  const AdminResultsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Survey results')),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => const _ResultsMessage(
          title: 'Results unavailable',
          message: 'Administrator access could not be confirmed.',
        ),
        data: (value) => value == null || !value.isAdmin
            ? const _ResultsMessage(
                title: 'Administrator access required',
                message: 'Survey results are available to administrators only.',
              )
            : const _AdminResultsContent(),
      ),
    );
  }
}

class _AdminResultsContent extends ConsumerStatefulWidget {
  const _AdminResultsContent();

  @override
  ConsumerState<_AdminResultsContent> createState() =>
      _AdminResultsContentState();
}

class _AdminResultsContentState extends ConsumerState<_AdminResultsContent> {
  final _searchController = TextEditingController();
  String _search = '';
  String _status = 'All';
  String _category = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(surveyResultsProvider);
    return ListView(
      children: [
        AppResponsiveContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppPageHeader(
                title: 'Survey results',
                description: 'Review community participation across your neighborhood surveys.',
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _search = value.trim()),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search surveys',
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _search = '');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              _filterChips(
                ['All', 'Draft', 'Published', 'Closed'],
                _status,
                (value) => setState(() => _status = value),
                'Status',
              ),
              const SizedBox(height: AppTokens.spaceXs),
              _filterChips(
                const [
                  'All',
                  'Community',
                  'Safety',
                  'Parks',
                  'Transport',
                  'Other',
                ],
                _category,
                (value) => setState(() => _category = value),
                'Category',
              ),
              const SizedBox(height: AppTokens.spaceMd),
              results.when(
                loading: () => const AppSurfaceCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stack) => AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Could not load survey results.'),
                      const SizedBox(height: AppTokens.spaceSm),
                      OutlinedButton.icon(
                        onPressed: () => ref.invalidate(surveyResultsProvider),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
                data: (items) => _buildResults(context, items),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filterChips(
    List<String> values,
    String selected,
    ValueChanged<String> onSelected,
    String tooltip,
  ) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: values
          .map(
            (value) => Padding(
              padding: const EdgeInsets.only(right: AppTokens.spaceXs),
              child: ChoiceChip(
                tooltip: '$tooltip: $value',
                label: Text(value),
                selected: selected == value,
                onSelected: (_) => onSelected(value),
              ),
            ),
          )
          .toList(growable: false),
    ),
  );

  Widget _buildResults(BuildContext context, List<SurveyResultSummary> items) {
    final totalSubmitted = items.fold<int>(
      0,
      (sum, item) => sum + item.submittedResponses,
    );
    final totalInProgress = items.fold<int>(
      0,
      (sum, item) => sum + item.inProgressResponses,
    );
    final all = items
        .where((item) {
          final matchesSearch =
              _search.isEmpty ||
              item.title.toLowerCase().contains(_search.toLowerCase()) ||
              item.description.toLowerCase().contains(_search.toLowerCase()) ||
              item.category.toLowerCase().contains(_search.toLowerCase());
          final matchesStatus = _status == 'All' || item.statusLabel == _status;
          final matchesCategory =
              _category == 'All' || item.category == _category;
          return matchesSearch && matchesStatus && matchesCategory;
        })
        .toList(growable: false);
    final maxResponses = all.fold<int>(
      0,
      (max, item) =>
          item.submittedResponses > max ? item.submittedResponses : max,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppTokens.spaceSm,
          runSpacing: AppTokens.spaceSm,
          children: [
            _StatisticCard(
              label: 'Surveys',
              value: '${items.length}',
              icon: Icons.poll_outlined,
            ),
            _StatisticCard(
              label: 'Submitted',
              value: '$totalSubmitted',
              icon: Icons.check_circle_outline,
            ),
            _StatisticCard(
              label: 'In progress',
              value: '$totalInProgress',
              icon: Icons.pending_actions_outlined,
            ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceLg),
        Text(
          'Submitted responses',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppTokens.spaceSm),
        if (all.isEmpty)
          AppEmptyState(
            icon: Icons.bar_chart_outlined,
            title: items.isEmpty
                ? 'No surveys to report'
                : 'No matching surveys',
            message: items.isEmpty
                ? 'Survey response summaries will appear here.'
                : 'Change the search or filters to see results.',
          )
        else
          ...all.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
              child: _SurveyResultCard(item: item, maxResponses: maxResponses),
            ),
          ),
      ],
    );
  }
}

class _StatisticCard extends StatelessWidget {
  const _StatisticCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    child: AppSurfaceCard(
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: AppTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: Theme.of(context).textTheme.headlineSmall),
                Text(label),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SurveyResultCard extends StatelessWidget {
  const _SurveyResultCard({required this.item, required this.maxResponses});
  final SurveyResultSummary item;
  final int maxResponses;

  @override
  Widget build(BuildContext context) {
    final chartValue = maxResponses == 0
        ? 0.0
        : item.submittedResponses / maxResponses;
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.spaceSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(item.title, style: Theme.of(context).textTheme.titleMedium),
              Chip(label: Text(item.statusLabel)),
              Chip(label: Text(item.category)),
            ],
          ),
          if (item.description.isNotEmpty) ...[
            const SizedBox(height: AppTokens.spaceXs),
            Text(item.description),
          ],
          const SizedBox(height: AppTokens.spaceSm),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: chartValue,
                  minHeight: 10,
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Text('${item.submittedResponses} submitted'),
            ],
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            '${item.inProgressResponses} in progress · ${item.totalResponses} total responses',
          ),
        ],
      ),
    );
  }
}

class _ResultsMessage extends StatelessWidget {
  const _ResultsMessage({required this.title, required this.message});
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
