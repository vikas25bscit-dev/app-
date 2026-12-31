import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surveyra/app/surveyra_app.dart';

void main() {
  testWidgets('app shell opens and routes to surveys', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SurveyraApp()));

    expect(find.text('Surveyra'), findsOneWidget);
    expect(find.text('Your neighborhood, your voice.'), findsOneWidget);

    await tester.tap(find.text('Surveys').last);
    await tester.pumpAndSettle();

    expect(find.text('Published surveys will appear here.'), findsOneWidget);
  });
}
