# Surveyra

Surveyra is a Flutter app for neighborhood survey management. Admins will create
and publish surveys; community members will respond and review their history.

## Architecture

- `lib/app/` composes the application and global providers.
- `lib/core/` contains shared routing and theme configuration.
- `lib/features/` keeps screens and future feature code grouped by domain.
- `lib/shared/` contains reusable UI shared by features.
- `lib/core/theme/` defines Material 3 tokens, color schemes, and persisted theme mode.
- `lib/features/onboarding/` handles the launch screen and first-run introduction.

Riverpod provides app-level state and dependency access. `go_router` owns the
route table and persistent navigation branches. Shared responsive content,
page headers, surface cards, and empty states live in `lib/shared/widgets/`.
Light, dark, and system appearance choices are stored with `SharedPreferencesAsync`.
Onboarding completion is also stored locally, so returning users go straight to
the app. `supabase_flutter` is included for the backend integration in upcoming
steps.

## Run

```sh
flutter pub get
flutter run
flutter test
flutter analyze
```
