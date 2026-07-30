-- Bible Social — profiles (usernames). Run in Supabase → SQL Editor after schema.sql.
--
-- Identity is the stable Apple user id (per-app, cross-device). MVP is permissive; tighten to
-- auth-scoped RLS once requests carry a Supabase auth token.

create extension if not exists citext;

create table if not exists public.profiles (
    id         text primary key,           -- Apple user identifier
    username   citext unique not null,      -- case-insensitive unique handle
    avatar_url text,                         -- public URL of the profile photo (Storage), or null
    created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
grant select, insert, update on public.profiles to anon, authenticated;

drop policy if exists "profiles read"   on public.profiles;
drop policy if exists "profiles insert" on public.profiles;
drop policy if exists "profiles update" on public.profiles;
create policy "profiles read"   on public.profiles for select to anon, authenticated using (true);
create policy "profiles insert" on public.profiles for insert to anon, authenticated with check (true);
create policy "profiles update" on public.profiles for update to anon, authenticated using (true) with check (true);

-- Profile photos: a public Storage bucket. Permissive MVP policies (anyone may upload/replace);
-- tighten to auth-scoped before launch.
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

drop policy if exists "avatars read"   on storage.objects;
drop policy if exists "avatars insert" on storage.objects;
drop policy if exists "avatars update" on storage.objects;
create policy "avatars read"   on storage.objects for select to anon, authenticated using (bucket_id = 'avatars');
create policy "avatars insert" on storage.objects for insert to anon, authenticated with check (bucket_id = 'avatars');
create policy "avatars update" on storage.objects for update to anon, authenticated using (bucket_id = 'avatars') with check (bucket_id = 'avatars');
