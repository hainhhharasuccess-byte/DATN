-- PolyTrack DATN · schema
create schema if not exists private;

-- ========== Người dùng ==========
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text not null default '',
  student_code text,
  app_role text not null default 'student' check (app_role in ('student', 'lecturer', 'admin')),
  created_at timestamptz not null default now()
);

-- Tự tạo profile khi có tài khoản mới
create or replace function private.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email, full_name)
  values (new.id, coalesce(new.email, ''), coalesce(new.raw_user_meta_data ->> 'full_name', split_part(coalesce(new.email, ''), '@', 1)))
  on conflict (id) do nothing;
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();

-- ========== Lớp mẫu (bộ môn soạn) ==========
create table public.frameworks (
  id bigint generated always as identity primary key,
  name text not null,
  description text not null default '',
  total_weeks int not null default 10,
  created_at timestamptz not null default now()
);

create table public.phases (
  id bigint generated always as identity primary key,
  framework_id bigint not null references public.frameworks (id) on delete cascade,
  code text not null,
  name text not null,
  start_week int not null,
  end_week int not null,
  gate_week int,
  weight text not null default '',
  deliverable text not null default '',
  gate text not null default '',
  unique (framework_id, code)
);

create table public.channel_roles (
  code text primary key,
  name text not null,
  description text not null default '',
  sort int not null default 0
);

create table public.task_templates (
  id bigint generated always as identity primary key,
  framework_id bigint not null references public.frameworks (id) on delete cascade,
  code text not null,
  week int not null check (week between 1 and 20),
  phase_code text not null,
  kind text not null check (kind in ('write', 'home', 'recurring')),
  -- TN, WEB, FB, SAN, TT = vai trò; ALL = mỗi thành viên một bản; NHOM = việc chung, giao trưởng nhóm
  role_code text not null,
  title text not null,
  start_day int not null default 1 check (start_day between 1 and 7),
  due_day int not null default 6 check (due_day between 1 and 7),
  output_hint text not null default '',
  reviewer text not null default 'leader' check (reviewer in ('leader', 'lecturer', 'none')),
  guide text not null default '',
  source text not null default '',
  unique (framework_id, code)
);
create index task_templates_framework_idx on public.task_templates (framework_id);

create table public.week_agendas (
  framework_id bigint not null references public.frameworks (id) on delete cascade,
  week int not null,
  agenda text not null default '',
  gate_note text not null default '',
  primary key (framework_id, week)
);

-- ========== Lớp thật (nhóm) ==========
create table public.groups (
  id bigint generated always as identity primary key,
  framework_id bigint not null references public.frameworks (id),
  name text not null,
  topic text not null default '',
  class_code text not null default '',
  lecturer_id uuid references public.profiles (id),
  start_date date not null,
  invite_code text not null unique,
  created_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now()
);
create index groups_lecturer_idx on public.groups (lecturer_id);

create table public.group_members (
  group_id bigint not null references public.groups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  is_leader boolean not null default false,
  roles text[] not null default '{}',
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);
create index group_members_user_idx on public.group_members (user_id);

create table public.tasks (
  id bigint generated always as identity primary key,
  group_id bigint not null references public.groups (id) on delete cascade,
  template_id bigint references public.task_templates (id) on delete set null,
  template_role text,
  phase_code text not null default '',
  week int,
  kind text not null default 'home',
  title text not null,
  description text not null default '',
  output_hint text not null default '',
  assignee_id uuid references public.profiles (id) on delete set null,
  start_date date not null,
  due_date date not null,
  status text not null default 'todo' check (status in ('todo', 'submitted', 'changes', 'done')),
  reviewer text not null default 'leader' check (reviewer in ('leader', 'lecturer', 'none')),
  source text not null default 'framework' check (source in ('framework', 'leader', 'lecturer', 'self')),
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  done_at timestamptz,
  unique (group_id, template_id, assignee_id)
);
create index tasks_group_idx on public.tasks (group_id);
create index tasks_assignee_due_idx on public.tasks (assignee_id, due_date);
create index tasks_template_idx on public.tasks (template_id);

