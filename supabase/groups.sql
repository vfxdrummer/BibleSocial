-- Bible Social — groups (Phase 2). Run in Supabase → SQL Editor.
--
-- ⚠️ Permissive MVP RLS (same caveat as audience.sql): group membership + group-scoped content are
-- client-enforced. Before launch, tighten to auth-scoped RLS so only members can read a group's
-- comments/reactions and only owners can approve requests.

create table if not exists public.groups (
    id          uuid primary key default gen_random_uuid(),
    owner_id    text not null,               -- Apple user id of the creator
    name        text not null,
    invite_code text unique not null,        -- short shareable code (deep links come post-launch)
    created_at  timestamptz not null default now()
);

create table if not exists public.group_members (
    group_id   uuid not null references public.groups(id) on delete cascade,
    user_id    text not null,               -- Apple user id
    username   text,                         -- denormalized for showing join requests
    status     text not null default 'pending',  -- 'pending' | 'accepted'
    created_at timestamptz not null default now(),
    primary key (group_id, user_id)
);
create index if not exists group_members_user_idx  on public.group_members (user_id, status);
create index if not exists group_members_group_idx on public.group_members (group_id, status);

alter table public.groups        enable row level security;
alter table public.group_members enable row level security;

grant select, insert, update, delete on public.groups        to anon, authenticated;
grant select, insert, update, delete on public.group_members to anon, authenticated;

drop policy if exists "groups read" on public.groups;
create policy "groups read"    on public.groups        for select to anon, authenticated using (true);
drop policy if exists "groups write" on public.groups;
create policy "groups write"   on public.groups        for insert to anon, authenticated with check (true);
drop policy if exists "groups update" on public.groups;
create policy "groups update"  on public.groups        for update to anon, authenticated using (true) with check (true);
drop policy if exists "groups delete" on public.groups;
create policy "groups delete"  on public.groups        for delete to anon, authenticated using (true);
drop policy if exists "members read" on public.group_members;
create policy "members read"   on public.group_members for select to anon, authenticated using (true);
drop policy if exists "members write" on public.group_members;
create policy "members write"  on public.group_members for insert to anon, authenticated with check (true);
drop policy if exists "members update" on public.group_members;
create policy "members update" on public.group_members for update to anon, authenticated using (true) with check (true);
drop policy if exists "members delete" on public.group_members;
create policy "members delete" on public.group_members for delete to anon, authenticated using (true);
