import 'package:material_ui/material_ui.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Response history')),
      body: const Center(
        child: Text('Your submitted survey responses will appear here.'),
      ),
    );
  }
}
