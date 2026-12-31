import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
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
                  description: 'Keep track of the neighborhood surveys you have completed.',
                ),
                const SizedBox(height: AppTokens.spaceLg),
                const AppEmptyState(
                  icon: Icons.history_outlined,
                  title: 'Your history is clear',
                  message: 'Completed surveys will be listed here so you can revisit your responses.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
