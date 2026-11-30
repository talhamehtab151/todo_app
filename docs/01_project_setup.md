# Phase 1 — Project Setup

> **Note:** this guide describes the project as it was at the end of Phase 1. Since then, `lib/app.dart` has moved to `lib/app/app.dart`, the app opens on Splash → Login/Home, and the connection check screen lives under **Settings → Backend connection**.

## 1. Objective

Create the Flutter project, install the packages we need, set up the feature-first Clean Architecture folders, connect the app to a Supabase project **without hardcoding keys**, and prove the connection works with a small check screen.

No authentication or todos yet. This phase is only the foundation.

---

## 2. Concepts

### 2.1 The architecture in one picture

```
┌──────────────── Flutter app ─────────────────────────────────────────┐
│                                                                      │
│  PRESENTATION   Screens / Widgets  ──events──▶  BLoC  ──states──▶ UI │
│                                                  │                   │
│  DOMAIN         Use cases  ◀─────────────────────┘                   │
│  (pure Dart)    Entities, Repository *contracts* (abstract classes)  │
│                      ▲                                               │
│  DATA           Repository *implementations* ──▶ Remote data sources │
│                 Models (JSON ⇄ Entity)                     │         │
└────────────────────────────────────────────────────────────│─────────┘
                                                             │ HTTPS / WebSocket
                                          ┌──────────────────▼────────────┐
                                          │ Supabase                      │
                                          │  Auth (GoTrue)   → JWT tokens │
                                          │  REST (PostgREST)→ tables     │
                                          │  Realtime        → live rows  │
                                          │  PostgreSQL + RLS policies    │
                                          └───────────────────────────────┘
```

**The dependency rule:** arrows point *inward*. Presentation knows Domain. Data knows Domain. **Domain knows nobody**: no Flutter, no Supabase imports. That's why you could swap Supabase for Firebase later by rewriting only the Data layer.

A typical request in Phase 4+ ("load my todos"):

1. `TodoListScreen` adds `LoadTodosRequested` to `TodoBloc`.
2. `TodoBloc` calls `GetTodosUseCase()`.
3. The use case calls `TodoRepository.getTodos()`, the abstract contract in Domain.
4. GetIt supplied `TodoRepositoryImpl` (Data), which calls `TodoRemoteDataSource`.
5. The data source calls `supabase.from('todos').select()`. This is the **only** place Supabase is touched.
6. JSON → `TodoModel` → `TodoEntity` goes back up, and the BLoC emits `TodosLoaded`, so the UI rebuilds.

### 2.2 How Flutter talks to Supabase

Supabase is a set of open-source services in front of a PostgreSQL database. The `supabase_flutter` package is a client for all of them:

| You write in Dart | What actually happens |
|---|---|
| `supabase.auth.signInWithPassword(...)` | HTTPS call to **GoTrue** (`/auth/v1`). It returns a **JWT access token** and a refresh token, which the package saves on the device. |
| `supabase.from('todos').select()` | HTTPS call to **PostgREST** (`/rest/v1/todos`), which turns it into SQL: `SELECT * FROM todos`. |
| `supabase.channel(...).onPostgresChanges(...)` | A **WebSocket** to Realtime, which pushes row changes as they happen. |

Every request carries two headers:
- `apikey: <publishable key>`, which says "this request comes from *this project's* app".
- `Authorization: Bearer <user JWT>`, which says "and it's *this logged-in user*". Before login, the publishable key is used instead.

### 2.3 PostgreSQL, Auth and RLS: who does what

- **PostgreSQL** is the actual database: tables, columns, constraints and indexes. Our `profiles` and `todos` tables live here (Phase 2/3).
- **Supabase Auth** stores users in a special `auth.users` table and issues JWTs. Inside the database, the function `auth.uid()` returns the id of the user who sent the current request, read from their JWT.
- **Row Level Security (RLS)** is a PostgreSQL feature: a rule on each table, checked **on every row, for every query**. Example (Phase 3):

  ```sql
  create policy "Users read own todos" on todos
    for select using (user_id = auth.uid());
  ```

  Even if a hacked app sends `select * from todos`, Postgres only returns that user's rows.

