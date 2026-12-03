-- ============================================================
-- Seed Demo School, Default Rules, Staff Directory & Sample Logs
-- Matches lib/state/app_state.dart mock directory for clean swap-in
-- ============================================================
do $$
declare
  v_school_id uuid;
  v_admin_id uuid;
  v_t01 uuid; v_t02 uuid; v_t03 uuid; v_t04 uuid; v_t05 uuid;
  v_t06 uuid; v_t07 uuid; v_t08 uuid;
  v_akp01 uuid; v_akp02 uuid; v_akp03 uuid; v_akp04 uuid; v_akp05 uuid;
begin
  insert into public.schools (name, latitude, longitude, radius_metres, qr_refresh_seconds)
  values ('Sekolah Kebangsaan Paya Mebi', 1.4412, 110.3347, 50, 3)
  returning id into v_school_id;

  insert into public.users (school_id, full_name, email, role, account_status)
  values (v_school_id, 'Puan Jariah', 'admin@moe-dl.edu.my', 'admin', 'Active')
  returning id into v_admin_id;

  insert into public.attendance_rules (school_id, role, late_after_min, grace_period_min, early_before_min, updated_by)
  values
    (v_school_id, 'teacher', 410, 5, 770, v_admin_id),
    (v_school_id, 'akp',     450, 5, 990, v_admin_id);

  insert into public.users (school_id, full_name, email, personal_email, role, account_status)
  values (v_school_id, 'Cikgu Zanibah', 'zanibah@moe-dl.edu.my', 'zanibah.kawi@gmail.com', 'teacher', 'Active')
  returning id into v_t01;

  insert into public.users (school_id, full_name, email, role, account_status)
  values (v_school_id, 'Cikgu Aina', 'aina@moe-dl.edu.my', 'teacher', 'Active')
  returning id into v_t02;

  insert into public.users (school_id, full_name, email, role, account_status)
  values (v_school_id, 'Cikgu Hafiz', 'hafiz@moe-dl.edu.my', 'teacher', 'Active')
  returning id into v_t03;

  insert into public.users (school_id, full_name, email, role, account_status)
  values (v_school_id, 'Cikgu Mei Ling', 'meiling@moe-dl.edu.my', 'teacher', 'Active')
  returning id into v_t04;

  insert into public.users (school_id, full_name, email, role, account_status)
  values (v_school_id, 'Cikgu Daud', 'daud@moe-dl.edu.my', 'teacher', 'Active')
  returning id into v_t05;

  insert into public.users (school_id, full_name, email, role, account_status)
  values (v_school_id, 'Cikgu Siti', 'siti@moe-dl.edu.my', 'teacher', 'Active')
  returning id into v_t06;

  insert into public.users (school_id, full_name, email, role, account_status)
  values (v_school_id, 'Cikgu Ramli', 'ramli@moe-dl.edu.my', 'teacher', 'Active')
  returning id into v_t07;

  insert into public.users (school_id, full_name, email, role, account_status)
  values (v_school_id, 'Cikgu Jamal', 'jamal@moe-dl.edu.my', 'teacher', 'Active')
  returning id into v_t08;

  insert into public.users (school_id, full_name, email, role, account_status)
  values
    (v_school_id, 'Cikgu Farah', 'farah@moe-dl.edu.my', 'teacher', 'Invited'),
    (v_school_id, 'Cikgu Nurul', 'nurul@moe-dl.edu.my', 'teacher', 'Invited');

  insert into public.users (school_id, full_name, email, role, akp_category, account_status)
  values (v_school_id, 'En. Hafiz', 'hafiz.it@gmail.com', 'akp', 'IT', 'Active')
  returning id into v_akp01;

  insert into public.users (school_id, full_name, email, role, akp_category, account_status)
  values (v_school_id, 'Cik Aisyah', 'aisyah.it@gmail.com', 'akp', 'IT', 'Active')
  returning id into v_akp02;

  insert into public.users (school_id, full_name, email, role, akp_category, account_status)
  values (v_school_id, 'Pn. Salmah', 'salmah.office@gmail.com', 'akp', 'Office', 'Active')
  returning id into v_akp03;

  insert into public.users (school_id, full_name, email, role, akp_category, account_status)
  values (v_school_id, 'En. Razak', 'razak.office@gmail.com', 'akp', 'Office', 'Active')
  returning id into v_akp04;

  insert into public.users (school_id, full_name, email, role, akp_category, account_status)
  values (v_school_id, 'En. Badrul', 'badrul.akp@gmail.com', 'akp', 'Other', 'Active')
  returning id into v_akp05;

  insert into public.users (school_id, full_name, email, role, akp_category, account_status)
  values (v_school_id, 'Pn. Liyana', 'liyana.akp@gmail.com', 'akp', 'Other', 'Invited');

  insert into public.attendance_records (school_id, user_id, attendance_date, check_in_at, check_out_at, is_late, is_early, distance_metres)
  values
    (v_school_id, v_t01, current_date, (current_date + time '06:42') at time zone 'Asia/Kuching', (current_date + time '13:05') at time zone 'Asia/Kuching', false, false, 12.4),
    (v_school_id, v_t02, current_date, (current_date + time '06:45') at time zone 'Asia/Kuching', (current_date + time '13:10') at time zone 'Asia/Kuching', false, false, 18.1),
    (v_school_id, v_t03, current_date, (current_date + time '07:05') at time zone 'Asia/Kuching', (current_date + time '13:00') at time zone 'Asia/Kuching', true,  false, 22.0),
    (v_school_id, v_t04, current_date, (current_date + time '06:58') at time zone 'Asia/Kuching', (current_date + time '13:02') at time zone 'Asia/Kuching', true,  false, 15.5),
    (v_school_id, v_t05, current_date, (current_date + time '06:44') at time zone 'Asia/Kuching', (current_date + time '12:30') at time zone 'Asia/Kuching', false, true,  19.8),
    (v_school_id, v_t06, current_date, (current_date + time '06:31') at time zone 'Asia/Kuching', (current_date + time '13:15') at time zone 'Asia/Kuching', false, false, 9.2),
    (v_school_id, v_t07, current_date, (current_date + time '06:35') at time zone 'Asia/Kuching', (current_date + time '13:00') at time zone 'Asia/Kuching', false, false, 11.0),
    (v_school_id, v_akp01, current_date, (current_date + time '07:28') at time zone 'Asia/Kuching', (current_date + time '16:35') at time zone 'Asia/Kuching', false, false, 14.3),
    (v_school_id, v_akp02, current_date, (current_date + time '07:36') at time zone 'Asia/Kuching', (current_date + time '16:40') at time zone 'Asia/Kuching', true,  false, 25.0),
    (v_school_id, v_akp03, current_date, (current_date + time '07:15') at time zone 'Asia/Kuching', (current_date + time '16:32') at time zone 'Asia/Kuching', false, false, 10.6),
    (v_school_id, v_akp04, current_date, (current_date + time '07:22') at time zone 'Asia/Kuching', (current_date + time '16:30') at time zone 'Asia/Kuching', false, false, 13.7),
    (v_school_id, v_akp05, current_date, (current_date + time '07:10') at time zone 'Asia/Kuching', (current_date + time '16:38') at time zone 'Asia/Kuching', false, false, 16.4);

  insert into public.leave_overrides (school_id, user_id, leave_date, reason, approved_by)
  values (v_school_id, v_t08, current_date, 'Official PPD Workshop (Out-station)', v_admin_id);
end $$;
