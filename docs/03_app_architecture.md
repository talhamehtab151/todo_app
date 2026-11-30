# Phase 4–7: App Architecture Walkthrough

How the code is organized, why, and how data flows through it.

## 1. Folder map

```
lib/
├── main.dart                  Start: init dependencies, runApp
├── injection_container.dart   GetIt: builds and wires every object
├── app/
│   ├── app.dart               MaterialApp + app-wide BLoCs (AuthBloc, ThemeCubit)
│   ├── auth_gate.dart         Splash / Login / Reset / Home based on session
│   └── home_shell.dart        Bottom bar (phone) or side rail (tablet/desktop)
├── core/                      Shared by all features, knows no feature
│   ├── constants/             Env (keys), AppConstants (deep link)
│   ├── errors/                Failure types + ErrorMapper (exceptions → Failure)
│   ├── extensions/            DateTime and BuildContext helpers
│   ├── services/              PreferencesService, SupabaseConnectionChecker
│   ├── theme/                 AppTheme (M3 light/dark), ThemeCubit
│   ├── usecases/              UseCase interface, NoParams
│   ├── utils/                 Result<T>, Validators
│   └── widgets/               AppTextField, LoadingButton, state views, dialogs
└── features/
    ├── auth/      Sign up, login, logout, reset/update password, session
    ├── todos/     CRUD, filters, search, sort, dashboard stats, realtime
    └── profile/   Profile data, Profile and Settings screens
```

Each feature has `data/`, `domain/` and `presentation/`. `app/` holds the app-level wiring (navigation and the auth redirect) that connects features together.

## 2. The three layers, using "complete a task" as the example

```
TodoTile (checkbox tapped)
  │  context.read<TodoBloc>().add(CompleteTodoRequested(todo, isCompleted: true))
  ▼
TodoBloc                           presentation: decides what the UI shows
  │  1. emits the list with the todo checked (optimistic update)
  │  2. await completeTodo(CompleteTodoParams(...))
  ▼
CompleteTodoUseCase                domain: the business operation
  │  repository.setCompleted(id, isCompleted: true)
  ▼
TodoRepository (abstract)          domain: the contract
  ▲ implemented by
TodoRepositoryImpl                 data: turns exceptions into Failures
  │  ErrorMapper.guard(() => remote.updateTodo(id, {'is_completed': true}))
  ▼
TodoRemoteDataSourceImpl           data: the only class that calls Supabase
  │  supabase.from('todos').update(...).eq('id', id).select().single()
  ▼
Supabase → PostgREST → Postgres (RLS checks ownership) → updated row as JSON
  ▲
TodoModel.fromJson → TodoEntity → Ok(todo) → TodoBloc keeps the saved version
                                  Err(failure) → TodoBloc reverts + snackbar
```

**Why so many layers for one checkbox?** Each layer can be tested and changed on its own. The BLoC test uses a fake use case (no network). The repository test uses a fake data source. Swapping Supabase for another backend would only touch `data/`.

## 3. Error handling: `Result` and `Failure`

- Data sources **throw** whatever Supabase throws.
- Repositories **catch** everything with `ErrorMapper.guard(...)` and return `Result<T>`:
  - `Ok(value)`, or
  - `Err(failure)`, where `failure` is one of `AuthFailure`, `NetworkFailure`, `ServerFailure`, `NotFoundFailure`, `PermissionFailure`, `ValidationFailure` or `UnexpectedFailure`, each with a **user-safe message**.
- `ErrorMapper` is the single place that knows Supabase error codes (`invalid_credentials`, `42501`, `23514`, `PGRST116`...). Raw errors are logged with `dart:developer` for debugging, never shown to users.
- `Result` is a `sealed` class, so `switch`/`fold` forces you to handle both cases at compile time.

## 4. BLoCs

| BLoC | Lives | Responsibility |
|---|---|---|
| `AuthBloc` | Whole app | Session status: unknown, authenticated, unauthenticated or passwordRecovery. Listens to Supabase's `onAuthStateChange`. |
| `AuthFormBloc` | One per auth screen | Submitting login, register, forgot-password and new-password forms (loading, error and success states). |
| `TodoBloc` | While logged in | The todo list, filter/search/sort, optimistic complete/delete, realtime sync, snackbar notices. |
| `TodoFormBloc` | One per create/edit screen | Saving the form. On success the screen sends `TodoSaved` to `TodoBloc`. |
| `ProfileBloc` | While logged in | Loading and renaming the profile. |
| `ThemeCubit` | Whole app | Light/dark/system theme, saved with `shared_preferences`. |

**States:** every list/form state has a `status` enum (`initial`, `loading`/`submitting`, `success`, `failure`). "Empty" is `success` with no items (`TodoState.isEmpty`), so screens show the matching loading, empty, error or content view.

**One-off messages** (snackbars) use a `notice` with an increasing `id`. Showing "Task deleted" twice is still two distinct states, so `BlocListener` fires both times.

