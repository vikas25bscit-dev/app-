import 'package:material_ui/material_ui.dart';

class SurveysPage extends StatelessWidget {
  const SurveysPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Surveys')),
      body: const Center(child: Text('Published surveys will appear here.')),
    );
  }
}