create table public.submissions (
  id bigint generated always as identity primary key,
  task_id bigint not null references public.tasks (id) on delete cascade,
  user_id uuid not null references public.profiles (id),
  url text,
  note text not null default '',
  created_at timestamptz not null default now()
);
create index submissions_task_idx on public.submissions (task_id);
create index submissions_user_idx on public.submissions (user_id);

create table public.reviews (
  id bigint generated always as identity primary key,
  task_id bigint not null references public.tasks (id) on delete cascade,
  reviewer_id uuid not null references public.profiles (id),
  decision text not null check (decision in ('approved', 'changes')),
  comment text not null default '',
  created_at timestamptz not null default now()
);
create index reviews_task_idx on public.reviews (task_id);
create index reviews_reviewer_idx on public.reviews (reviewer_id);

create table public.checkins (
  id bigint generated always as identity primary key,
  group_id bigint not null references public.groups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  day date not null,
  yesterday text not null default '',
  today text not null default '',
  blockers text not null default '',
  created_at timestamptz not null default now(),
  unique (group_id, user_id, day)
);
create index checkins_user_idx on public.checkins (user_id);

create table public.comments (
  id bigint generated always as identity primary key,
  task_id bigint not null references public.tasks (id) on delete cascade,
  user_id uuid not null references public.profiles (id),
  body text not null,
  created_at timestamptz not null default now()
);
create index comments_task_idx on public.comments (task_id);
create index comments_user_idx on public.comments (user_id);

-- ========== RLS ==========
-- Mọi thao tác ghi đi qua hàm RPC (security definer) có kiểm tra quyền.
-- Client chỉ được đọc trực tiếp những gì mình được phép.
alter table public.profiles enable row level security;
alter table public.frameworks enable row level security;
alter table public.phases enable row level security;
alter table public.channel_roles enable row level security;
alter table public.task_templates enable row level security;
alter table public.week_agendas enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.tasks enable row level security;
alter table public.submissions enable row level security;
alter table public.reviews enable row level security;
alter table public.checkins enable row level security;
alter table public.comments enable row level security;

create or replace function private.can_see_group(gid bigint)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.group_members m where m.group_id = gid and m.user_id = (select auth.uid()))
      or exists (select 1 from public.groups g where g.id = gid and g.lecturer_id = (select auth.uid()))
      or exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.app_role = 'admin')
$$;

create policy "read templates" on public.frameworks for select to authenticated using (true);
create policy "read phases" on public.phases for select to authenticated using (true);
create policy "read roles" on public.channel_roles for select to authenticated using (true);
create policy "read task templates" on public.task_templates for select to authenticated using (true);
create policy "read agendas" on public.week_agendas for select to authenticated using (true);

create policy "read own or shared profile" on public.profiles for select to authenticated using (
  id = (select auth.uid())
  or exists (
    select 1 from public.group_members m
    where m.user_id = profiles.id and (select private.can_see_group(m.group_id))
  )
  or app_role in ('lecturer', 'admin')
);
create policy "read visible groups" on public.groups for select to authenticated using ((select private.can_see_group(id)));
create policy "read visible members" on public.group_members for select to authenticated using ((select private.can_see_group(group_id)));
create policy "read visible tasks" on public.tasks for select to authenticated using ((select private.can_see_group(group_id)));
create policy "read visible submissions" on public.submissions for select to authenticated using (
  exists (select 1 from public.tasks t where t.id = task_id and (select private.can_see_group(t.group_id))));
create policy "read visible reviews" on public.reviews for select to authenticated using (
  exists (select 1 from public.tasks t where t.id = task_id and (select private.can_see_group(t.group_id))));
create policy "read visible checkins" on public.checkins for select to authenticated using ((select private.can_see_group(group_id)));
create policy "read visible comments" on public.comments for select to authenticated using (
  exists (select 1 from public.tasks t where t.id = task_id and (select private.can_see_group(t.group_id))));

grant usage on schema public to anon, authenticated;
grant select on all tables in schema public to authenticated;
revoke insert, update, delete on all tables in schema public from anon, authenticated;
revoke all on all tables in schema public from anon;
grant usage on schema private to authenticated;
grant execute on function private.can_see_group(bigint) to authenticated;
