# IdeaForge (Flutter)

> **Flutter version (Android + web)**
> - Web app: https://abdelrahman-moataz.github.io/Ideaforge/
> - Android APK (debug-signed, for testing): https://github.com/Abdelrahman-Moataz/Ideaforge/releases/download/latest-apk/ideaforge.apk
> - Code: [`flutter_app/`](flutter_app) on branch `flutter`

Flutter port of the Kotlin/Compose Android app in `../app`. One codebase for Android and web. The original Android code is untouched on `main`.

## Screens

| Sign in | Home | Create | Idea detail | AI Assistant | Profile |
| :---: | :---: | :---: | :---: | :---: | :---: |
| <img src="docs/auth.png" width="150"> | <img src="docs/home.png" width="150"> | <img src="docs/create.png" width="150"> | <img src="docs/detail.png" width="150"> | <img src="docs/assistant.png" width="150"> | <img src="docs/profile.png" width="150"> |

Screenshots use sample ideas.

## What is ported

- Sign in and create account (email and password), same rules as the Android app.
- Home with hero card, idea list and roadmap progress bars.
- Create idea (name, problem, target customer, solution, category, notes) with the six starter roadmap tasks.
- Idea detail with a checkbox roadmap, progress, notes and delete.
- AI Assistant with quick prompts, calling the `idea-coach` Supabase Edge Function.
- Profile with totals. Added: log out, and "Continue without an account".
- Ideas are stored on the device first (browser storage on web). When signed in they sync to the Supabase `ideas` table (`../supabase/schema.sql`). Sync never deletes anything.

## Run

```bash
cd flutter_app
flutter pub get
flutter run -d chrome                       # local-only mode, no Supabase
flutter run -d chrome \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<your publishable key>   # sign-in, sync, AI coach
flutter build web --release --dart-define=SUPABASE_PUBLISHABLE_KEY=<key>
flutter build apk --release --dart-define=SUPABASE_PUBLISHABLE_KEY=<key>
```

`SUPABASE_URL` defaults to this project's URL and can be overridden the same way. Use only the publishable key, never a service_role key.

## Not done yet

- The Android APK was not built or run (no Android SDK in the build environment). The Android project is generated and the code is shared with web.
- Cloud sign-in, sync and the AI coach need the publishable key and a deployed `idea-coach` function. Until the key is set, the app runs in local-only mode.

## Android APK

The current APK is built by hand and published at https://github.com/Abdelrahman-Moataz/Ideaforge/releases/tag/latest-apk . A GitHub Actions template for automatic builds is in `flutter_app/ci/flutter-apk.yml.txt`; copy it to `.github/workflows/flutter-apk.yml` to enable it (it needs the repository secret `SUPABASE_PUBLISHABLE_KEY`). The APK is signed with the debug key, so it is for testing, not the Play Store.

## AI history in your account (one-time setup)

The AI Assistant saves every question and answer. On the device it works right away. To also save it to your Supabase account, open the Supabase dashboard, go to SQL Editor, paste the contents of `supabase/coach_history.sql` and run it once. It creates the `coach_history` table with row-level security, so each user only sees their own rows.
