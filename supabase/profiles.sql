-- Bible Social — profiles (usernames). Run in Supabase → SQL Editor after schema.sql.
--
-- Identity is the stable Apple user id (per-app, cross-device). MVP is permissive; tighten to
-- auth-scoped RLS once requests carry a Supabase auth token.

create extension if not exists citext;

create table if not exists public.profiles (
    id         text primary key,           -- Apple user identifier
    username   citext unique not null,      -- case-insensitive unique handle
    created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
grant select, insert, update on public.profiles to anon, authenticated;

create policy "profiles read"   on public.profiles for select to anon, authenticated using (true);
create policy "profiles insert" on public.profiles for insert to anon, authenticated with check (true);
create policy "profiles update" on public.profiles for update to anon, authenticated using (true) with check (true);
