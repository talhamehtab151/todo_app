-- =============================================================================
-- Migration: todos
-- Each todo belongs to exactly one user. RLS guarantees users only ever touch
-- their own rows, whatever the client sends.
-- =============================================================================

create table public.todos (
  id            uuid primary key default gen_random_uuid(),
  -- default auth.uid(): the database fills in the owner from the JWT, so the
  -- client never has to (and RLS still verifies it).
  user_id       uuid not null default auth.uid()
                references auth.users (id) on delete cascade,
  title         text not null
                check (char_length(btrim(title)) between 1 and 200),
  description   text
                check (description is null or char_length(description) <= 2000),
  -- Predefined categories for v1. To support custom categories later, replace
  -- this check with a foreign key to a categories table in a new migration.
  category      text not null default 'personal'
                check (category in ('personal', 'work', 'shopping', 'study', 'health', 'other')),
  priority      text not null default 'medium'
                check (priority in ('low', 'medium', 'high')),
  is_completed  boolean not null default false,
  due_date      timestamptz,
  -- false = only a due *date* was picked (no specific time).
  has_due_time  boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  constraint todos_due_time_requires_date
    check (has_due_time = false or due_date is not null)
);

comment on table public.todos is 'Tasks owned by individual users.';

-- Indexes that match the app's queries (always filtered by user_id first).
create index todos_user_created_idx   on public.todos (user_id, created_at desc);
create index todos_user_due_date_idx  on public.todos (user_id, due_date);
create index todos_user_completed_idx on public.todos (user_id, is_completed);

create trigger todos_set_updated_at
  before update on public.todos
  for each row execute function public.set_updated_at();

-- -----------------------------------------------------------------------------
-- Row Level Security
-- (select auth.uid()) is evaluated once per query instead of once per row.
-- -----------------------------------------------------------------------------
alter table public.todos enable row level security;

create policy "Users can view their own todos"
  on public.todos for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can create their own todos"
  on public.todos for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update their own todos"
  on public.todos for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can delete their own todos"
  on public.todos for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- Table privileges: only logged-in users may use the table at all; RLS then
-- limits them to their own rows. Anonymous visitors get nothing.
revoke all on public.todos from anon;
grant select, insert, update, delete on public.todos to authenticated;

-- -----------------------------------------------------------------------------
-- Realtime: broadcast row changes so the app updates without manual refresh.
-- Realtime applies the SELECT policy above, so users only receive their rows.
-- -----------------------------------------------------------------------------
alter publication supabase_realtime add table public.todos;
