# ArusFlow Fleet — Roadmap 1–8

## Product direction
Evolve the existing single-device Laporan Muatan Pro PWA into a multi-company fleet operations SaaS. Preserve local-first operation and JSON backup/export.

## Stage 1 — Brand and UX
- Product: ArusFlow Fleet by ArusFlow Digital.
- Indonesian-first, mobile-first, PWA install and safe-area behavior.
- Preserve existing trip, expense, allocation, attachment, dictation, GPS, CSV/JSON and print/share features.
- Separate agency landing page at /agency.html.

## Stage 2 — Company, fleet, driver and admin
- Organization is the tenant boundary.
- One organization has multiple users, vehicles, drivers and trips.
- Roles: owner, admin, dispatcher, driver, viewer.
- All child records belong to one organization; vehicle and driver references are constrained to the same tenant.

## Stage 3 — Authentication and authorization
- Supabase Auth email/password first; magic link later.
- Owner creates an organization and invites members.
- PostgreSQL Row Level Security (RLS) is the security boundary, not UI checks.
- Never expose service-role credentials in browser code.

## Stage 4 — Cloud data and sync
- PostgreSQL is source of truth for authenticated company accounts.
- IndexedDB remains offline draft/cache.
- Add sync state, retries, conflict handling and last-synced timestamps.
- Selected initial database is fresh; old local records remain archived on the device.

## Stage 5 — Attachments
- Private Supabase Storage bucket.
- Store metadata in trip_attachments; paths begin with organization UUID.
- Validate MIME type and size; use signed URLs.
- Keep old local attachments until migration is explicitly confirmed.

## Stage 6 — Owner dashboard
- Trips, active trips, gross revenue, expenses, net profit and receivables.
- Filters by date, vehicle, driver, customer and status.
- All calculations are organization-scoped.

## Stage 7 — SaaS plans
- Starter, Business, Professional and Enterprise catalogue.
- Server-verified subscription status and limits.
- Payment gateway and webhooks follow only after pricing and account decisions.

## Stage 8 — Agency website
- Service catalogue, workflow, product demo and contact CTA.
- No fabricated testimonials, customers or logos.
- Add English content and international lead capture after local offer validation.

## Release gates
1. Existing local PWA still works.
2. Migration applied to a dedicated staging Supabase project.
3. RLS tests prove cross-tenant isolation.
4. Auth and invitations tested.
5. Attachment permissions tested.
6. Preview accepted before production promotion.
