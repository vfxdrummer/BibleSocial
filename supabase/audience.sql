-- Bible Social — audience scoping for the lens (Public / Just Me / [Group later]).
-- Run in Supabase → SQL Editor. Safe to re-run; existing rows default to 'public'.
--
-- ⚠️ MVP LIMITATION: with the current permissive RLS, "private" is only enforced by the *client*
-- (the app filters to your own rows). Before the App Store launch this MUST become auth-scoped RLS
-- so private notes are truly unreadable by others — it's a privacy promise, not just a filter.

alter table public.comments  add column if not exists audience text not null default 'public';
alter table public.reactions add column if not exists audience text not null default 'public';

-- audience values: 'public' | 'private'  (Phase 2 adds 'group:<uuid>')
create index if not exists comments_verse_aud_idx  on public.comments  (verse_id, audience, score desc, created_at desc);
create index if not exists reactions_verse_aud_idx on public.reactions (verse_id, audience);

-- A reaction is now unique per (verse, user, kind, audience) — so the same kind can exist both
-- publicly and privately. Replaces the original (verse, user, kind) uniqueness.
alter table public.reactions drop constraint if exists reactions_verse_id_user_id_kind_key;
alter table public.reactions add  constraint reactions_verse_user_kind_aud_key
    unique (verse_id, user_id, kind, audience);
