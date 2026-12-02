-- ============================================================
-- EduSync M3 Database Schema (8 SRS Entities + RLS + Indexes)
-- Matches SRS v2.0 Table 3.25 / Figure E.6 & app_state.dart
-- ============================================================

-- Private schema for internal RLS helper functions (not exposed to Data API)
create schema if not exists private;

-- 1. Schools
create table public.schools (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  latitude double precision not null,
  longitude double precision not null,
  radius_metres integer not null default 50 check (radius_metres > 0),
  qr_refresh_seconds integer not null default 3 check (qr_refresh_seconds between 3 and 5),
  created_at timestamptz not null default now()
);

-- 2. Users (Teachers, AKP Support Staff, School Administrators)
create table public.users (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique references auth.users(id) on delete set null,
  school_id uuid not null references public.schools(id) on delete cascade,
  full_name text not null,
  email text not null unique,
  personal_email text,
  role text not null check (role in ('teacher', 'akp', 'admin')),
  akp_category text check (akp_category in ('IT', 'Office', 'Other') or akp_category is null),
  account_status text not null default 'Invited' check (account_status in ('Active', 'Invited')),
  language text not null default 'English' check (language in ('English', 'Bahasa Melayu')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_users_school_id on public.users(school_id);
create index idx_users_auth_user_id on public.users(auth_user_id);
create index idx_users_full_name_lower on public.users(lower(full_name) text_pattern_ops);

-- 3. Attendance Rules (Role-specific shift thresholds, minutes from midnight)
create table public.attendance_rules (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  role text not null check (role in ('teacher', 'akp')),
  late_after_min integer not null check (late_after_min between 0 and 1439),
  grace_period_min integer not null default 5 check (grace_period_min between 0 and 60),
  early_before_min integer not null check (early_before_min between 0 and 1439),
  effective_from date not null default current_date,
  updated_by uuid references public.users(id) on delete set null,
  updated_at timestamptz not null default now(),
  unique (school_id, role)
);

create index idx_attendance_rules_school_id on public.attendance_rules(school_id);

-- 4. Attendance Records (BR-11: max 1 record per user per school day)
create table public.attendance_records (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  attendance_date date not null,
  check_in_at timestamptz,
  check_out_at timestamptz,
  is_late boolean not null default false,
  is_early boolean not null default false,
  pending_sync boolean not null default false,
  location_verified boolean not null default true,
  distance_metres double precision,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, attendance_date)
);

create index idx_attendance_records_school_date on public.attendance_records(school_id, attendance_date desc);
create index idx_attendance_records_user_date on public.attendance_records(user_id, attendance_date desc);

-- 5. Leave Overrides (Official leave / out-station duty exemptions)
create table public.leave_overrides (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  leave_date date not null,
  reason text not null,
  approved_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (user_id, leave_date)
);

create index idx_leave_overrides_school_date on public.leave_overrides(school_id, leave_date desc);
create index idx_leave_overrides_user_id on public.leave_overrides(user_id);

-- 6. QR Tokens (Dynamic rotating tokens, 3-5s refresh window)
create table public.qr_tokens (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  token text not null unique,
  issued_at timestamptz not null default now(),
  expires_at timestamptz not null
);

create index idx_qr_tokens_school_expires on public.qr_tokens(school_id, expires_at desc);

-- 7. AI Summaries (Cached monthly insights & plain totals fallback)
create table public.ai_summaries (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  month text not null check (month ~ '^\d{4}-\d{2}$'),
  insights jsonb not null default '[]'::jsonb,
  plain_totals jsonb not null default '{}'::jsonb,
  provider text not null check (provider in ('gemini', 'openrouter', 'fallback')),
  created_at timestamptz not null default now(),
  unique (school_id, month)
);

create index idx_ai_summaries_school_month on public.ai_summaries(school_id, month desc);

-- 8. Audit Logs (Rule edits, PDF exports, leave overrides)
create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  user_id uuid references public.users(id) on delete set null,
  action text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index idx_audit_logs_school_created on public.audit_logs(school_id, created_at desc);
create index idx_audit_logs_user_id on public.audit_logs(user_id);

-- ============================================================
-- Private Helper Functions for RLS
-- ============================================================
create or replace function private.current_user_school_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select school_id from public.users where auth_user_id = (select auth.uid()) limit 1;
$$;

create or replace function private.current_user_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select id from public.users where auth_user_id = (select auth.uid()) limit 1;
$$;

create or replace function private.is_school_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.users
    where auth_user_id = (select auth.uid())
      and role = 'admin'
  );
$$;

-- ============================================================
-- Row Level Security (RLS) on ALL 8 public tables (BR-01, PDPA)
-- ============================================================
alter table public.schools enable row level security;
alter table public.users enable row level security;
alter table public.attendance_rules enable row level security;
alter table public.attendance_records enable row level security;
alter table public.leave_overrides enable row level security;
alter table public.qr_tokens enable row level security;
alter table public.ai_summaries enable row level security;
alter table public.audit_logs enable row level security;

create policy "schools_select_own" on public.schools
  for select to authenticated
  using (id = private.current_user_school_id());

create policy "schools_update_admin" on public.schools
  for update to authenticated
  using (id = private.current_user_school_id() and private.is_school_admin())
  with check (id = private.current_user_school_id() and private.is_school_admin());

create policy "users_select_own_or_admin" on public.users
  for select to authenticated
  using (
    auth_user_id = (select auth.uid())
    or (school_id = private.current_user_school_id() and private.is_school_admin())
  );

create policy "users_insert_admin" on public.users
  for insert to authenticated
  with check (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "users_update_own" on public.users
  for update to authenticated
  using (auth_user_id = (select auth.uid()))
  with check (auth_user_id = (select auth.uid()));

create policy "users_update_admin" on public.users
  for update to authenticated
  using (school_id = private.current_user_school_id() and private.is_school_admin())
  with check (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "rules_select_school" on public.attendance_rules
  for select to authenticated
  using (school_id = private.current_user_school_id());

create policy "rules_insert_admin" on public.attendance_rules
  for insert to authenticated
  with check (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "rules_update_admin" on public.attendance_rules
  for update to authenticated
  using (school_id = private.current_user_school_id() and private.is_school_admin())
  with check (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "records_select_own_or_admin" on public.attendance_records
  for select to authenticated
  using (
    user_id = private.current_user_id()
    or (school_id = private.current_user_school_id() and private.is_school_admin())
  );

create policy "leave_select_own_or_admin" on public.leave_overrides
  for select to authenticated
  using (
    user_id = private.current_user_id()
    or (school_id = private.current_user_school_id() and private.is_school_admin())
  );

create policy "leave_insert_admin" on public.leave_overrides
  for insert to authenticated
  with check (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "leave_update_admin" on public.leave_overrides
  for update to authenticated
  using (school_id = private.current_user_school_id() and private.is_school_admin())
  with check (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "leave_delete_admin" on public.leave_overrides
  for delete to authenticated
  using (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "qr_tokens_select_admin" on public.qr_tokens
  for select to authenticated
  using (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "ai_summaries_select_admin" on public.ai_summaries
  for select to authenticated
  using (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "audit_logs_select_admin" on public.audit_logs
  for select to authenticated
  using (school_id = private.current_user_school_id() and private.is_school_admin());

create policy "audit_logs_insert_authenticated" on public.audit_logs
  for insert to authenticated
  with check (school_id = private.current_user_school_id() and user_id = private.current_user_id());
