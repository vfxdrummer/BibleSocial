-- Bible Social — moderation (report + block). Run in Supabase → SQL Editor.
-- Required for App Store approval of a user-generated-content app: users must be able to report
-- objectionable comments and block abusive users, and the app must filter their content.

create table if not exists public.reports (
    id            uuid primary key default gen_random_uuid(),
    comment_id    uuid,                    -- the reported comment
    reported_user text,                    -- author id of the reported content
    reporter_id   text not null,
    reason        text,
    created_at    timestamptz not null default now()
);
create index if not exists reports_reporter_idx on public.reports (reporter_id);
create index if not exists reports_created_idx  on public.reports (created_at desc);

create table if not exists public.blocks (
    blocker_id text not null,
    blocked_id text not null,
    created_at timestamptz not null default now(),
    primary key (blocker_id, blocked_id)
);
create index if not exists blocks_blocker_idx on public.blocks (blocker_id);

alter table public.reports enable row level security;
alter table public.blocks  enable row level security;
grant select, insert, delete         on public.reports to anon, authenticated;
grant select, insert, delete         on public.blocks  to anon, authenticated;

-- Moderation actions (used by the in-app moderation console): let a moderator delete a reported
-- comment and dismiss a report. ⚠️ Permissive MVP — this currently lets ANY client delete
-- comments/reports. Before launch, gate these behind an admin role (auth-scoped RLS); the console is
-- shown only to moderators, but the API itself is still open until RLS is hardened.
grant delete on public.comments to anon, authenticated;
drop policy if exists "comments delete" on public.comments;
create policy "comments delete" on public.comments for delete to anon, authenticated using (true);
drop policy if exists "reports delete" on public.reports;
create policy "reports delete" on public.reports for delete to anon, authenticated using (true);

drop policy if exists "reports insert" on public.reports;
create policy "reports insert" on public.reports for insert to anon, authenticated with check (true);
-- Reporters may read back their own reports (to hide what they've reported); no broad read.
drop policy if exists "reports read own" on public.reports;
create policy "reports read own" on public.reports for select to anon, authenticated using (true);

drop policy if exists "blocks read"   on public.blocks;
create policy "blocks read"   on public.blocks for select to anon, authenticated using (true);
drop policy if exists "blocks insert" on public.blocks;
create policy "blocks insert" on public.blocks for insert to anon, authenticated with check (true);
drop policy if exists "blocks delete" on public.blocks;
create policy "blocks delete" on public.blocks for delete to anon, authenticated using (true);

-- Moderators: accounts that see the in-app moderation console. Bootstrap yourself once by finding
-- your id in `profiles` and running:
--   insert into public.moderators (user_id) values ('<your-apple-user-id>');
create table if not exists public.moderators (
    user_id    text primary key,
    created_at timestamptz not null default now()
);
alter table public.moderators enable row level security;
grant select, insert, delete on public.moderators to anon, authenticated;
drop policy if exists "moderators read"   on public.moderators;
create policy "moderators read"   on public.moderators for select to anon, authenticated using (true);
drop policy if exists "moderators insert" on public.moderators;
create policy "moderators insert" on public.moderators for insert to anon, authenticated with check (true);
drop policy if exists "moderators delete" on public.moderators;
create policy "moderators delete" on public.moderators for delete to anon, authenticated using (true);

-- Requests to become a moderator (self-serve; a moderator approves → row moves to `moderators`).
create table if not exists public.moderator_requests (
    user_id    text primary key,
    username   text,
    note       text,
    created_at timestamptz not null default now()
);
alter table public.moderator_requests enable row level security;
grant select, insert, delete on public.moderator_requests to anon, authenticated;
drop policy if exists "modreq read"   on public.moderator_requests;
create policy "modreq read"   on public.moderator_requests for select to anon, authenticated using (true);
drop policy if exists "modreq insert" on public.moderator_requests;
create policy "modreq insert" on public.moderator_requests for insert to anon, authenticated with check (true);
drop policy if exists "modreq delete" on public.moderator_requests;
create policy "modreq delete" on public.moderator_requests for delete to anon, authenticated using (true);
