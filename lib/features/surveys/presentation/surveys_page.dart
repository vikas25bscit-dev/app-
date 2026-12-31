import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_responsive_content.dart';

class SurveysPage extends StatelessWidget {
  const SurveysPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Surveys')),
      body: ListView(
        children: [
          AppResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppPageHeader(
                  title: 'Community surveys',
                  description:
                      'Share your perspective on the things happening nearby.',
                ),
                const SizedBox(height: AppTokens.spaceLg),
                const AppEmptyState(
                  icon: Icons.poll_outlined,
                  title: 'No published surveys yet',
                  message: 'When a survey is published for your neighborhood, it will show up here.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
