create table if not exists public.shared_events (
  id uuid primary key default gen_random_uuid(),
  event_name text not null check (char_length(event_name) between 1 and 80),
  created_by uuid not null references auth.users(id) on delete cascade,
  creator_name text not null,
  created_at timestamptz not null default now()
);

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on table public.shared_events to authenticated;

create table if not exists public.event_budgets (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.shared_events(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  user_name text not null,
  amount numeric(12,2) not null check (amount > 0),
  note text not null default '' check (char_length(note) <= 100),
  updated_at timestamptz not null default now(),
  unique(event_id, user_id)
);

alter table public.shared_events enable row level security;
alter table public.event_budgets enable row level security;

drop policy if exists "Authenticated users can view shared events" on public.shared_events;
create policy "Authenticated users can view shared events"
on public.shared_events for select to authenticated using (true);

drop policy if exists "Authenticated users can create shared events" on public.shared_events;
create policy "Authenticated users can create shared events"
on public.shared_events for insert to authenticated
with check (auth.uid() = created_by);

drop policy if exists "Creators can rename shared events" on public.shared_events;
create policy "Creators can rename shared events"
on public.shared_events for update to authenticated
using (auth.uid() = created_by)
with check (auth.uid() = created_by);

drop policy if exists "Creators can delete shared events" on public.shared_events;
create policy "Creators can delete shared events"
on public.shared_events for delete to authenticated
using (auth.uid() = created_by);

drop policy if exists "Authenticated users can view event budgets" on public.event_budgets;
create policy "Authenticated users can view event budgets"
on public.event_budgets for select to authenticated using (true);

drop policy if exists "Users can add their own event budgets" on public.event_budgets;
create policy "Users can add their own event budgets"
on public.event_budgets for insert to authenticated
with check (auth.uid() = user_id);

drop policy if exists "Users can update their own event budgets" on public.event_budgets;
create policy "Users can update their own event budgets"
on public.event_budgets for update to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create or replace function public.set_event_budget_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists event_budgets_set_updated_at on public.event_budgets;
create trigger event_budgets_set_updated_at
before update on public.event_budgets
for each row execute function public.set_event_budget_updated_at();

alter table public.expenses
add column if not exists event_id uuid references public.shared_events(id) on delete set null;

create index if not exists expenses_event_id_idx
on public.expenses(event_id);

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'shared_events'
  ) then
    alter publication supabase_realtime add table public.shared_events;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'event_budgets'
  ) then
    alter publication supabase_realtime add table public.event_budgets;
  end if;
end;
$$;

-- Refresh PostgREST's schema cache so the table is available to Supabase JS.
notify pgrst, 'reload schema';
