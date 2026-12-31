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
- `lib/features/authentication/` contains the Supabase Auth repository, providers, and account screen.

Riverpod provides app-level state and dependency access. `go_router` owns the
route table and persistent navigation branches. Shared responsive content,
page headers, surface cards, and empty states live in `lib/shared/widgets/`.
Light, dark, and system appearance choices are stored with `SharedPreferencesAsync`.
Onboarding completion is also stored locally, so returning users go straight to
the app. `supabase_flutter` is included for the backend integration in upcoming
steps.

## Supabase setup

1. Create a Supabase project and enable Email under **Authentication → Sign In / Providers**.
2. Copy the **Project URL** and **publishable key** from the project dashboard.
3. Copy `env/supabase.example.json` to `env/supabase.local.json` and fill in those two values.
4. Run with `flutter run --dart-define-from-file=env/supabase.local.json`.

`env/supabase.local.json` is ignored by Git. Flutter embeds build-time defines in
the app, so use only the Supabase publishable key in this client. Never use a
secret or `service_role` key here. Keep database access protected by Row Level
Security policies. `Supabase.initialize` runs before the app starts; Supabase
Flutter persists and restores the signed-in session by default.

The account page validates email and password input, shows authentication errors
inline, and supports password visibility and autofill. Session state is read as
soon as the restored Supabase client is available.

## Run

```sh
flutter pub get
flutter run
flutter test
flutter analyze
```
