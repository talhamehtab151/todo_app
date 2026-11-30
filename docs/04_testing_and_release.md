# Phase 8: Testing and Release

## 1. Tests

| Type | Folder | Runs against | Command |
|---|---|---|---|
| Unit + BLoC + widget | `test/` | Mocks only (offline, fast) | `flutter test` |
| Backend integration | `test_integration/` | A **separate test** Supabase project | see below |

### What's covered (`test/`, 97 tests)
- **Entities:** `TodoEntity` overdue/today/upcoming rules, `copyWith`, `TodoInput` validation, `TodoStatistics`.
- **Models:** `TodoModel` and `ProfileModel` JSON mapping, UTC to local conversion, JSON round trip, `user_id` never sent.
- **Use cases:** create/update validation, search, filter and sort, plus the delegating ones.
- **Repositories:** Supabase exceptions mapped to the right `Failure`, raw errors never exposed, duplicate-email detection, auth stream mapping.
- **BLoCs:** initial state, loading, success, empty, failure, task creation success and failure, deletion (with rollback), completion (with rollback), realtime reload, search/filter, auth session changes, login/register forms.
- **Widgets:** the whole logged-in UI (dashboard, tasks, categories, profile, details, create form) rendered at phone and desktop sizes, so overflows and missing providers fail the build.

```powershell
flutter test
```

```powershell
flutter test --coverage
```

### Backend integration tests (real Supabase + RLS)
These prove the security rules work on a real database: user B can't read, update, delete or forge user A's todos, and anonymous users get nothing.

> ⚠️ **Never point these at your production project.** Create a dedicated test project.

1. Create a new Supabase project, e.g. `todo-app-test`.
2. Push the migrations to it. Link to the **test** project first, and relink to the main project afterwards:
   ```powershell
   npx.cmd supabase link --project-ref YOUR_TEST_PROJECT_REF
   ```
   ```powershell
   npx.cmd supabase db push --remote
   ```
3. In the test project: **Authentication → Users → Add user**. Create two users and tick **Auto Confirm User**.
4. Create the config file:
   ```powershell
   Copy-Item config\test.example.json config\test.json
   ```
   Fill in the test URL, publishable key and the two users. The file is git-ignored.
5. Run:
   ```powershell
   flutter test test_integration --dart-define-from-file=config/test.json
   ```

Without `config/test.json` the 13 integration tests are **skipped**, so plain `flutter test` stays offline.

## 2. Security review checklist

- [x] RLS enabled on `profiles` and `todos`. Every policy uses `auth.uid()`.
- [x] `anon` has no table privileges. `authenticated` only gets what it needs.
- [x] Users can't change `profiles.id` or `email` (column-level grant).
- [x] `user_id` is set by the database (`default auth.uid()`) and checked by `with check`.
- [x] Database `CHECK` constraints mirror the app's validation.
- [x] `security definer` function has `search_path = ''` and no public `EXECUTE`.
- [x] Only the **publishable** key is in the app. `Env.validate()` refuses `sb_secret_` keys.
- [x] `config/*.json`, `android/key.properties` and keystores are git-ignored.
- [x] Raw backend errors are logged, never shown to users.
- [x] On logout, the realtime channel is closed and in-memory todos are discarded.
- [ ] Before launch: custom SMTP for auth emails, and **Leaked password protection** + minimum password length in Auth settings.
- [ ] Before launch: in the dashboard, open **Advisors → Security** and **Advisors → Performance** and fix anything flagged.

## 3. Performance notes

- Indexes match every query (`user_id` first).
- Explicit column lists instead of `select *`.
- RLS uses `(select auth.uid())`, evaluated once per query.
- Realtime events are debounced (400 ms) to avoid reload storms.
- Search, filter, sort and stats run in memory, so typing needs no network.
- Widgets use `context.select` so they rebuild only when their slice changes.
- If a user ever has thousands of todos, add pagination with `.range(from, to)` in `TodoRemoteDataSource.fetchTodos`.

## 4. Android release

### 4.1 App identity (already set)
- Package / application ID: `com.importantodo.todo_app`. **This can never change after publishing.**
- App name: "Todo App" (`android/app/src/main/AndroidManifest.xml`).
- Version: `version: 1.0.0+1` in `pubspec.yaml` (`name+buildNumber`). Increase the number after `+` for every Play upload.

### 4.2 Create your upload key (once)
`keytool` ships with Android Studio's Java. Run this in a terminal:
```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\upload-keystore.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
It asks for a password and your name. **Back up the `.jks` file and its password.** If you lose them, you can't update the app (unless you use Play App Signing, which is recommended: Google keeps the real signing key).

### 4.3 Tell Gradle about it
Create `android/key.properties` (git-ignored, never commit it):
```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=C:/Users/YOUR_WINDOWS_USER/upload-keystore.jks
```
`android/app/build.gradle.kts` already reads this file. Without it, release builds fall back to debug signing (fine for local testing, rejected by Play).

### 4.4 Production config
Release builds should point to your production Supabase project:
```powershell
Copy-Item config\dev.example.json config\prod.json
```
Fill it in with the production project's URL and publishable key.

### 4.5 Build
App Bundle (for Google Play):
```powershell
flutter build appbundle --release --dart-define-from-file=config/prod.json --obfuscate --split-debug-info=build/symbols
```
Output: `build/app/outputs/bundle/release/app-release.aab`

APK (to install directly on a phone):
```powershell
flutter build apk --release --dart-define-from-file=config/prod.json
```
Output: `build/app/outputs/flutter-apk/app-release.apk`

Keep `build/symbols` from each release: you need it to read crash stack traces from obfuscated builds.

### 4.6 Before uploading to Play
- Replace the default launcher icon (e.g. with the `flutter_launcher_icons` package, or Android Studio's Image Asset tool).
- Write a privacy policy: the app stores the user's email, name and tasks in Supabase. Play requires a policy URL and a Data Safety form.
- Add **account deletion**: Play requires apps with sign-up to offer it. Recommended next feature: a Supabase Edge Function that deletes the `auth.users` row; cascades remove the profile and todos.
- Test the release APK on a real device: sign up, confirm email (deep link), create/edit/delete, logout, reset password.

## 5. iOS (when you have a Mac)
The architecture and deep link (`CFBundleURLTypes` in `ios/Runner/Info.plist`) are ready. On a Mac: open `ios/Runner.xcworkspace`, set your Team and Bundle ID (`com.importantodo.todoApp`), then build:
```powershell
flutter build ipa --dart-define-from-file=config/prod.json
```
