-- Gán sẵn vai trò theo email: người dùng mới đăng nhập lần đầu sẽ nhận vai trò này.
create table if not exists polytrack_private.role_grants (
  email text primary key check (email = lower(email)),
  app_role text not null check (app_role in ('student', 'lecturer', 'admin')),
  created_at timestamptz not null default now()
);
alter table polytrack_private.role_grants enable row level security;

create or replace function polytrack_private.ensure_profile(p_uid uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into polytrack.profiles (id, email, full_name, app_role)
  select u.id, coalesce(u.email, ''),
         coalesce(u.raw_user_meta_data ->> 'full_name', split_part(coalesce(u.email, ''), '@', 1)),
         coalesce((select g.app_role from polytrack_private.role_grants g where g.email = lower(u.email)), 'student')
  from auth.users u where u.id = p_uid
  on conflict (id) do nothing;
end $$;

-- Ví dụ: insert into polytrack_private.role_grants (email, app_role) values ('gv@fpt.edu.vn', 'lecturer');