**Why the publishable key is safe in the app but the secret key is not:** the publishable key has no special power, and RLS still applies to it. The **secret / service_role key bypasses RLS** completely: anyone holding it can read and delete everything. It belongs only on servers, never in Flutter code.

### 2.4 Why these packages

| Package | Why |
|---|---|
| `supabase_flutter` | Official Supabase client. It also saves the login session on the device (persistent login comes for free). |
| `flutter_bloc` | BLoC state management: events in, states out, which is easy to test. |
| `equatable` | Lets `==` compare objects by value, so BLoC knows when state really changed. |
| `get_it` | Service locator for dependency injection: objects are built in one place, not inside widgets. |
| `bloc_test` *(dev)* | Lets you write "given these events, expect these states" tests for BLoCs. |
| `mocktail` *(dev)* | Fake versions of classes for tests (no real network). |

We did **not** add `flutter_dotenv`. Flutter's built-in `--dart-define-from-file` does the same job with no extra package.

---

## 3. Files created

| Path | Purpose |
|---|---|
| `lib/app.dart` | Root `MaterialApp`, light and dark themes. |
| `lib/injection_container.dart` | GetIt setup: initializes Supabase and registers services. |
| `lib/core/constants/env.dart` | Reads `SUPABASE_URL` / `SUPABASE_PUBLISHABLE_KEY` at compile time and validates them. |
| `lib/core/theme/app_theme.dart` | Material 3 theme from one seed colour. |
| `lib/core/services/supabase_connection_checker.dart` | Phase 1 only: tests that Supabase is reachable. |
| `lib/core/widgets/connection_check_screen.dart` | Phase 1 only: shows the result. |
| `config/dev.example.json` | Template for your local config (committed). |
| `config/dev.json` | **You create this.** Your real values (git-ignored). |
| `.vscode/launch.json` | Lets F5 pass the config file automatically. |
| `supabase/config.jsonc` | Supabase CLI project file (from `supabase init`). |
| `supabase/migrations/` | Where SQL migration files go, starting in Phase 2. |
| `test/core/services/supabase_connection_checker_test.dart` | Unit tests. |
| `test/core/widgets/connection_check_screen_test.dart` | Widget tests. |
| `lib/features/{auth,todos,profile}/{data,domain,presentation}/...` | Empty Clean Architecture folders (`.gitkeep` keeps them in git). |

## 4. Files updated

| Path | Change |
|---|---|
| `lib/main.dart` | Replaced the counter demo: init dependencies, then `runApp`. |
| `pubspec.yaml` | Added the packages above. |
| `.gitignore` | Ignores `config/*.json` (except the example) and Supabase CLI temp folders. |
| `android/app/src/main/AndroidManifest.xml` | Added the `INTERNET` permission and app label "Todo App". |
| `test/widget_test.dart` | Removed (it tested the old counter demo). |

## 5. Complete code

All code is in the files above. Read them in this order: `main.dart` → `injection_container.dart` → `env.dart` → `supabase_connection_checker.dart` → `connection_check_screen.dart`.

## 6. Code explanation

**Startup sequence (`main.dart` → `injection_container.dart`)**

1. `WidgetsFlutterBinding.ensureInitialized()`: Supabase uses device storage (a plugin) *before* `runApp`, and plugins need the binding first.
2. `Env.validate()`: if you forgot the config file, you get a clear message instead of a mysterious network error. It also refuses an `sb_secret_...` key.
3. `Supabase.initialize(url:, publishableKey:)`: creates the client once and restores any saved session. (In `supabase_flutter` 2.18 `publishableKey` replaced the older `anonKey`.)
4. `sl.registerLazySingleton<SupabaseClient>(...)`: from now on, any data source can get the client with `sl<SupabaseClient>()`, and tests can replace it with a mock.

**`String.fromEnvironment`**: values from `--dart-define-from-file` are compiled *into* the app. That's fine for the URL and publishable key (public anyway), and exactly why the secret key must never go there.

**`SupabaseConnectionChecker`**: it asks for a table that doesn't exist (`_connection_probe`) and reads Supabase's answer:

