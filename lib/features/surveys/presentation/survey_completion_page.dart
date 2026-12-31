import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';

class SurveyCompletionPage extends StatelessWidget {
  const SurveyCompletionPage({
    required this.surveyId,
    this.pendingSync = false,
    super.key,
  });

  final String surveyId;
  final bool pendingSync;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Survey complete')),
    body: AppResponsiveContent(
      child: Center(
        child: AppSurfaceCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                pendingSync
                    ? Icons.cloud_upload_outlined
                    : Icons.check_circle_outline,
                size: 52,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Text(
                pendingSync
                    ? 'Your response is saved on this device.'
                    : 'Thank you for sharing your perspective.',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                pendingSync
                    ? 'It will sync automatically when your connection returns.'
                    : 'Your response has been submitted and added to your history.',
              ),
              const SizedBox(height: AppTokens.spaceLg),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: [
                  if (!pendingSync)
                    FilledButton.icon(
                      onPressed: () => context.go('/history'),
                      icon: const Icon(Icons.history),
                      label: const Text('View response history'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/surveys'),
                    icon: const Icon(Icons.poll_outlined),
                    label: const Text('Available surveys'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
