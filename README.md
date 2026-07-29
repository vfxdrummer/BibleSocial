# Bible Social

A social layer over Scripture: read any verse, react (Amen · Spirit · Blessed · Stirred · Love), and
discuss it Reddit-style (highest-voted comments first). MVP experiment.

## Stack
- **iOS / SwiftUI** client.
- **Supabase** (Postgres + PostgREST) backend for reactions, comments, and votes.
- Bundled **public-domain KJV** text (`BibleSocial/Data/kjv.json`). *Note: KJV is public domain in the
  U.S.; the U.K. holds a perpetual Crown copyright. Revisit the translation (e.g. the World English
  Bible, public domain worldwide) before any launch.*

## Project generation
The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonob.io/XcodeGen):

```bash
cd ~/code/BibleSocial && xcodegen generate && open BibleSocial.xcodeproj
```

## Backend setup (to enable reactions / comments)
1. Create a Supabase project.
2. Run `supabase/schema.sql` in the SQL Editor.
3. Put the Project URL + anon key into `BibleSocial/Services/SupabaseConfig.swift`.

Until configured, the app runs read-only: reading works, the social UI shows an offline note.

## Status / roadmap
- ✅ Reader (66 books → chapters → verses), brand theme (navy / gold / cream).
- ✅ Tap a verse → bottom-sheet "social view" (reactions + Reddit-style comments); dismiss to unselect.
- ⏳ Wire Supabase (needs project URL + anon key).
- ⏳ Sign in with Apple (replace anonymous identity).
- ⏳ Moderation (report / hide) — required before launch.
- ⏳ Custom brand reaction glyphs (halo / dove / flame / cross / praying hands) to replace emoji.
- ⏳ Solo-first value (highlights, verse-of-the-day) so it's useful before the network exists.
