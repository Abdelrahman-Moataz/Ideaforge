-- Run once in Supabase Dashboard > SQL Editor.
-- Saves each AI coach question and answer per user, protected by row-level security.
create table if not exists public.coach_history (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  idea_id text not null default '',
  idea_name text not null default '',
  prompt text not null,
  answer text not null,
  created_at timestamptz not null default now()
);

create index if not exists coach_history_user_created_idx
  on public.coach_history (user_id, created_at desc);

alter table public.coach_history enable row level security;

drop policy if exists "coach_history_select_own" on public.coach_history;
drop policy if exists "coach_history_insert_own" on public.coach_history;
drop policy if exists "coach_history_update_own" on public.coach_history;
drop policy if exists "coach_history_delete_own" on public.coach_history;

create policy "coach_history_select_own" on public.coach_history
  for select to authenticated using (auth.uid() = user_id);
create policy "coach_history_insert_own" on public.coach_history
  for insert to authenticated with check (auth.uid() = user_id);
create policy "coach_history_update_own" on public.coach_history
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "coach_history_delete_own" on public.coach_history
  for delete to authenticated using (auth.uid() = user_id);
