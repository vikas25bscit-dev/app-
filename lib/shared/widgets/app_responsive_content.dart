import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';

class AppResponsiveContent extends StatelessWidget {
  const AppResponsiveContent({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding =
        MediaQuery.sizeOf(context).width >= AppTokens.compactBreakpoint
        ? AppTokens.spaceXl
        : AppTokens.spaceMd;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppTokens.pageMaxWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            AppTokens.spaceLg,
            horizontalPadding,
            AppTokens.spaceXl,
          ),
          child: child,
        ),
      ),
    );
  }
}
