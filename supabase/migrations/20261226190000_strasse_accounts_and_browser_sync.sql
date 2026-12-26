create table if not exists public.strasse_accounts (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.strasse_accounts enable row level security;

revoke all on table public.strasse_accounts from anon, public;
grant select, insert, update on table public.strasse_accounts to authenticated;

drop policy if exists strasse_accounts_select_own on public.strasse_accounts;
create policy strasse_accounts_select_own
  on public.strasse_accounts for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists strasse_accounts_insert_own on public.strasse_accounts;
create policy strasse_accounts_insert_own
  on public.strasse_accounts for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists strasse_accounts_update_own on public.strasse_accounts;
create policy strasse_accounts_update_own
  on public.strasse_accounts for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

alter table public.sync_items
  drop constraint if exists sync_items_kind_check;

alter table public.sync_items
  add constraint sync_items_kind_check
  check (kind = any (array[
    'favorite'::text,
    'collection'::text,
    'trip'::text,
    'preferences'::text,
    'browser'::text
  ]));
