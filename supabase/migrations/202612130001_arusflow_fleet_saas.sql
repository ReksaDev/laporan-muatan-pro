create extension if not exists pgcrypto;
create type public.org_role as enum ('owner','admin','dispatcher','driver','viewer');
create type public.trip_status as enum ('draft','running','completed','cancelled');

create table public.organizations(id uuid primary key default gen_random_uuid(),name text not null check(length(trim(name)) between 2 and 120),slug text not null unique check(slug ~ '^[a-z0-9-]{3,60}$'),created_at timestamptz not null default now());
create table public.organization_members(id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,user_id uuid not null references auth.users(id) on delete cascade,role public.org_role not null default 'viewer',created_at timestamptz not null default now(),unique(organization_id,user_id));
create table public.profiles(id uuid primary key references auth.users(id) on delete cascade,full_name text,phone text,created_at timestamptz not null default now());
create table public.vehicles(id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,plate_number text not null,vehicle_type text,brand text,active boolean not null default true,created_at timestamptz not null default now(),unique(organization_id,plate_number),unique(id,organization_id));
create table public.drivers(id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,user_id uuid references auth.users(id) on delete set null,full_name text not null,phone text,license_number text,active boolean not null default true,created_at timestamptz not null default now(),unique(id,organization_id));
create table public.trips(id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,trip_number text not null,driver_id uuid,vehicle_id uuid,customer text,reference_number text,cargo text,quantity text,load_date date,load_time time,load_place text,load_address text,load_coordinates jsonb,unload_date date,unload_time time,unload_place text,unload_address text,unload_coordinates jsonb,odometer_start numeric(12,1),odometer_end numeric(12,1),freight numeric(14,2) not null default 0 check(freight>=0),other_income numeric(14,2) not null default 0 check(other_income>=0),amount_paid numeric(14,2) not null default 0 check(amount_paid>=0),advance_amount numeric(14,2) not null default 0 check(advance_amount>=0),trip_type text not null default 'daily' check(trip_type in ('daily','long')),status public.trip_status not null default 'draft',income_mode text not null default 'none' check(income_mode in ('none','partner','helper')),partner_name text,split_type text,main_share numeric(14,2),helper_name text,helper_salary numeric(14,2) not null default 0 check(helper_salary>=0),notes text,created_by uuid references auth.users(id) on delete set null,created_at timestamptz not null default now(),updated_at timestamptz not null default now(),unique(organization_id,trip_number),foreign key(driver_id,organization_id) references public.drivers(id,organization_id),foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id),unique(id,organization_id));
create table public.trip_expenses(id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,trip_id uuid not null,category text not null,amount numeric(14,2) not null check(amount>=0),paid_from text,notes text,created_at timestamptz not null default now(),foreign key(trip_id,organization_id) references public.trips(id,organization_id) on delete cascade);
create table public.trip_allocations(id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,trip_id uuid not null,category text not null,amount numeric(14,2) not null check(amount>=0),notes text,created_at timestamptz not null default now(),foreign key(trip_id,organization_id) references public.trips(id,organization_id) on delete cascade);
create table public.trip_attachments(id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,trip_id uuid not null,stage text not null check(stage in ('load','unload','waybill','other')),storage_path text not null,file_name text not null,mime_type text,size_bytes bigint check(size_bytes is null or size_bytes>=0),uploaded_by uuid references auth.users(id) on delete set null,created_at timestamptz not null default now(),foreign key(trip_id,organization_id) references public.trips(id,organization_id) on delete cascade);
create table public.organization_subscriptions(id uuid primary key default gen_random_uuid(),organization_id uuid not null unique references public.organizations(id) on delete cascade,plan_code text not null default 'starter' check(plan_code in ('starter','business','professional','enterprise')),status text not null default 'trial' check(status in ('trial','active','past_due','cancelled')),trial_ends_at timestamptz,current_period_ends_at timestamptz,provider text,provider_customer_id text,provider_subscription_id text,created_at timestamptz not null default now(),updated_at timestamptz not null default now());

create index members_user_idx on public.organization_members(user_id);
create index trips_org_date_idx on public.trips(organization_id,load_date desc);
create index trips_org_status_idx on public.trips(organization_id,status);
create index expenses_trip_idx on public.trip_expenses(trip_id);
create index allocations_trip_idx on public.trip_allocations(trip_id);
create index attachments_trip_idx on public.trip_attachments(trip_id);

create function public.is_org_member(p_org uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.organization_members where organization_id=p_org and user_id=auth.uid()); $$;
create function public.has_org_role(p_org uuid,p_roles public.org_role[]) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.organization_members where organization_id=p_org and user_id=auth.uid() and role=any(p_roles)); $$;
create function public.create_organization(p_name text,p_slug text) returns uuid language plpgsql security definer set search_path=public as $$ declare new_id uuid; begin if auth.uid() is null then raise exception 'Authentication required'; end if; if length(trim(coalesce(p_name,'')))<2 then raise exception 'Nama perusahaan minimal 2 karakter'; end if; insert into public.organizations(name,slug) values(trim(p_name),lower(trim(p_slug))) returning id into new_id; insert into public.organization_members(organization_id,user_id,role) values(new_id,auth.uid(),'owner'); insert into public.organization_subscriptions(organization_id) values(new_id); return new_id; end; $$;

alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
alter table public.profiles enable row level security;
alter table public.vehicles enable row level security;
alter table public.drivers enable row level security;
alter table public.trips enable row level security;
alter table public.trip_expenses enable row level security;
alter table public.trip_allocations enable row level security;
alter table public.trip_attachments enable row level security;
alter table public.organization_subscriptions enable row level security;

create policy "org members read org" on public.organizations for select using(public.is_org_member(id));
create policy "org admins update org" on public.organizations for update using(public.has_org_role(id,array['owner','admin']::public.org_role[])) with check(public.has_org_role(id,array['owner','admin']::public.org_role[]));
create policy "profile self read" on public.profiles for select using(id=auth.uid());
create policy "profile self insert" on public.profiles for insert with check(id=auth.uid());
create policy "profile self update" on public.profiles for update using(id=auth.uid()) with check(id=auth.uid());
create policy "members read memberships" on public.organization_members for select using(public.is_org_member(organization_id));
-- Membership changes are intentionally not granted directly to clients. Add a validated invite RPC in the auth integration stage.

create policy "members read vehicles" on public.vehicles for select using(public.is_org_member(organization_id));
create policy "admins manage vehicles" on public.vehicles for all using(public.has_org_role(organization_id,array['owner','admin','dispatcher']::public.org_role[])) with check(public.has_org_role(organization_id,array['owner','admin','dispatcher']::public.org_role[]));
create policy "members read drivers" on public.drivers for select using(public.is_org_member(organization_id));
create policy "admins manage drivers" on public.drivers for all using(public.has_org_role(organization_id,array['owner','admin','dispatcher']::public.org_role[])) with check(public.has_org_role(organization_id,array['owner','admin','dispatcher']::public.org_role[]));

create policy "members read trips" on public.trips for select using(public.is_org_member(organization_id));
create policy "staff insert trips" on public.trips for insert with check(public.has_org_role(organization_id,array['owner','admin','dispatcher','driver']::public.org_role[]));
create policy "staff update trips" on public.trips for update using(public.has_org_role(organization_id,array['owner','admin','dispatcher','driver']::public.org_role[])) with check(public.has_org_role(organization_id,array['owner','admin','dispatcher','driver']::public.org_role[]));
create policy "admins delete trips" on public.trips for delete using(public.has_org_role(organization_id,array['owner','admin']::public.org_role[]));
create policy "members read expenses" on public.trip_expenses for select using(public.is_org_member(organization_id));
create policy "staff manage expenses" on public.trip_expenses for all using(public.has_org_role(organization_id,array['owner','admin','dispatcher','driver']::public.org_role[])) with check(public.has_org_role(organization_id,array['owner','admin','dispatcher','driver']::public.org_role[]));
create policy "members read allocations" on public.trip_allocations for select using(public.is_org_member(organization_id));
create policy "admins manage allocations" on public.trip_allocations for all using(public.has_org_role(organization_id,array['owner','admin']::public.org_role[])) with check(public.has_org_role(organization_id,array['owner','admin']::public.org_role[]));
create policy "members read attachments" on public.trip_attachments for select using(public.is_org_member(organization_id));
create policy "staff manage attachments" on public.trip_attachments for all using(public.has_org_role(organization_id,array['owner','admin','dispatcher','driver']::public.org_role[])) with check(public.has_org_role(organization_id,array['owner','admin','dispatcher','driver']::public.org_role[]));
create policy "members read subscription" on public.organization_subscriptions for select using(public.is_org_member(organization_id));
-- Subscription writes are server/webhook-only; clients can only read their plan.

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('fleet-documents','fleet-documents',false,10485760,array['image/jpeg','image/png','image/webp','application/pdf']) on conflict(id) do nothing;
create policy "org members read fleet files" on storage.objects for select using(bucket_id='fleet-documents' and public.is_org_member(((storage.foldername(name))[1])::uuid));
create policy "org staff upload fleet files" on storage.objects for insert with check(bucket_id='fleet-documents' and public.has_org_role(((storage.foldername(name))[1])::uuid,array['owner','admin','dispatcher','driver']::public.org_role[]));
create policy "org admins delete fleet files" on storage.objects for delete using(bucket_id='fleet-documents' and public.has_org_role(((storage.foldername(name))[1])::uuid,array['owner','admin']::public.org_role[]));

revoke all on function public.is_org_member(uuid) from public;
revoke all on function public.has_org_role(uuid,public.org_role[]) from public;
revoke all on function public.create_organization(text,text) from public;
grant execute on function public.is_org_member(uuid) to authenticated;
grant execute on function public.has_org_role(uuid,public.org_role[]) to authenticated;
grant execute on function public.create_organization(text,text) to authenticated;

grant usage on schema public to authenticated;
grant select,insert,update,delete on public.organizations,public.organization_members,public.profiles,public.vehicles,public.drivers,public.trips,public.trip_expenses,public.trip_allocations,public.trip_attachments,public.organization_subscriptions to authenticated;
