-- SplitBill sync schema. Run once in the Supabase SQL editor (or `supabase db push`).
-- Prerequisite: Authentication > Providers > Anonymous Sign-Ins must be enabled.
-- Model: one row per group / expense / payment holding the app's JSON document. Access is limited to group members.

create extension if not exists pgcrypto;

create table if not exists public.sb_groups (
  id uuid primary key,
  owner uuid not null default auth.uid() references auth.users (id) on delete cascade,
  invite_code text not null unique default encode(gen_random_bytes(5), 'hex'),
  payload jsonb not null,
  updated_at timestamptz not null default now()
);

create table if not exists public.sb_members (
  group_id uuid not null references public.sb_groups (id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table if not exists public.sb_expenses (
  id uuid primary key,
  group_id uuid not null references public.sb_groups (id) on delete cascade,
  payload jsonb not null,
  updated_at timestamptz not null default now()
);

create table if not exists public.sb_payments (
  id uuid primary key,
  group_id uuid not null references public.sb_groups (id) on delete cascade,
  payload jsonb not null,
  updated_at timestamptz not null default now()
);

create index if not exists sb_members_user_idx on public.sb_members (user_id);
create index if not exists sb_expenses_group_idx on public.sb_expenses (group_id);
create index if not exists sb_payments_group_idx on public.sb_payments (group_id);

-- Membership check used by every policy (security definer avoids recursive RLS on sb_members).
create or replace function public.sb_is_member(p_group uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.sb_members m where m.group_id = p_group and m.user_id = auth.uid());
$$;

-- The creator becomes the first member automatically.
create or replace function public.sb_add_owner_member()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.sb_members (group_id, user_id) values (new.id, new.owner) on conflict do nothing;
  return new;
end $$;

drop trigger if exists sb_groups_owner_member on public.sb_groups;
create trigger sb_groups_owner_member after insert on public.sb_groups
  for each row execute function public.sb_add_owner_member();

-- Joining requires the secret invite code, never the group id.
create or replace function public.join_group(p_code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare g uuid;
begin
  select id into g from public.sb_groups where invite_code = p_code;
  if g is null then raise exception 'invalid invite code'; end if;
  insert into public.sb_members (group_id, user_id) values (g, auth.uid()) on conflict do nothing;
  return g;
end $$;

alter table public.sb_groups enable row level security;
alter table public.sb_members enable row level security;
alter table public.sb_expenses enable row level security;
alter table public.sb_payments enable row level security;

create policy "groups: members read" on public.sb_groups for select to authenticated using (public.sb_is_member(id));
create policy "groups: create own" on public.sb_groups for insert to authenticated with check (owner = auth.uid());
create policy "groups: members update" on public.sb_groups for update to authenticated
  using (public.sb_is_member(id)) with check (public.sb_is_member(id));
create policy "groups: owner delete" on public.sb_groups for delete to authenticated using (owner = auth.uid());

create policy "members: see co-members" on public.sb_members for select to authenticated using (public.sb_is_member(group_id));
create policy "members: leave" on public.sb_members for delete to authenticated using (user_id = auth.uid());

create policy "expenses: members all" on public.sb_expenses for all to authenticated
  using (public.sb_is_member(group_id)) with check (public.sb_is_member(group_id));
create policy "payments: members all" on public.sb_payments for all to authenticated
  using (public.sb_is_member(group_id)) with check (public.sb_is_member(group_id));

-- Realtime: members receive changes (RLS applies to realtime too).
alter publication supabase_realtime add table public.sb_expenses, public.sb_payments, public.sb_groups;
