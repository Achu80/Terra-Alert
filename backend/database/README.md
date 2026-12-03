# Database (Supabase)

All SQL is run in the **Supabase SQL Editor**, in this order, on a fresh project:

| # | File | What it does |
|---|------|--------------|
| 1 | `supabase_schema_v2.sql` | Base tables (`districts`, `risk_history`, `alerts`, `settings`), views, triggers. No foreign keys. |
| 2 | `cache_schema.sql` | `prediction_cache` table (not used by the backend yet). |
| 3 | `subscribers_schema.sql` | SMS subscribers table (RLS on, no policies). |
| 4 | `push_devices_schema.sql` | Phone push devices table (RLS on, no policies). |
| 5 | `rls_policies.sql` | Row Level Security policies that let the website and mobile app (anon key) read data. |
| 6 | `migrations/*.sql` | Later fixes. Run in date order. |

Run `rls_policies.sql` **after** steps 1-4, so the `prediction_cache` section is applied too.

## Keys

- The **backend** uses `SUPABASE_SERVICE_KEY` (bypasses RLS). All writes and admin actions go through it.
- The **website and mobile app** use the **anon key**. RLS decides what they can see.

## Folders

- `archive/` - old files kept for reference. Do **not** run them on a new project.
  - `supabase_schema_v1_superseded.sql` created foreign keys that block predictions for any location.
  - `fix_foreign_key_superseded.sql` removed those keys. v2 already does this.
