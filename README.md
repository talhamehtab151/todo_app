# Todo App

A production-style task manager built with **Flutter**, **Supabase** and **BLoC**, using feature-first **Clean Architecture**.

## Features
- Email/password sign up, login, logout, persistent session, password reset (deep link), change password
- Create, edit, complete and delete tasks with category, priority, due date and optional time
- Search (title + description), filter (category, priority, status), sort (newest, oldest, due date)
- Dashboard: total, completed, pending, overdue, completion %, today's and upcoming tasks
- Categories overview, profile (edit name), settings (light/dark/system theme)
- Realtime sync across devices, with Row Level Security so users only ever see their own data
- Responsive (phone bottom bar, tablet/desktop side rail), Material 3

## Quick start
1. Create the config file, then fill in your Supabase URL and **publishable** key:
   ```powershell
   Copy-Item config\dev.example.json config\dev.json
   ```
2. Apply the database migrations (see [docs/02](docs/02_database_and_security.md)):
   ```powershell
   npx.cmd supabase login
   ```
   ```powershell
   npx.cmd supabase link --project-ref YOUR_PROJECT_REF
   ```
   ```powershell
   npx.cmd supabase db push --remote
   ```
3. Run the app:
   ```powershell
   flutter run --dart-define-from-file=config/dev.json
   ```
4. Run the tests:
   ```powershell
   flutter test
   ```

## Documentation
| Guide | Topic |
|---|---|
| [01 Project setup](docs/01_project_setup.md) | Architecture overview, Supabase setup, config |
| [02 Database & security](docs/02_database_and_security.md) | Migrations, RLS, triggers, auth flows |
| [03 App architecture](docs/03_app_architecture.md) | Layers, data flow, BLoCs, realtime, navigation |
| [04 Testing & release](docs/04_testing_and_release.md) | Tests, security checklist, Android release |
