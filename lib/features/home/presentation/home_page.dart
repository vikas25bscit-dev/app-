import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/dashboard/application/dashboard_providers.dart';
import '../../../features/dashboard/domain/dashboard_summary.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';
import '../../../shared/widgets/app_surface_card.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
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
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _DashboardMessage(
          title: 'Dashboard unavailable',
          message: 'We could not load your dashboard. Check your connection and try again.',
          onRetry: () => ref.invalidate(dashboardSummaryProvider),
        ),
        data: (value) => value == null
            ? const _WelcomeDashboard()
            : value.isAdmin
            ? AdminDashboard(summary: value)
            : CommunityDashboard(summary: value),
      ),
    );
  }
}

/// Explicit route guard for the admin workspace. The summary RPC returns a
/// role-limited community summary for members; this route refuses that role.
class AdminDashboardPage extends ConsumerWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Admin dashboard')),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _DashboardMessage(
          title: 'Admin dashboard unavailable',
          message: 'Sign in with an administrator account and try again.',
          onRetry: () => ref.invalidate(dashboardSummaryProvider),
        ),
        data: (value) => value == null || !value.isAdmin
            ? const _DashboardMessage(
                title: 'Administrator access required',
                message: 'This workspace is only available to Surveyra administrators.',
              )
            : AdminDashboard(summary: value, standalone: true),
      ),
    );
  }
}

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({
    required this.summary,
    this.standalone = false,
    super.key,
  });

  final DashboardSummary summary;
  final bool standalone;

  @override
  Widget build(BuildContext context) => _DashboardLayout(
    title: 'Admin dashboard',
    description:
        'Manage neighborhood surveys and follow community participation.',
    stats: [
      _StatData('All surveys', _stat('total_surveys'), Icons.poll_outlined),
      _StatData(
        'Published',
        _stat('published_surveys'),
        Icons.campaign_outlined,
      ),
      _StatData('Responses', _stat('total_responses'), Icons.forum_outlined),
    ],
    actions: [
      _QuickAction(
        label: 'Create survey',
        icon: Icons.edit_note_outlined,
        onPressed: () => context.go('/admin/surveys/create'),
      ),
      _QuickAction(
        label: 'Survey results',
        icon: Icons.bar_chart_outlined,
        onPressed: () => context.go('/admin/results'),
      ),
      _QuickAction(
        label: 'Admin workspace',
        icon: Icons.admin_panel_settings_outlined,
        onPressed: () => standalone ? context.go('/') : context.go('/admin'),
      ),
    ],
    activity: summary.recentActivity,
    adminActivity: true,
  );

  int _stat(String key) => summary.stats[key] ?? 0;
}

class CommunityDashboard extends StatelessWidget {
  const CommunityDashboard({required this.summary, super.key});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) => _DashboardLayout(
    title: 'Your neighborhood, your voice.',
    description: 'Take part in local conversations and keep track of the feedback you have shared.',
    stats: [
      _StatData(
        'Open surveys',
        summary.stats['available_surveys'] ?? 0,
        Icons.poll_outlined,
      ),
      _StatData(
        'Your responses',
        summary.stats['submitted_responses'] ?? 0,
        Icons.check_circle_outline,
      ),
    ],
    actions: [
      _QuickAction(
        label: 'Browse surveys',
        icon: Icons.poll_outlined,
        onPressed: () => context.go('/surveys'),
      ),
      _QuickAction(
        label: 'Response history',
        icon: Icons.history,
        onPressed: () => context.go('/history'),
      ),
    ],
    activity: summary.recentActivity,
  );
}

class _DashboardLayout extends StatelessWidget {
  const _DashboardLayout({
    required this.title,
    required this.description,
    required this.stats,
    required this.actions,
    required this.activity,
    this.adminActivity = false,
  });

  final String title;
  final String description;
  final List<_StatData> stats;
  final List<_QuickAction> actions;
  final List<DashboardActivity> activity;
  final bool adminActivity;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      AppResponsiveContent(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppPageHeader(title: title, description: description),
            const SizedBox(height: AppTokens.spaceLg),
            Wrap(
              spacing: AppTokens.spaceMd,
              runSpacing: AppTokens.spaceMd,
              children: stats
                  .map(
                    (stat) =>
                        SizedBox(width: 210, child: _StatCard(stat: stat)),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppTokens.spaceLg),
            Text(
              'Quick actions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceSm,
              children: actions,
            ),
            const SizedBox(height: AppTokens.spaceLg),
            AppSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent activity',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  if (activity.isEmpty)
                    Text(
                      adminActivity
                          ? 'New community responses will appear here.'
                          : 'Your completed survey responses will appear here.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    )
                  else
                    ...activity.map(
                      (item) =>
                          _ActivityRow(activity: item, admin: adminActivity),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _StatData {
  const _StatData(this.label, this.value, this.icon);
  final String label;
  final int value;
  final IconData icon;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat});
  final _StatData stat;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    child: Row(
      children: [
        Icon(stat.icon, color: Theme.of(context).colorScheme.primary, size: 30),
        const SizedBox(width: AppTokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${stat.value}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(stat.label, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    ),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: onPressed,
    icon: Icon(icon),
    label: Text(label),
  );
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.activity, required this.admin});
  final DashboardActivity activity;
  final bool admin;

  @override
  Widget build(BuildContext context) {
    final date = activity.occurredAt;
    final dateText = date == null
        ? ''
        : '${date.toLocal().day}/${date.toLocal().month}/${date.toLocal().year}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.forum_outlined)),
      title: Text(
        admin
            ? '${activity.memberName ?? 'A community member'} responded'
            : 'You submitted a response',
      ),
      subtitle: Text(activity.surveyTitle),
      trailing: dateText.isEmpty ? null : Text(dateText),
    );
  }
}

class _WelcomeDashboard extends StatelessWidget {
  const _WelcomeDashboard();

  @override
  Widget build(BuildContext context) => ListView(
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
                  TextButton.icon(
                    onPressed: () => context.push('/account'),
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Sign in or create account'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage({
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
