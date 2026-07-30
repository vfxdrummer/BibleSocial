-- Bible Social — collections. Run in Supabase → SQL Editor.
-- A collection is a named list of verses, scoped like everything else:
--   'private'      → yours (created while in Public or Just-Me lens)
--   'group:<uuid>' → shared with that group (created while in a group lens)
-- Permissive MVP RLS (same pre-launch hardening caveat).

create table if not exists public.collections (
    id         uuid primary key default gen_random_uuid(),
    owner_id   text not null,
    name       text not null,
    audience   text not null default 'private',
    created_at timestamptz not null default now()
);
create index if not exists collections_owner_idx on public.collections (owner_id, audience);
create index if not exists collections_aud_idx   on public.collections (audience);

create table if not exists public.collection_items (
    collection_id uuid not null references public.collections(id) on delete cascade,
    verse_id      text not null,
    added_by      text,
    created_at    timestamptz not null default now(),
    primary key (collection_id, verse_id)
);

alter table public.collections      enable row level security;
alter table public.collection_items enable row level security;
grant select, insert, update, delete on public.collections      to anon, authenticated;
grant select, insert, update, delete on public.collection_items to anon, authenticated;

drop policy if exists "collections read" on public.collections;
create policy "collections read"   on public.collections      for select to anon, authenticated using (true);
drop policy if exists "collections write" on public.collections;
create policy "collections write"  on public.collections      for insert to anon, authenticated with check (true);
drop policy if exists "collections update" on public.collections;
create policy "collections update" on public.collections      for update to anon, authenticated using (true) with check (true);
drop policy if exists "collections delete" on public.collections;
create policy "collections delete" on public.collections      for delete to anon, authenticated using (true);
drop policy if exists "items read" on public.collection_items;
create policy "items read"         on public.collection_items for select to anon, authenticated using (true);
drop policy if exists "items write" on public.collection_items;
create policy "items write"        on public.collection_items for insert to anon, authenticated with check (true);
drop policy if exists "items delete" on public.collection_items;
create policy "items delete"       on public.collection_items for delete to anon, authenticated using (true);
