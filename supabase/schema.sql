-- ═══════════════════════════════════════════════════════════════
--  AlcreoVault — Supabase schema (PostgreSQL + Row Level Security)
--  One database for everyone; every row belongs to one user (user_id)
--  and RLS makes each account see and change ONLY its own rows.
--  Run once in Supabase → SQL Editor.
-- ═══════════════════════════════════════════════════════════════

-- Per-user settings & small maps (balances, budgets, skipped recurring months)
create table if not exists public.user_state (
  user_id    uuid primary key references auth.users(id) on delete cascade default auth.uid(),
  name       text,
  balances   jsonb not null default '{}'::jsonb,   -- {"2026-12": 40000}
  budgets    jsonb not null default '{}'::jsonb,   -- {"<category id>": 12000}
  skips      jsonb not null default '[]'::jsonb,   -- ["<tx id>|2026-12"]
  settings   jsonb not null default '{}'::jsonb,   -- {"lang":"ar","dark":true,"palette":"indigo"}
  updated_at timestamptz not null default now()
);

create table if not exists public.categories (
  user_id    uuid not null references auth.users(id) on delete cascade default auth.uid(),
  id         text not null,
  icon       text not null default 'wallet',
  name_fr    text, name_ar text, name_en text,
  color      text not null default '#6366F1',
  type       text not null check (type in ('income','expense')),
  is_default boolean not null default false,
  active     boolean not null default true,
  ord        integer not null default 0,
  updated_at timestamptz not null default now(),
  deleted    boolean not null default false,
  primary key (user_id, id)
);

create table if not exists public.transactions (
  user_id    uuid not null references auth.users(id) on delete cascade default auth.uid(),
  id         text not null,
  cat        text,
  amount     numeric(14,2) not null check (amount >= 0),
  type       text not null check (type in ('income','expense')),
  date       text not null,            -- YYYY-MM-DD
  ben        text,
  note       text,
  rec        boolean not null default false,   -- repeats every month
  parent     text,                     -- generated from this recurring tx
  goal       text,
  created    bigint not null default (extract(epoch from now())*1000)::bigint,
  updated_at timestamptz not null default now(),
  deleted    boolean not null default false,
  primary key (user_id, id)
);

create table if not exists public.goals (
  user_id    uuid not null references auth.users(id) on delete cascade default auth.uid(),
  id         text not null,
  title      text not null,
  target     numeric(14,2) not null default 0,
  deadline   text,
  color      text not null default '#6366F1',
  icon       text not null default 'target',
  note       text,
  created    bigint not null default (extract(epoch from now())*1000)::bigint,
  updated_at timestamptz not null default now(),
  deleted    boolean not null default false,
  primary key (user_id, id)
);

create table if not exists public.contributions (
  user_id    uuid not null references auth.users(id) on delete cascade default auth.uid(),
  id         text not null,
  goal       text not null,
  amount     numeric(14,2) not null,   -- + deposit / − withdrawal
  date       text not null,
  note       text,
  tx         text,
  created    bigint not null default (extract(epoch from now())*1000)::bigint,
  updated_at timestamptz not null default now(),
  deleted    boolean not null default false,
  primary key (user_id, id)
);

create table if not exists public.reminders (
  user_id    uuid not null references auth.users(id) on delete cascade default auth.uid(),
  id         text not null,
  title      text not null,
  descr      text,
  at         timestamptz not null,
  repeat     text not null default 'once' check (repeat in ('once','daily','weekly','monthly','yearly')),
  active     boolean not null default true,
  updated_at timestamptz not null default now(),
  deleted    boolean not null default false,
  primary key (user_id, id)
);

-- ── Row Level Security: each user only sees their own rows ──
do $$
declare t text;
begin
  foreach t in array array['user_state','categories','transactions','goals','contributions','reminders'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists own_rows on public.%I', t);
    execute format('create policy own_rows on public.%I for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
  end loop;
end $$;

create index if not exists tx_user_date on public.transactions (user_id, date);
create index if not exists contrib_user_goal on public.contributions (user_id, goal);

-- ── Realtime: changes made on the computer appear on the phone ──
do $$
declare t text;
begin
  foreach t in array array['user_state','categories','transactions','goals','contributions','reminders'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- ── "Delete my account" (required by Google Play): removes the user and, by cascade, all their rows ──
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from auth.users where id = auth.uid();
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
