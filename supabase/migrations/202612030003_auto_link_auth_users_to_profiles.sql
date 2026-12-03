-- Automatically link Supabase Auth accounts to pre-invited public.users rows by email
-- and flip account_status from 'Invited' -> 'Active' (FR-10).
create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.users
  set
    auth_user_id = new.id,
    account_status = 'Active',
    updated_at = now()
  where lower(email) = lower(new.email)
     or lower(personal_email) = lower(new.email);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_auth_user();
