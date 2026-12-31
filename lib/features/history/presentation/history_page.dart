import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/surveys/application/survey_providers.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(responseHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Response history')),
      body: ListView(
        children: [
          AppResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppPageHeader(
                  title: 'Your responses',
                  description: 'Review surveys you have completed and the answers you shared.',
                ),
                const SizedBox(height: AppTokens.spaceLg),
                history.when(
                  loading: () => const AppSurfaceCard(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, stack) => AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Could not load your response history.'),
                        const SizedBox(height: AppTokens.spaceSm),
                        OutlinedButton.icon(
                          onPressed: () =>
                              ref.invalidate(responseHistoryProvider),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.history_outlined,
                          title: 'Your history is clear',
                          message: 'Completed surveys will appear here so you can revisit your responses.',
                        )
                      : Column(
                          children: items
                              .map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppTokens.spaceSm,
                                  ),
                                  child: AppSurfaceCard(
                                    child: ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: const CircleAvatar(
                                        child: Icon(
                                          Icons.assignment_turned_in_outlined,
                                        ),
                                      ),
                                      title: Text(item.surveyTitle),
                                      subtitle: Text(
                                        'Submitted ${_formatDate(item.submittedAt)}',
                                      ),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: () => context.push(
                                        Uri(
                                          path:
                                              '/history/${item.responseId}/review',
                                          queryParameters: {
                                            'surveyId': item.surveyId,
                                            'surveyTitle': item.surveyTitle,
                                            'submittedAt': item.submittedAt
                                                .toUtc()
                                                .toIso8601String(),
                                          },
                                        ).toString(),
                                      ),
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
      ),
    );
  }

  String _formatDate(DateTime value) =>
      '${value.toLocal().day}/${value.toLocal().month}/${value.toLocal().year}';
}
