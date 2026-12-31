import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';

class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({required this.child, this.padding, super.key});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppTokens.spaceLg),
        child: child,
      ),
    );
  }
}
