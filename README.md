# Surveyra

Surveyra is a Flutter app for neighborhood survey management. Admins will create
and publish surveys; community members will respond and review their history.

## Architecture

- `lib/app/` composes the application and global providers.
- `lib/core/` contains shared routing and theme configuration.
- `lib/features/` keeps screens and future feature code grouped by domain.
- `lib/shared/` contains reusable UI shared by features.

Riverpod provides app-level state and dependency access. `go_router` owns the
route table and persistent bottom-navigation branches. `supabase_flutter` is
included for the backend integration in upcoming steps.

## Run

```sh
flutter pub get
flutter run
flutter test
flutter analyze
```
