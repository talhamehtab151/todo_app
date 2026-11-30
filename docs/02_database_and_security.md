# Phase 2–3: Database, Auth and Security

## 1. Objective

Create the `profiles` and `todos` tables with constraints, indexes and Row Level Security, keep them in version-controlled **migrations**, and connect Supabase Auth (sign up, login, password reset) to them.

## 2. Concepts

### What is a migration?
A migration is a SQL file that changes the database schema, for example "create table todos". The files live in `supabase/migrations/` and are applied **in filename order**, and each file runs only once per database. Because they're in Git, anyone can rebuild the exact same database (dev, test, production) from scratch. Never change the schema only by clicking in the dashboard. If you need a change, add a **new** migration file. Never edit one that has already been applied.

### Tables and relationships
```
auth.users (managed by Supabase Auth)
   │ 1
   ├──── 1  public.profiles   (id = auth.users.id)
   │
   └──── ∞  public.todos      (user_id → auth.users.id)
```
`on delete cascade` means that deleting a user automatically deletes their profile and todos, so no orphan rows are left behind.

### Constraints: the database protects itself
| Constraint | Example | Why |
|---|---|---|
| `not null` | `title text not null` | A todo must have a title |
| `check` | `char_length(btrim(title)) between 1 and 200` | No blank or huge titles, even from a buggy or malicious client |
| `check (... in (...))` | category / priority values | Only known values are stored |
| `default` | `is_completed default false`, `user_id default auth.uid()` | The client sends less, and the server fills in the trusted values |
| `references` | `user_id → auth.users` | Every todo belongs to a real user |

The app validates the same rules first (`TodoInput.validate()`), so users get a friendly message. The database is the **last line of defense**.

### Indexes
An index is like a book's index: Postgres finds rows without scanning the whole table. Every query filters by `user_id` (through RLS), so the indexes start with `user_id`:
- `(user_id, created_at desc)` for the default "newest first" list
- `(user_id, due_date)` for sorting by due date and for the dashboard
- `(user_id, is_completed)` for the pending/completed filters

### Row Level Security (RLS), explained
With RLS enabled, Postgres silently adds the policy's condition to **every** query:

```sql
-- The app sends:            select * from todos
-- Postgres actually runs:   select * from todos where (select auth.uid()) = user_id
```

`auth.uid()` reads the user id from the JWT the app sends. The client **cannot fake it**, because the JWT is signed by Supabase. That's why the app never filters by `user_id` itself, and never sends `user_id` on insert.

| Policy | Clause | Meaning |
|---|---|---|
| SELECT | `using (...)` | Which rows you can **see** |
| INSERT | `with check (...)` | Which rows you may **create** |
| UPDATE | `using` + `with check` | Which rows you can touch, and what they may become (you can't hand a todo to another user) |
| DELETE | `using (...)` | Which rows you can delete |

`(select auth.uid())` is wrapped in `select` so Postgres evaluates it **once per query** rather than once per row. That's a Supabase performance best practice.

**Grants vs RLS:** a `GRANT` decides whether a role may use the table at all, and RLS decides which **rows** it can use. We revoke everything from `anon` (logged-out visitors) and grant only what `authenticated` needs. On `profiles`, users may only `UPDATE` `full_name` and `avatar_url`, never `id` or `email`.

### Triggers
- `set_updated_at`: before every UPDATE, sets `updated_at = now()`. The client never has to remember.
- `handle_new_user`: after a row is inserted into `auth.users` (sign-up), it creates the matching `profiles` row using the `full_name` the app sent in the sign-up metadata. It's `security definer` (runs with the owner's rights, because the new user has no session yet), with `search_path = ''` (prevents search-path hijacking; every name is fully qualified).

### Realtime
`alter publication supabase_realtime add table public.todos` tells Postgres to stream changes on `todos`. Realtime checks the SELECT policy before delivering each change, so users only receive their own rows.

## 3. Files

| File | Purpose |
|---|---|
| `supabase/migrations/20261201000001_create_profiles.sql` | `set_updated_at()`, `profiles` table, RLS, grants, sign-up trigger |
| `supabase/migrations/20261201000002_create_todos.sql` | `todos` table, constraints, indexes, RLS, grants, Realtime |

## 4. Apply the migrations to your Supabase project

The Supabase CLI runs through `npx`, so nothing needs installing. Run these in `C:\dev\todo_app`.

