import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:surveyra/app/surveyra_app.dart';
import 'package:surveyra/core/theme/theme_mode_provider.dart';
import 'package:surveyra/core/theme/theme_mode_repository.dart';

void main() {
  testWidgets('app shell routes between its feature pages', (tester) async {
    final repository = _InMemoryThemeModeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [themeModeRepositoryProvider.overrideWithValue(repository)],
        child: const SurveyraApp(),
      ),
    );

    expect(find.text('Your neighborhood, your voice.'), findsOneWidget);

    await tester.tap(find.text('Surveys').last);
    await tester.pumpAndSettle();
    expect(find.text('No published surveys yet'), findsOneWidget);

    await tester.tap(find.text('History').last);
    await tester.pumpAndSettle();
    expect(find.text('Your responses'), findsOneWidget);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Appearance settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(repository.savedMode, ThemeMode.dark);
  });

  testWidgets('wide layouts show the navigation rail', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeRepositoryProvider.overrideWithValue(
            _InMemoryThemeModeRepository(),
          ),
        ],
        child: const SurveyraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  test('theme mode is restored and saved through its repository', () async {
    final repository = _InMemoryThemeModeRepository(ThemeMode.dark);
    final container = ProviderContainer(
      overrides: [themeModeRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    expect(await container.read(themeModeProvider.future), ThemeMode.dark);

    await container
        .read(themeModeProvider.notifier)
        .setThemeMode(ThemeMode.light);

    expect(repository.savedMode, ThemeMode.light);
    expect(container.read(themeModeProvider).value, ThemeMode.light);
  });
}

class _InMemoryThemeModeRepository implements ThemeModeRepository {
  _InMemoryThemeModeRepository([this.savedMode = ThemeMode.system]);

  ThemeMode savedMode;

  @override
  Future<ThemeMode> load() async => savedMode;

  @override
  Future<void> save(ThemeMode mode) async {
    savedMode = mode;
  }
}
