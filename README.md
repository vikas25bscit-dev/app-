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
3. Run the SQL migrations in `supabase/migrations/` in filename order in the Supabase SQL Editor. They create profiles and private roles, survey content and response tables with RLS, the role-aware dashboard summary, survey category/deadline fields, admin question functions, survey lifecycle functions, deadline-aware response access, member-owned response-history access, and client-ID grants for idempotent offline retries.
4. Copy `env/supabase.example.json` to `env/supabase.local.json` and fill in the project URL and publishable key. Keep the redirect URL as `surveyra://auth/callback` for Android, or set it to a registered web redirect for a web build.
5. Run with `flutter run --dart-define-from-file=env/supabase.local.json`.
6. Add the redirect URL to **Authentication → URL Configuration → Redirect URLs** in the Supabase dashboard. Password recovery emails return to Surveyra, where the password recovery event opens the new password form.

`env/supabase.local.json` is ignored by Git. Flutter embeds build-time defines in
the app, so use only the Supabase publishable key in this client. Never use a
secret or `service_role` key here. Keep database access protected by Row Level
Security policies. `Supabase.initialize` runs before the app starts; Supabase
Flutter persists and restores the signed-in session by default.

The account page validates email and password input, shows authentication errors
inline, and supports password visibility and autofill. Session state is read as
soon as the restored Supabase client is available.

Registration asks for a name, email, password, and confirmation. The database
trigger creates each profile and assigns `community_member`; the client never
sends a role. The private role table has no client privileges, so Admin roles
must be assigned through a trusted database operation.

Admins can create and publish surveys through the authenticated API after their
role is assigned in `private.user_roles`. Community members can read published
surveys and manage one unsubmitted response per survey; submitted responses are
read-only to their owner and visible to admins. Answers are scoped to the
member's own unsubmitted response, and choice options must belong to the same
question.

The home dashboard displays different statistics, actions, and recent activity
for admins and community members. The `/admin` route checks the role-limited
dashboard summary before showing the admin workspace. The summary RPC returns
admin aggregates only to admins and a member's own response history to members.

Admins can create survey drafts with a title, description, category, and
optional future deadline. Draft inserts are protected by the survey RLS policy;
only admins can write them. Admins can then add text, single-choice, and
multiple-choice questions to that draft. Choice options and the required flag
are saved with each question through admin-only database functions. Question
edits, deletions, and ordering changes are saved transactionally; questions on
surveys with responses are protected from draft edits.

Admins can preview drafts, edit draft details, publish surveys with questions,
close published surveys, and delete surveys that have no responses. Members see
published surveys through Row Level Security; closing a survey removes it from
their published survey list while preserving its response history.
Members can search and filter published surveys, start a response before its
deadline, and return to an in-progress response from the available surveys list.
The take-survey flow saves single-choice, multiple-choice, and text answers as
members work, tracks answered-question progress, and validates required answers
before submission. PostgreSQL enforces one response per member and survey;
submissions only transition an unsubmitted response once. Successful submissions
show a confirmation screen with a direct link to response history.
Members can open their submitted response history and review saved answers;
history queries and RLS policies limit survey and answer access to their own
responses, including surveys that have since closed.
Administrators can search and filter survey summaries with submitted and
in-progress counts; the results view reads response rows through the existing
administrator-only RLS policy.
Survey metadata, questions, response drafts, and answer changes are cached in
user-scoped local storage. Failed response writes remain queued and retry when
the app resumes or its periodic sync check reaches Supabase again.

Members can request a password reset from the sign-in form. Reset links open a
new password form, and Supabase updates the password only after its recovery
session has been established. Supabase Flutter restores its persisted session
when the client initializes; signing out clears that session.

## Run

```sh
flutter pub get
flutter run
flutter test
flutter analyze
```
