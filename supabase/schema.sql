-- Bible Social — MVP backend schema. Run in Supabase → SQL Editor.
--
-- MVP identity is an anonymous per-install id (no auth yet), so RLS is permissive for now. Tighten
-- with Sign in with Apple + per-user checks before any real launch, and add moderation (report/hide).

-- Reactions: one row per (verse, user, kind). Toggle = insert/delete.
create table if not exists public.reactions (
    id         uuid primary key default gen_random_uuid(),
    verse_id   text not null,               -- e.g. "jn.3.16"
    user_id    text not null,               -- anonymous per-install id
    kind       text not null,               -- amen | spirit | blessed | fire | love
    created_at timestamptz not null default now(),
    unique (verse_id, user_id, kind)
);
create index if not exists reactions_verse_idx on public.reactions (verse_id);

-- Comments: Reddit-style, with a denormalized `score` kept in sync by a trigger (below).
create table if not exists public.comments (
    id         uuid primary key default gen_random_uuid(),
    verse_id   text not null,
    user_id    text not null,
    author     text not null,               -- display handle
    body       text not null,
    score      int  not null default 0,     -- upvotes - downvotes (maintained by trigger)
    created_at timestamptz not null default now()
);
create index if not exists comments_verse_score_idx on public.comments (verse_id, score desc, created_at desc);

-- Votes: one per (comment, user); value +1 or -1. Upsert to change, delete to clear.
create table if not exists public.comment_votes (
    comment_id uuid not null references public.comments(id) on delete cascade,
    user_id    text not null,
    value      smallint not null check (value in (-1, 1)),
    created_at timestamptz not null default now(),
    primary key (comment_id, user_id)
);

-- Keep comments.score = sum(votes) whenever votes change.
create or replace function public.recompute_comment_score() returns trigger as $$
declare
    target uuid := coalesce(new.comment_id, old.comment_id);
begin
    update public.comments
       set score = coalesce((select sum(value) from public.comment_votes where comment_id = target), 0)
     where id = target;
    return null;
end;
$$ language plpgsql;

drop trigger if exists comment_votes_score on public.comment_votes;
create trigger comment_votes_score
    after insert or update or delete on public.comment_votes
    for each row execute function public.recompute_comment_score();

-- RLS — permissive MVP (anon may read everything and write its own rows). Revisit before launch.
alter table public.reactions     enable row level security;
alter table public.comments      enable row level security;
alter table public.comment_votes enable row level security;

grant select, insert, delete on public.reactions to anon, authenticated;
grant select, insert         on public.comments  to anon, authenticated;
grant select, insert, update, delete on public.comment_votes to anon, authenticated;

drop policy if exists "reactions read" on public.reactions;
create policy "reactions read"   on public.reactions     for select to anon, authenticated using (true);
drop policy if exists "reactions write" on public.reactions;
create policy "reactions write"  on public.reactions     for insert to anon, authenticated with check (true);
drop policy if exists "reactions delete" on public.reactions;
create policy "reactions delete" on public.reactions     for delete to anon, authenticated using (true);
drop policy if exists "comments read" on public.comments;
create policy "comments read"    on public.comments      for select to anon, authenticated using (true);
drop policy if exists "comments write" on public.comments;
create policy "comments write"   on public.comments      for insert to anon, authenticated with check (true);
drop policy if exists "votes read" on public.comment_votes;
create policy "votes read"       on public.comment_votes for select to anon, authenticated using (true);
drop policy if exists "votes write" on public.comment_votes;
create policy "votes write"      on public.comment_votes for insert to anon, authenticated with check (true);
drop policy if exists "votes update" on public.comment_votes;
create policy "votes update"     on public.comment_votes for update to anon, authenticated using (true) with check (true);
drop policy if exists "votes delete" on public.comment_votes;
create policy "votes delete"     on public.comment_votes for delete to anon, authenticated using (true);