| Supabase replies | Meaning | Shown as |
|---|---|---|
| `PGRST205` "table not found" | Request reached PostgREST, key accepted | ✅ Connected |
| `401` "Invalid API key" | Wrong / mistyped key | ❌ Rejected key |
| No reply / DNS failure / timeout | Wrong URL or no internet | ❌ Can't reach |
| Anything else | Unexpected | ❌ Friendly message, no raw SQL details |

The checker takes the request as a function (`probe`), so tests can pass a fake and never touch the network. This is the same dependency-injection idea we'll use everywhere.

**`ConnectionCheckScreen`**: it gets the checker from GetIt; it never calls Supabase directly.

---

## 7. Commands

These were already run for you:

```powershell
flutter create --org com.importantodo --project-name todo_app --platforms android,ios,web .
git init -b main
flutter pub add supabase_flutter flutter_bloc equatable get_it
flutter pub add --dev bloc_test mocktail
npx supabase init
```

These are yours to run:

```powershell
flutter doctor --android-licenses
```

```powershell
Copy-Item config\dev.example.json config\dev.json
```

```powershell
flutter run --dart-define-from-file=config/dev.json
```

### Create the Supabase project (dashboard)

1. Go to <https://supabase.com/dashboard> → **New project**.
2. Organization: yours. Name: `todo-app`.
3. **Database password**: click *Generate*, then **save it in a password manager**. You need it in Phase 3 for `supabase link`.
4. Region: the one closest to your users (for example `ap-south-1` Mumbai or `eu-central-1` Frankfurt).
5. Create, then wait about 2 minutes while it provisions.
6. **Project Settings → API Keys**: copy the **Publishable key** (`sb_publishable_...`). ❌ Do *not* copy the Secret key.
7. **Project Settings → Data API** (or the Connect button): copy the **Project URL** (`https://<ref>.supabase.co`).
8. Paste both into `config/dev.json`.

> Free plan: max **2 active projects**. You already have one active ("Greto App"), so this one makes two. Free projects pause after about a week without activity; restore them from the dashboard.

## 8. Testing

```powershell
flutter analyze
```

```powershell
flutter test
```

Expected: `No issues found!` and `All tests passed!` (8 tests).

Then run the app with your real config (step 7). Try breaking it on purpose:
- Change one character of the key → you should see **"Supabase rejected the key"**.
- Change the URL to `https://nope.supabase.co` → **"Could not reach Supabase"**.
- Run without `--dart-define-from-file` → the app stops with a **"Missing configuration"** error in the console.

## 9. Expected result

A screen titled **Backend connection** with a cloud icon ✅ **"Connected to Supabase. The server answered and accepted your key."** and a *Check again* button. In dark mode the colours follow your system setting.

## 10. Common errors

| Problem | Fix |
|---|---|
| `Missing configuration: SUPABASE_URL...` | You ran without `--dart-define-from-file=config/dev.json`, or `config/dev.json` doesn't exist. In VS Code use the "todo_app (dev)" launch config. Changing `dev.json` requires a full restart, not hot reload. |
| "Supabase rejected the key" | Wrong key, extra spaces/quotes, or a key from another project. Re-copy the **publishable** key. |
| "Could not reach Supabase" | Typo in the URL, project paused (restore in the dashboard), or no internet on the emulator. |
| `SUPABASE_PUBLISHABLE_KEY contains a secret key` | You pasted `sb_secret_...`. Use the publishable key. If a secret key was ever committed, rotate it in the dashboard. |
| Release APK can't connect, debug can | Missing `INTERNET` permission in the main manifest. It's already added. |
| `Some Android licenses not accepted` | `flutter doctor --android-licenses`, then answer `y`. |
| `Flutter failed to delete a directory ... ephemeral` | Project inside OneDrive. OneDrive locks generated folders. That's why the project lives in `C:\dev\todo_app`. Keep Flutter projects outside synced folders, and use Git/GitHub for backup. |
| `npx supabase` asks to install | Normal on the first run. It downloads the CLI temporarily. |

---

**Next: Phase 2 (Authentication)** — `profiles` table migration, Supabase Auth sign up / login / logout / password reset, `AuthBloc`, Splash screen with redirect, and tests.
