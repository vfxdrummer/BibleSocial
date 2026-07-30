-- Bible Social — trending feed. Run in Supabase → SQL Editor.
-- Aggregates activity per (verse, audience) so the app can rank verses by reactions/comments/recency.

create or replace view public.verse_activity as
with r as (
    select verse_id, audience, count(*)::int as reaction_count, max(created_at) as last_reaction_at
    from public.reactions group by verse_id, audience
),
c as (
    select verse_id, audience, count(*)::int as comment_count, max(created_at) as last_comment_at
    from public.comments group by verse_id, audience
)
select
    coalesce(r.verse_id, c.verse_id)                            as verse_id,
    coalesce(r.audience, c.audience)                            as audience,
    coalesce(r.reaction_count, 0)                               as reaction_count,
    coalesce(c.comment_count, 0)                                as comment_count,
    coalesce(r.reaction_count, 0) + coalesce(c.comment_count, 0) as activity,
    r.last_reaction_at,
    c.last_comment_at
from r full outer join c on r.verse_id = c.verse_id and r.audience = c.audience;

grant select on public.verse_activity to anon, authenticated;