> **Windows notes:** use `npx.cmd` (plain `npx` is blocked by PowerShell's script policy). Always pass `--remote` to `db push`, because without it the CLI targets a local Docker database.

```powershell
npx.cmd supabase login
```
A browser opens. Log in with the Supabase account that owns the **todo app** project.

```powershell
npx.cmd supabase link --project-ref yvclnmbgbbcqjwkefvin
```
It asks for the **database password** you saved when creating the project. If you lost it: Dashboard → Project Settings → Database → Reset database password.

```powershell
npx.cmd supabase db push --remote
```
It lists the two migrations. Answer `Y`.

Verify in the dashboard:
- **Table Editor**: `profiles` and `todos` exist, each with a 🔒 "RLS enabled" badge.
- **Authentication → Policies**: 3 policies on `profiles`, 4 on `todos`.
- **Database → Publications → supabase_realtime**: `todos` is listed.

Later schema changes follow the same pattern:

```powershell
npx.cmd supabase migration new add_something
```
Edit the new file in `supabase/migrations/`, then run `npx.cmd supabase db push --remote`.

## 5. Configure Auth in the dashboard

**Authentication → URL Configuration**
- **Site URL:** `http://localhost:3000` for now. When you publish a web version, use its real URL.
- **Redirect URLs:** add both:
  - `com.importantodo.todoapp://auth-callback` (opens the Android/iOS app from email links)
  - `http://localhost:*` (lets links open the app when it runs in Chrome during development)

**Authentication → Sign In / Providers → Email**
- **Confirm email: ON** (recommended). After sign-up the app shows "Check your email". The confirmation link opens the app and logs the user in.
- Turning it OFF logs users in right after sign-up, which is handy while developing.

> The built-in email service is rate-limited (a few emails per hour) and meant for testing. Before launch, set up custom SMTP under Project Settings → Authentication.

## 6. How the auth flows work

**Sign up:**
1. `RegisterScreen` → `AuthFormBloc` → `RegisterUserUseCase` → `AuthRepositoryImpl` → `supabase.auth.signUp(data: {full_name})`.
2. Supabase creates the `auth.users` row, the trigger creates the profile row, and a confirmation email is sent.
3. The user taps the link, the app opens via the deep link, and `supabase_flutter` reads the session from it.
4. `onAuthStateChange` emits *signedIn* → `AuthBloc` → `AuthGate` shows Home.

**Password reset:**
1. `ForgotPasswordScreen` → `resetPasswordForEmail(redirectTo: deep link)`.
2. The user taps the link in the email, the app opens, and Supabase emits *passwordRecovery*.
3. `AuthBloc` switches to `passwordRecovery` and `AuthGate` shows `UpdatePasswordScreen`.
4. `updateUser(password)` runs, Supabase emits *userUpdated*, and the user lands on Home.

**Persistent login:** `supabase_flutter` stores the session on the device and refreshes the token automatically. On restart, `Supabase.initialize` restores it, and the first auth event is *initialSession* with the user, so the app skips Login.

**Duplicate email:** with "Confirm email" ON, Supabase doesn't reveal whether an email exists. It returns a user with **no identities**. `AuthRepositoryImpl.register` detects that and shows "An account with this email already exists."

## 7. Testing RLS yourself (SQL Editor)

Open **SQL Editor** in the dashboard and run the following. It simulates a logged-in user without needing the app:

```sql
-- Pretend to be a user with a random id (no todos):
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-000000000001"}';
select count(*) from public.todos;  -- 0, even if other users have todos
rollback;
```

## 8. Common errors

| Error | Cause and fix |
|---|---|
| `new row violates row-level security policy` (42501) | You tried to insert/update a row for another user. Expected: that's RLS working. |
| Profile screen: "This item no longer exists" | Should not happen any more. Accounts made before the migration get a profile automatically on first load. |
| `supabase link` fails with "password authentication failed" | Wrong DB password. Reset it in Project Settings → Database. |
| `db push`: "failed to connect … 127.0.0.1:54322" | You forgot `--remote`, so it tried the local Docker stack. Run `npx.cmd supabase db push --remote`. |
| `npx.ps1 cannot be loaded because running scripts is disabled` | Use `npx.cmd` instead of `npx`. |
| Email link opens the browser instead of the app | The redirect URL is missing in Auth → URL Configuration, or the app isn't installed on that phone. |
| "Email rate limit exceeded" | The built-in mailer limit. Wait, or set up custom SMTP. |
| Realtime not updating | Make sure `todos` is in the `supabase_realtime` publication (Database → Publications). |