### Optimistic updates
Delete and complete update the UI **immediately**, then call the server. If the server fails, the BLoC restores the previous list and shows an error. The app feels instant while staying correct.

### Search, filter and sort
`TodoState.todos` holds every todo, and `visibleTodos` is the result of `FilterTodosUseCase(todos, filter)`. Searching (`SearchTodosUseCase`) runs in memory: a user's own list is small, so results are instant and need no extra requests. Both are plain, synchronous classes, which makes them trivial to unit test.

## 5. Realtime: no manual refresh

1. On `LoadTodosRequested`, `TodoBloc` subscribes to `WatchTodoChangesUseCase()`.
2. `TodoRemoteDataSourceImpl.watchChanges()` opens a Supabase Realtime channel for `postgres_changes` on `todos`.
3. Any insert, update or delete (from this phone, another phone, or the dashboard) emits an event.
4. `TodoBloc` waits 400 ms (debounce, to batch bursts), then silently reloads the list.
5. **Cleanup:** on logout, `TodoBloc.close()` cancels the subscription, and the stream's `onCancel` calls `supabase.removeChannel(...)`. No leaked WebSockets, and no data from the previous user.

We reload instead of patching the list from the event payload because it's simpler, always correct (RLS applies to the reload), and cheap for a personal todo list.

## 6. Navigation and the auth redirect

```
MaterialApp
 └─ AuthGate (BlocConsumer<AuthBloc>)
     ├─ unknown          → SplashScreen
     ├─ unauthenticated  → LoginScreen ──push──▶ Register / ForgotPassword
     ├─ passwordRecovery → UpdatePasswordScreen
     └─ authenticated    → _AuthenticatedScope (key = user id)
                            ├─ provides TodoBloc + ProfileBloc
                            └─ nested Navigator
                                └─ HomeShell: Home | Tasks | Categories | Profile
                                    └─push──▶ Create / Edit / Details / Category / Settings
```

- **Redirects:** no route guards needed. `AuthGate` simply shows the right screen for the current session.
- **Nested Navigator:** screens pushed from Home stay *inside* `_AuthenticatedScope`, so they can read `TodoBloc`. `NavigatorPopHandler` sends the Android back button to that navigator.
- **`key: user.id`:** if a different user logs in, Flutter builds a brand-new scope, so no state leaks between accounts.

No routing package is used. Flutter's `Navigator` covers this app's needs.

## 7. Dependency injection (GetIt)

`injection_container.dart` registers everything in dependency order:

```
SupabaseClient, SharedPreferences       (external)
  → data sources → repositories          (lazy singletons: stateless)
  → use cases                            (lazy singletons: stateless)
  → BLoCs                                (factories: a fresh instance each time)
```

Widgets get BLoCs through `BlocProvider(create: (_) => sl<TodoFormBloc>())`. Nothing is constructed inside widgets, and tests can register fakes in `sl`.

## 8. UI

- **Material 3** with one seed colour (`AppTheme`), light and dark, chosen in Settings and remembered.
- **Reusable widgets:** `AppTextField`, `PasswordField`, `LoadingButton`, `LoadingView`, `EmptyStateView`, `ErrorView`, `showConfirmDialog`, `TodoTile`, `TodoForm` (shared by Create and Edit), `StatCard`, `TagChip`.
- **Responsive:** `ResponsiveCenter` caps content width on large screens. `HomeShell` switches to a `NavigationRail` at ≥ 840 px, and the dashboard grid shows 4 columns at ≥ 600 px.
- **Feedback:** loaders, empty states, error views with retry, confirmation before delete and logout, snackbars for results, swipe-to-delete, pull-to-refresh.
- **Animations:** animated numbers on stat cards, an animated completion ring, cross-fades between auth states, strike-through on completion.
- **Dates** are formatted with Flutter's built-in `MaterialLocalizations` (no `intl` package needed).

## 9. Packages (and why)

| Package | Why it's needed |
|---|---|
| `supabase_flutter` | Backend client: Auth, database, Realtime, session storage, deep-link handling |
| `flutter_bloc` / `equatable` | State management and value equality |
| `get_it` | Dependency injection |
| `shared_preferences` | Remembering the theme choice on the device |
| `bloc_test` / `mocktail` *(dev)* | BLoC tests and mocks |

## 10. Extending later

- **Custom categories:** add a `categories` table (with RLS) in a new migration, replace the `check` on `todos.category` with a foreign key, and turn the `TodoCategory` enum into an entity.
- **Reminders/notifications:** add a `remind_at` column, and use `flutter_local_notifications` for on-device reminders.
- **Attachments:** Supabase Storage with a bucket policy per `auth.uid()`.
- **Sharing/collaboration:** a `todo_members` table, with RLS policies changed to "owner **or** member".
- **Offline:** a local database (e.g. Drift) as a cache in the data layer. The domain and presentation layers stay unchanged.
