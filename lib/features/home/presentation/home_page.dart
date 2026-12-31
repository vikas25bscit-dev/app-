import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Surveyra'),
        actions: [
          IconButton(
            onPressed: () => context.push('/account'),
            tooltip: 'Account',
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            tooltip: 'Appearance settings',
            icon: const Icon(Icons.tune),
          ),
          const SizedBox(width: AppTokens.spaceXs),
        ],
      ),
      body: ListView(
        children: [
          AppResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppPageHeader(
                  title: 'Your neighborhood, your voice.',
                  description: 'Share feedback and help your community make informed decisions.',
                ),
                const SizedBox(height: AppTokens.spaceXl),
                AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.forum_outlined,
                        size: 36,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      Text(
                        'Make your voice count',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppTokens.spaceXs),
                      Text(
                        'Browse current neighborhood surveys and share what matters to you.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppTokens.spaceLg),
                      FilledButton.icon(
                        onPressed: () => context.go('/surveys'),
                        icon: const Icon(Icons.poll_outlined),
                        label: const Text('Browse surveys'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
