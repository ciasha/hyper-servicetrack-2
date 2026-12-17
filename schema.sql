-- Run in Supabase SQL Editor. Create users in Authentication first, then add their profiles.
create extension if not exists pgcrypto;
create type public.staff_role as enum ('office','technician','manager');
create type public.call_status as enum ('Received','Assigned','In Progress','Awaiting Parts','Completed','Cancelled');
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null,
 role public.staff_role not null default 'technician',
 active boolean not null default true,
 created_at timestamptz not null default now()
);
create table public.service_calls (
 id uuid primary key default gen_random_uuid(),
 reference text unique not null default ('ST-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,8))),
 customer_name text not null,
 phone text not null,
 email text,
 brand text not null,
 product_type text not null,
 model text,
 serial_number text,
 warranty text not null default 'Unknown',
 fault_description text not null,
 status public.call_status not null default 'Received',
 assigned_to uuid references public.profiles(id),
 created_by uuid not null references public.profiles(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 completed_at timestamptz
);
create table public.call_updates (
 id uuid primary key default gen_random_uuid(),
 call_id uuid not null references public.service_calls(id) on delete cascade,
 author_id uuid not null references public.profiles(id),
 note text not null,
 parts_used text,
 created_at timestamptz not null default now()
);
create or replace function public.current_role() returns public.staff_role language sql stable security definer set search_path=public as $$ select role from public.profiles where id=auth.uid() and active=true $$;
alter table public.profiles enable row level security;
alter table public.service_calls enable row level security;
alter table public.call_updates enable row level security;
create policy "staff can view own profile or managers view all" on public.profiles for select to authenticated using (id=auth.uid() or public.current_role() in ('office','manager'));
create policy "managers manage profiles" on public.profiles for all to authenticated using (public.current_role()='manager') with check (public.current_role()='manager');
create policy "office and managers view all calls; technicians assigned calls" on public.service_calls for select to authenticated using (public.current_role() in ('office','manager') or assigned_to=auth.uid());
create policy "office and managers create calls" on public.service_calls for insert to authenticated with check (public.current_role() in ('office','manager') and created_by=auth.uid());
create policy "office managers or assigned tech update calls" on public.service_calls for update to authenticated using (public.current_role() in ('office','manager') or assigned_to=auth.uid()) with check (public.current_role() in ('office','manager') or assigned_to=auth.uid());
create policy "office managers and assigned tech read updates" on public.call_updates for select to authenticated using (exists(select 1 from public.service_calls c where c.id=call_id and (public.current_role() in ('office','manager') or c.assigned_to=auth.uid())));
create policy "staff add updates to visible calls" on public.call_updates for insert to authenticated with check (author_id=auth.uid() and exists(select 1 from public.service_calls c where c.id=call_id and (public.current_role() in ('office','manager') or c.assigned_to=auth.uid())));
create index service_calls_assigned_idx on public.service_calls(assigned_to);
create index service_calls_status_idx on public.service_calls(status);
create index service_calls_created_idx on public.service_calls(created_at desc);
