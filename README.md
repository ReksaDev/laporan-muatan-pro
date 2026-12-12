# ArusFlow Fleet

ArusFlow Fleet is the product direction for the existing Laporan Muatan Pro PWA.

- Existing app: / (local-first PWA)
- Agency landing page: /agency.html
- Supabase schema: supabase/migrations/202612130001_arusflow_fleet_saas.sql
- Architecture: docs/SAAS-ARCHITECTURE.md
- Roadmap: docs/ROADMAP.md

Current trip records are stored in browser IndexedDB. The Supabase migration is a foundation only; it has not been applied to a Supabase project. Authentication, cloud sync, invitations, billing and production subscription enforcement are not active yet. Never commit a Supabase service-role key.
