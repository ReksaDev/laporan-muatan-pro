# ArusFlow Fleet — architecture and setup

## Current state
The repository is a static mobile-first PWA (HTML/CSS/vanilla JS). Trips and driver profile are stored in IndexedDB on the current browser/device. It is not yet a shared company database.

## Target architecture
- Frontend: retain current PWA and progressively add authenticated SaaS screens.
- Identity: Supabase Auth.
- Data: Supabase PostgreSQL with organization-scoped tables and RLS.
- Files: private Supabase Storage bucket fleet-documents.
- Hosting: existing Vercel project and primary domain.
- Offline: IndexedDB remains a local draft/cache layer with explicit cloud sync.

## Environment
Future app integration requires NEXT_PUBLIC_SUPABASE_URL and NEXT_PUBLIC_SUPABASE_ANON_KEY in Vercel project settings. Current static HTML has no secure build-time environment injection. Do not paste real keys into public HTML or commit them. Never expose a service-role key.

## Staging setup
1. Create a separate Supabase staging project.
2. Review and apply supabase/migrations/202612130001_arusflow_fleet_saas.sql.
3. Confirm tables, policies, functions and private bucket.
4. Create test accounts belonging to two different organizations.
5. Verify each organization cannot read or mutate the other's data.
6. Keep production project separate until acceptance tests pass.

## Roles
owner: company owner and billing authority.
admin: manage users, drivers, vehicles and records.
dispatcher: manage trips and operational records.
driver: create/update operational records and evidence.
viewer: read-only access.

## Legacy data
Initial SaaS database is fresh. Existing IndexedDB and JSON backups remain local archives. A future import wizard must preview record counts and duplicates and require explicit confirmation.

## Security
- RLS on every tenant-owned table.
- Organization ID on every child row.
- Composite foreign keys prevent cross-tenant driver/vehicle references.
- Storage is private; signed URLs should be short-lived.
- Subscription entitlements must be verified server-side.
