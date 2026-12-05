-- Enable Supabase Realtime broadcasts for live Admin Dashboard (FR-06)
alter publication supabase_realtime add table public.attendance_records;

-- Allow School Administrators to delete staff accounts within their own school
create policy "users_delete_admin" on public.users
  for delete to authenticated
  using (
    school_id = private.current_user_school_id()
    and private.is_school_admin()
  );
