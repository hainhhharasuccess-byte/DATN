-- PolyTrack DATN · schema riêng "polytrack" (không đụng schema public)
create schema if not exists polytrack;
create schema if not exists polytrack_private;

-- ========== Người dùng ==========
create table polytrack.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text not null default '',
  student_code text,
  app_role text not null default 'student' check (app_role in ('student', 'lecturer', 'admin')),
  created_at timestamptz not null default now()
);

-- Tạo profile khi người dùng mở app lần đầu (gọi từ polytrack.me()).
-- Không gắn trigger lên auth.users vì project Supabase có thể dùng chung với app khác.
create or replace function polytrack_private.ensure_profile(p_uid uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into polytrack.profiles (id, email, full_name)
  select u.id, coalesce(u.email, ''), coalesce(u.raw_user_meta_data ->> 'full_name', split_part(coalesce(u.email, ''), '@', 1))
  from auth.users u where u.id = p_uid
  on conflict (id) do nothing;
end $$;

-- ========== Lớp mẫu (bộ môn soạn) ==========
create table polytrack.frameworks (
  id bigint generated always as identity primary key,
  name text not null,
  description text not null default '',
  total_weeks int not null default 10,
  created_at timestamptz not null default now()
);

create table polytrack.phases (
  id bigint generated always as identity primary key,
  framework_id bigint not null references polytrack.frameworks (id) on delete cascade,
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

create table polytrack.channel_roles (
  code text primary key,
  name text not null,
  description text not null default '',
  sort int not null default 0
);

create table polytrack.task_templates (
  id bigint generated always as identity primary key,
  framework_id bigint not null references polytrack.frameworks (id) on delete cascade,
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
create index task_templates_framework_idx on polytrack.task_templates (framework_id);

create table polytrack.week_agendas (
  framework_id bigint not null references polytrack.frameworks (id) on delete cascade,
  week int not null,
  agenda text not null default '',
  gate_note text not null default '',
  primary key (framework_id, week)
);

-- ========== Lớp thật (nhóm) ==========
create table polytrack.groups (
  id bigint generated always as identity primary key,
  framework_id bigint not null references polytrack.frameworks (id),
  name text not null,
  topic text not null default '',
  class_code text not null default '',
  lecturer_id uuid references polytrack.profiles (id),
  start_date date not null,
  invite_code text not null unique,
  created_by uuid not null references polytrack.profiles (id),
  created_at timestamptz not null default now()
);
create index groups_lecturer_idx on polytrack.groups (lecturer_id);

create table polytrack.group_members (
  group_id bigint not null references polytrack.groups (id) on delete cascade,
  user_id uuid not null references polytrack.profiles (id) on delete cascade,
  is_leader boolean not null default false,
  roles text[] not null default '{}',
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);
create index group_members_user_idx on polytrack.group_members (user_id);

create table polytrack.tasks (
  id bigint generated always as identity primary key,
  group_id bigint not null references polytrack.groups (id) on delete cascade,
  template_id bigint references polytrack.task_templates (id) on delete set null,
  template_role text,
  phase_code text not null default '',
  week int,
  kind text not null default 'home',
  title text not null,
  description text not null default '',
  output_hint text not null default '',
  assignee_id uuid references polytrack.profiles (id) on delete set null,
  start_date date not null,
  due_date date not null,
  status text not null default 'todo' check (status in ('todo', 'submitted', 'changes', 'done')),
  reviewer text not null default 'leader' check (reviewer in ('leader', 'lecturer', 'none')),
  source text not null default 'framework' check (source in ('framework', 'leader', 'lecturer', 'self')),
  created_by uuid references polytrack.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  done_at timestamptz,
  unique (group_id, template_id, assignee_id)
);
create index tasks_group_idx on polytrack.tasks (group_id);
create index tasks_assignee_due_idx on polytrack.tasks (assignee_id, due_date);
create index tasks_template_idx on polytrack.tasks (template_id);

create table polytrack.submissions (
  id bigint generated always as identity primary key,
  task_id bigint not null references polytrack.tasks (id) on delete cascade,
  user_id uuid not null references polytrack.profiles (id),
  url text,
  note text not null default '',
  created_at timestamptz not null default now()
);
create index submissions_task_idx on polytrack.submissions (task_id);
create index submissions_user_idx on polytrack.submissions (user_id);

create table polytrack.reviews (
  id bigint generated always as identity primary key,
  task_id bigint not null references polytrack.tasks (id) on delete cascade,
  reviewer_id uuid not null references polytrack.profiles (id),
  decision text not null check (decision in ('approved', 'changes')),
  comment text not null default '',
  created_at timestamptz not null default now()
);
create index reviews_task_idx on polytrack.reviews (task_id);
create index reviews_reviewer_idx on polytrack.reviews (reviewer_id);

create table polytrack.checkins (
  id bigint generated always as identity primary key,
  group_id bigint not null references polytrack.groups (id) on delete cascade,
  user_id uuid not null references polytrack.profiles (id) on delete cascade,
  day date not null,
  yesterday text not null default '',
  today text not null default '',
  blockers text not null default '',
  created_at timestamptz not null default now(),
  unique (group_id, user_id, day)
);
create index checkins_user_idx on polytrack.checkins (user_id);

create table polytrack.comments (
  id bigint generated always as identity primary key,
  task_id bigint not null references polytrack.tasks (id) on delete cascade,
  user_id uuid not null references polytrack.profiles (id),
  body text not null,
  created_at timestamptz not null default now()
);
create index comments_task_idx on polytrack.comments (task_id);
create index comments_user_idx on polytrack.comments (user_id);

-- ========== RLS ==========
-- Mọi thao tác ghi đi qua hàm RPC (security definer) có kiểm tra quyền.
-- Client chỉ được đọc trực tiếp những gì mình được phép.
alter table polytrack.profiles enable row level security;
alter table polytrack.frameworks enable row level security;
alter table polytrack.phases enable row level security;
alter table polytrack.channel_roles enable row level security;
alter table polytrack.task_templates enable row level security;
alter table polytrack.week_agendas enable row level security;
alter table polytrack.groups enable row level security;
alter table polytrack.group_members enable row level security;
alter table polytrack.tasks enable row level security;
alter table polytrack.submissions enable row level security;
alter table polytrack.reviews enable row level security;
alter table polytrack.checkins enable row level security;
alter table polytrack.comments enable row level security;

create or replace function polytrack_private.can_see_group(gid bigint)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from polytrack.group_members m where m.group_id = gid and m.user_id = (select auth.uid()))
      or exists (select 1 from polytrack.groups g where g.id = gid and g.lecturer_id = (select auth.uid()))
      or exists (select 1 from polytrack.profiles p where p.id = (select auth.uid()) and p.app_role = 'admin')
$$;

create policy "read templates" on polytrack.frameworks for select to authenticated using (true);
create policy "read phases" on polytrack.phases for select to authenticated using (true);
create policy "read roles" on polytrack.channel_roles for select to authenticated using (true);
create policy "read task templates" on polytrack.task_templates for select to authenticated using (true);
create policy "read agendas" on polytrack.week_agendas for select to authenticated using (true);

create policy "read own or shared profile" on polytrack.profiles for select to authenticated using (
  id = (select auth.uid())
  or exists (
    select 1 from polytrack.group_members m
    where m.user_id = profiles.id and (select polytrack_private.can_see_group(m.group_id))
  )
  or app_role in ('lecturer', 'admin')
);
create policy "read visible groups" on polytrack.groups for select to authenticated using ((select polytrack_private.can_see_group(id)));
create policy "read visible members" on polytrack.group_members for select to authenticated using ((select polytrack_private.can_see_group(group_id)));
create policy "read visible tasks" on polytrack.tasks for select to authenticated using ((select polytrack_private.can_see_group(group_id)));
create policy "read visible submissions" on polytrack.submissions for select to authenticated using (
  exists (select 1 from polytrack.tasks t where t.id = task_id and (select polytrack_private.can_see_group(t.group_id))));
create policy "read visible reviews" on polytrack.reviews for select to authenticated using (
  exists (select 1 from polytrack.tasks t where t.id = task_id and (select polytrack_private.can_see_group(t.group_id))));
create policy "read visible checkins" on polytrack.checkins for select to authenticated using ((select polytrack_private.can_see_group(group_id)));
create policy "read visible comments" on polytrack.comments for select to authenticated using (
  exists (select 1 from polytrack.tasks t where t.id = task_id and (select polytrack_private.can_see_group(t.group_id))));

grant usage on schema polytrack to anon, authenticated;
grant select on all tables in schema polytrack to authenticated;
revoke insert, update, delete on all tables in schema polytrack from anon, authenticated;
revoke all on all tables in schema polytrack from anon;
grant usage on schema polytrack_private to authenticated;
grant execute on function polytrack_private.can_see_group(bigint) to authenticated;
