import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Surveyra')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Your neighborhood, your voice.',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            'Share feedback and help your community make informed decisions.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => context.go('/surveys'),
            icon: const Icon(Icons.poll_outlined),
            label: const Text('Browse surveys'),
          ),
        ],
      ),
    );
  }
}
