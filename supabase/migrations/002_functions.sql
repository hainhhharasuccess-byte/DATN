-- PolyTrack DATN · hàm nghiệp vụ (RPC). Mọi hàm trả jsonb, kiểm tra quyền bên trong.

-- Ngày "hôm nay" theo giờ Việt Nam. Chế độ demo có thể đặt app.today để tua thời gian.
create or replace function polytrack_private.today()
returns date language sql stable set search_path = '' as $$
  select coalesce(nullif(current_setting('app.today', true), '')::date,
                  (now() at time zone 'Asia/Ho_Chi_Minh')::date)
$$;

create or replace function polytrack_private.uid_required()
returns uuid language plpgsql stable set search_path = '' as $$
declare v uuid := auth.uid();
begin
  if v is null then raise exception 'Chưa đăng nhập' using errcode = '28000'; end if;
  return v;
end $$;

create or replace function polytrack_private.is_leader(gid bigint, uid uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from polytrack.group_members where group_id = gid and user_id = uid and is_leader)
$$;

create or replace function polytrack_private.is_lecturer_of(gid bigint, uid uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from polytrack.groups where id = gid and lecturer_id = uid)
      or exists (select 1 from polytrack.profiles where id = uid and app_role = 'admin')
$$;

create or replace function polytrack_private.is_member(gid bigint, uid uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from polytrack.group_members where group_id = gid and user_id = uid)
$$;

create or replace function polytrack_private.week_of(gid bigint, d date)
returns int language sql stable security definer set search_path = '' as $$
  select greatest(1, ((d - g.start_date) / 7) + 1) from polytrack.groups g where g.id = gid
$$;

create or replace function polytrack_private.task_json(t polytrack.tasks)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'id', t.id, 'group_id', t.group_id, 'title', t.title, 'description', t.description,
    'output_hint', t.output_hint, 'kind', t.kind, 'week', t.week, 'phase_code', t.phase_code,
    'assignee_id', t.assignee_id,
    'assignee_name', (select p.full_name from polytrack.profiles p where p.id = t.assignee_id),
    'start_date', t.start_date, 'due_date', t.due_date, 'status', t.status,
    'reviewer', t.reviewer, 'source', t.source, 'template_role', t.template_role,
    'overdue_days', case when t.status <> 'done' and t.due_date < polytrack_private.today() then polytrack_private.today() - t.due_date else 0 end,
    'last_url', (select s.url from polytrack.submissions s where s.task_id = t.id order by s.id desc limit 1)
  )
$$;

-- ---------- Hồ sơ ----------
create or replace function polytrack.me()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required();
begin
  perform polytrack_private.ensure_profile(uid);
  return jsonb_build_object(
    'profile', (select to_jsonb(p) from polytrack.profiles p where p.id = uid),
    'today', polytrack_private.today(),
    'groups', coalesce((
      select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'topic', g.topic, 'is_leader', m.is_leader, 'roles', m.roles) order by g.id)
      from polytrack.group_members m join polytrack.groups g on g.id = m.group_id where m.user_id = uid), '[]'::jsonb),
    'lecturing', (select count(*) from polytrack.groups g where g.lecturer_id = uid)
  );
end $$;

create or replace function polytrack.update_profile(p_full_name text, p_student_code text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required();
begin
  update polytrack.profiles set full_name = trim(p_full_name), student_code = nullif(trim(p_student_code), '') where id = uid;
  return polytrack.me();
end $$;

-- ---------- Nhóm ----------
create or replace function polytrack.create_group(p_name text, p_topic text, p_class_code text, p_start_date date, p_framework_id bigint default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); gid bigint; fw bigint; code text;
begin
  if coalesce(trim(p_name), '') = '' then raise exception 'Cần tên nhóm'; end if;
  fw := coalesce(p_framework_id, (select min(id) from polytrack.frameworks));
  loop
    code := upper(substr(md5(random()::text), 1, 6));
    exit when not exists (select 1 from polytrack.groups where invite_code = code);
  end loop;
  insert into polytrack.groups (framework_id, name, topic, class_code, start_date, invite_code, created_by)
  values (fw, trim(p_name), coalesce(p_topic, ''), coalesce(p_class_code, ''), p_start_date, code, uid)
  returning id into gid;
  insert into polytrack.group_members (group_id, user_id, is_leader, roles) values (gid, uid, true, array['TN']);
  return jsonb_build_object('id', gid, 'invite_code', code);
end $$;

-- Sinh viên nhập mã → vào nhóm. Giảng viên nhập mã → nhận hướng dẫn nhóm.
create or replace function polytrack.join_group(p_code text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); g polytrack.groups; r text;
begin
  select * into g from polytrack.groups where invite_code = upper(trim(p_code));
  if g.id is null then raise exception 'Mã mời không đúng'; end if;
  select app_role into r from polytrack.profiles where id = uid;
  if r in ('lecturer', 'admin') then
    update polytrack.groups set lecturer_id = uid where id = g.id;
    return jsonb_build_object('id', g.id, 'as', 'lecturer');
  end if;
  insert into polytrack.group_members (group_id, user_id) values (g.id, uid) on conflict do nothing;
  return jsonb_build_object('id', g.id, 'as', 'member');
end $$;

create or replace function polytrack.set_member(p_group_id bigint, p_user_id uuid, p_roles text[], p_is_leader boolean default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required();
begin
  if not (polytrack_private.is_leader(p_group_id, uid) or polytrack_private.is_lecturer_of(p_group_id, uid)) then
    raise exception 'Chỉ trưởng nhóm hoặc giảng viên được phân vai';
  end if;
  if exists (select 1 from unnest(p_roles) r where r not in (select code from polytrack.channel_roles)) then
    raise exception 'Vai trò không hợp lệ';
  end if;
  update polytrack.group_members
     set roles = p_roles, is_leader = coalesce(p_is_leader, is_leader)
   where group_id = p_group_id and user_id = p_user_id;
  if not found then raise exception 'Không thấy thành viên'; end if;
  if not exists (select 1 from polytrack.group_members where group_id = p_group_id and is_leader) then
    raise exception 'Nhóm phải có ít nhất 1 trưởng nhóm';
  end if;
  return jsonb_build_object('ok', true);
end $$;

create or replace function polytrack.remove_member(p_group_id bigint, p_user_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); lead uuid;
begin
  if not (polytrack_private.is_leader(p_group_id, uid) or polytrack_private.is_lecturer_of(p_group_id, uid)) then
    raise exception 'Không có quyền';
  end if;
  delete from polytrack.group_members where group_id = p_group_id and user_id = p_user_id and not is_leader;
  select user_id into lead from polytrack.group_members where group_id = p_group_id and is_leader order by joined_at limit 1;
  update polytrack.tasks set assignee_id = lead, updated_at = now()
   where group_id = p_group_id and assignee_id = p_user_id and status <> 'done';
  return jsonb_build_object('ok', true);
end $$;

-- Sinh việc từ khung ASM theo vai trò. Chạy lại an toàn: thêm việc thiếu,
-- giao lại việc chưa bắt đầu (todo) khi đổi vai trò.
create or replace function polytrack.generate_tasks(p_group_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := polytrack_private.uid_required(); g polytrack.groups; lead uuid; t record; who uuid;
  m record; ins int := 0; moved int := 0; s date; d date;
begin
  if not (polytrack_private.is_leader(p_group_id, uid) or polytrack_private.is_lecturer_of(p_group_id, uid)) then
    raise exception 'Chỉ trưởng nhóm hoặc giảng viên được sinh việc';
  end if;
  select * into g from polytrack.groups where id = p_group_id;
  select user_id into lead from polytrack.group_members where group_id = p_group_id and is_leader order by joined_at limit 1;

  for t in select * from polytrack.task_templates where framework_id = g.framework_id and kind <> 'recurring' order by week, id loop
    s := g.start_date + (t.week - 1) * 7 + (t.start_day - 1);
    d := g.start_date + (t.week - 1) * 7 + (t.due_day - 1);
    if t.role_code = 'ALL' then
      for m in select user_id from polytrack.group_members where group_id = p_group_id loop
        insert into polytrack.tasks (group_id, template_id, template_role, phase_code, week, kind, title, description, output_hint,
                                  assignee_id, start_date, due_date, reviewer, source)
        values (p_group_id, t.id, t.role_code, t.phase_code, t.week, t.kind, t.title, t.guide, t.output_hint,
                m.user_id, s, d, t.reviewer, 'framework')
        on conflict (group_id, template_id, assignee_id) do nothing;
        if found then ins := ins + 1; end if;
      end loop;
    else
      if t.role_code in ('TN', 'NHOM') then
        who := lead;
      else
        select user_id into who from polytrack.group_members
         where group_id = p_group_id and t.role_code = any (roles) order by is_leader, joined_at limit 1;
        who := coalesce(who, lead);
      end if;
      if exists (select 1 from polytrack.tasks where group_id = p_group_id and template_id = t.id) then
        update polytrack.tasks set assignee_id = who, updated_at = now()
         where group_id = p_group_id and template_id = t.id and status = 'todo' and source = 'framework'
           and assignee_id is distinct from who
           and not (t.role_code = 'NHOM' and assignee_id in (select user_id from polytrack.group_members where group_id = p_group_id));
        if found then moved := moved + 1; end if;
      else
        insert into polytrack.tasks (group_id, template_id, template_role, phase_code, week, kind, title, description, output_hint,
                                  assignee_id, start_date, due_date, reviewer, source)
        values (p_group_id, t.id, t.role_code, t.phase_code, t.week, t.kind, t.title, t.guide, t.output_hint,
                who, s, d, t.reviewer, 'framework');
        ins := ins + 1;
      end if;
    end if;
  end loop;
  return jsonb_build_object('created', ins, 'reassigned', moved);
end $$;

-- ---------- Việc ----------
create or replace function polytrack.add_task(p_group_id bigint, p_title text, p_description text, p_assignee uuid, p_due_date date, p_reviewer text default 'leader', p_start_date date default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); src text; tid bigint;
begin
  if coalesce(trim(p_title), '') = '' then raise exception 'Cần tên việc'; end if;
  if polytrack_private.is_lecturer_of(p_group_id, uid) then src := 'lecturer';
  elsif polytrack_private.is_leader(p_group_id, uid) then src := 'leader';
  elsif polytrack_private.is_member(p_group_id, uid) then
    src := 'self';
    if p_assignee is distinct from uid then raise exception 'Thành viên chỉ tự thêm việc cho mình'; end if;
  else raise exception 'Không có quyền'; end if;
  if not polytrack_private.is_member(p_group_id, p_assignee) then raise exception 'Người nhận không thuộc nhóm'; end if;
  insert into polytrack.tasks (group_id, phase_code, week, kind, title, description, assignee_id, start_date, due_date, reviewer, source, created_by)
  values (p_group_id, '', polytrack_private.week_of(p_group_id, p_due_date), 'custom', trim(p_title), coalesce(p_description, ''), p_assignee,
          coalesce(p_start_date, least(polytrack_private.today(), p_due_date)), p_due_date,
          case when p_reviewer in ('leader', 'lecturer', 'none') then p_reviewer else 'leader' end, src, uid)
  returning id into tid;
  return jsonb_build_object('id', tid);
end $$;

create or replace function polytrack.reassign_task(p_task_id bigint, p_assignee uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); t polytrack.tasks;
begin
  select * into t from polytrack.tasks where id = p_task_id;
  if not (polytrack_private.is_leader(t.group_id, uid) or polytrack_private.is_lecturer_of(t.group_id, uid)) then raise exception 'Không có quyền'; end if;
  if not polytrack_private.is_member(t.group_id, p_assignee) then raise exception 'Người nhận không thuộc nhóm'; end if;
  update polytrack.tasks set assignee_id = p_assignee, updated_at = now() where id = p_task_id;
  return jsonb_build_object('ok', true);
end $$;

create or replace function polytrack.submit_task(p_task_id bigint, p_url text, p_note text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); t polytrack.tasks; new_status text;
begin
  select * into t from polytrack.tasks where id = p_task_id;
  if t.id is null then raise exception 'Không thấy việc'; end if;
  if not (t.assignee_id = uid or polytrack_private.is_leader(t.group_id, uid)) then raise exception 'Chỉ người được giao mới nộp được'; end if;
  if t.reviewer <> 'none' and coalesce(trim(p_url), '') = '' and coalesce(trim(p_note), '') = '' then
    raise exception 'Cần link kết quả hoặc mô tả đã làm gì';
  end if;
  insert into polytrack.submissions (task_id, user_id, url, note) values (p_task_id, uid, nullif(trim(p_url), ''), coalesce(p_note, ''));
  new_status := case when t.reviewer = 'none' then 'done' else 'submitted' end;
  update polytrack.tasks set status = new_status, updated_at = now(),
         done_at = case when new_status = 'done' then now() else null end
   where id = p_task_id;
  return jsonb_build_object('status', new_status);
end $$;

create or replace function polytrack.review_task(p_task_id bigint, p_decision text, p_comment text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); t polytrack.tasks;
begin
  select * into t from polytrack.tasks where id = p_task_id;
  if p_decision not in ('approved', 'changes') then raise exception 'Quyết định không hợp lệ'; end if;
  if t.reviewer = 'lecturer' and not polytrack_private.is_lecturer_of(t.group_id, uid) then
    raise exception 'Việc này do giảng viên duyệt';
  end if;
  if t.reviewer = 'leader' and not (polytrack_private.is_leader(t.group_id, uid) or polytrack_private.is_lecturer_of(t.group_id, uid)) then
    raise exception 'Việc này do trưởng nhóm duyệt';
  end if;
  if p_decision = 'changes' and coalesce(trim(p_comment), '') = '' then raise exception 'Cần nhận xét khi yêu cầu sửa'; end if;
  insert into polytrack.reviews (task_id, reviewer_id, decision, comment) values (p_task_id, uid, p_decision, coalesce(p_comment, ''));
  update polytrack.tasks set status = case when p_decision = 'approved' then 'done' else 'changes' end,
         done_at = case when p_decision = 'approved' then now() else null end, updated_at = now()
   where id = p_task_id;
  return jsonb_build_object('ok', true);
end $$;

create or replace function polytrack.add_comment(p_task_id bigint, p_body text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); gid bigint;
begin
  select group_id into gid from polytrack.tasks where id = p_task_id;
  if not (polytrack_private.is_member(gid, uid) or polytrack_private.is_lecturer_of(gid, uid)) then raise exception 'Không có quyền'; end if;
  if coalesce(trim(p_body), '') = '' then raise exception 'Bình luận trống'; end if;
  insert into polytrack.comments (task_id, user_id, body) values (p_task_id, uid, trim(p_body));
  return jsonb_build_object('ok', true);
end $$;

create or replace function polytrack.task_detail(p_task_id bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); t polytrack.tasks;
begin
  select * into t from polytrack.tasks where id = p_task_id;
  if t.id is null or not (polytrack_private.is_member(t.group_id, uid) or polytrack_private.is_lecturer_of(t.group_id, uid)) then
    raise exception 'Không thấy việc';
  end if;
  return polytrack_private.task_json(t) || jsonb_build_object(
    'source_note', (select tt.source from polytrack.task_templates tt where tt.id = t.template_id),
    'can_submit', t.assignee_id = uid or polytrack_private.is_leader(t.group_id, uid),
    'can_review', t.status = 'submitted' and (
        (t.reviewer = 'leader' and (polytrack_private.is_leader(t.group_id, uid) or polytrack_private.is_lecturer_of(t.group_id, uid)))
     or (t.reviewer = 'lecturer' and polytrack_private.is_lecturer_of(t.group_id, uid))),
    'submissions', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'url', s.url, 'note', s.note, 'created_at', s.created_at,
                     'by', (select full_name from polytrack.profiles where id = s.user_id)) order by s.id desc)
                     from polytrack.submissions s where s.task_id = t.id), '[]'::jsonb),
    'reviews', coalesce((select jsonb_agg(jsonb_build_object('decision', r.decision, 'comment', r.comment, 'created_at', r.created_at,
                     'by', (select full_name from polytrack.profiles where id = r.reviewer_id)) order by r.id desc)
                     from polytrack.reviews r where r.task_id = t.id), '[]'::jsonb),
    'comments', coalesce((select jsonb_agg(jsonb_build_object('body', c.body, 'created_at', c.created_at,
                     'by', (select full_name from polytrack.profiles where id = c.user_id)) order by c.id)
                     from polytrack.comments c where c.task_id = t.id), '[]'::jsonb)
  );
end $$;

-- ---------- Check-in ----------
create or replace function polytrack.save_checkin(p_group_id bigint, p_yesterday text, p_today text, p_blockers text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required();
begin
  if not polytrack_private.is_member(p_group_id, uid) then raise exception 'Không thuộc nhóm'; end if;
  insert into polytrack.checkins (group_id, user_id, day, yesterday, today, blockers)
  values (p_group_id, uid, polytrack_private.today(), coalesce(p_yesterday, ''), coalesce(p_today, ''), coalesce(p_blockers, ''))
  on conflict (group_id, user_id, day) do update
    set yesterday = excluded.yesterday, today = excluded.today, blockers = excluded.blockers, created_at = now();
  return jsonb_build_object('ok', true);
end $$;

-- ---------- Màn "Hôm nay" ----------
create or replace function polytrack.today_view(p_group_id bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); g polytrack.groups; d date := polytrack_private.today(); w int; ph record;
begin
  if not polytrack_private.is_member(p_group_id, uid) then raise exception 'Không thuộc nhóm'; end if;
  select * into g from polytrack.groups where id = p_group_id;
  w := polytrack_private.week_of(p_group_id, d);
  select * into ph from polytrack.phases where framework_id = g.framework_id and w between start_week and end_week order by start_week desc limit 1;
  return jsonb_build_object(
    'today', d, 'week', w,
    'group', jsonb_build_object('id', g.id, 'name', g.name, 'topic', g.topic, 'invite_code', g.invite_code, 'start_date', g.start_date),
    'phase', case when ph.id is null then null else jsonb_build_object('code', ph.code, 'name', ph.name, 'gate_week', ph.gate_week, 'weight', ph.weight,
              'gate_date', g.start_date + (ph.gate_week - 1) * 7) end,
    'agenda', (select jsonb_build_object('week', a.week, 'agenda', a.agenda, 'gate_note', a.gate_note) from polytrack.week_agendas a
                where a.framework_id = g.framework_id
                  and a.week = case when d <= g.start_date + (w - 1) * 7 then w else w + 1 end),
    'next_meeting', case when d <= g.start_date + (w - 1) * 7 then g.start_date + (w - 1) * 7 else g.start_date + w * 7 end,
    'tasks', coalesce((select jsonb_agg(polytrack_private.task_json(t) order by (t.status = 'changes') desc, t.due_date, t.id)
                        from polytrack.tasks t
                       where t.group_id = p_group_id and t.assignee_id = uid and t.status <> 'done' and t.start_date <= d), '[]'::jsonb),
    'upcoming', coalesce((select jsonb_agg(polytrack_private.task_json(t) order by t.start_date, t.id)
                        from polytrack.tasks t
                       where t.group_id = p_group_id and t.assignee_id = uid and t.status <> 'done' and t.start_date > d and t.start_date <= d + 7), '[]'::jsonb),
    'done_today', (select count(*) from polytrack.tasks t where t.group_id = p_group_id and t.assignee_id = uid and t.status = 'done'
                    and (t.done_at at time zone 'Asia/Ho_Chi_Minh')::date = d),
    'my_progress', (select jsonb_build_object('done', count(*) filter (where status = 'done'), 'due', count(*) filter (where due_date <= d), 'done_due', count(*) filter (where status = 'done' and due_date <= d), 'total', count(*))
                    from polytrack.tasks where group_id = p_group_id and assignee_id = uid),
    'checkin', (select jsonb_build_object('yesterday', c.yesterday, 'today', c.today, 'blockers', c.blockers)
                  from polytrack.checkins c where c.group_id = p_group_id and c.user_id = uid and c.day = d),
    'to_review', case when polytrack_private.is_leader(p_group_id, uid) then
                   (select count(*) from polytrack.tasks where group_id = p_group_id and status = 'submitted' and reviewer = 'leader') else 0 end
  );
end $$;

-- ---------- Bảng nhóm (trưởng nhóm, GV) ----------
create or replace function polytrack.group_board(p_group_id bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); g polytrack.groups; d date := polytrack_private.today();
begin
  if not (polytrack_private.is_member(p_group_id, uid) or polytrack_private.is_lecturer_of(p_group_id, uid)) then raise exception 'Không có quyền'; end if;
  select * into g from polytrack.groups where id = p_group_id;
  return jsonb_build_object(
    'today', d, 'week', polytrack_private.week_of(p_group_id, d),
    'group', jsonb_build_object('id', g.id, 'name', g.name, 'topic', g.topic, 'class_code', g.class_code, 'invite_code', g.invite_code,
             'start_date', g.start_date, 'lecturer', (select full_name from polytrack.profiles where id = g.lecturer_id)),
    'is_leader', polytrack_private.is_leader(p_group_id, uid),
    'is_lecturer', polytrack_private.is_lecturer_of(p_group_id, uid),
    'roles', (select jsonb_agg(to_jsonb(r) order by r.sort) from polytrack.channel_roles r),
    'phases', (select jsonb_agg(jsonb_build_object('code', p.code, 'name', p.name, 'start_week', p.start_week, 'end_week', p.end_week,
                 'gate_week', p.gate_week, 'weight', p.weight, 'deliverable', p.deliverable) order by p.start_week)
               from polytrack.phases p where p.framework_id = g.framework_id),
    'members', coalesce((select jsonb_agg(jsonb_build_object(
          'user_id', m.user_id, 'name', p.full_name, 'email', p.email, 'student_code', p.student_code,
          'is_leader', m.is_leader, 'roles', m.roles,
          'done', (select count(*) from polytrack.tasks t where t.group_id = g.id and t.assignee_id = m.user_id and t.status = 'done'),
          'due', (select count(*) from polytrack.tasks t where t.group_id = g.id and t.assignee_id = m.user_id and t.due_date <= d),
          'total', (select count(*) from polytrack.tasks t where t.group_id = g.id and t.assignee_id = m.user_id),
          'overdue', (select count(*) from polytrack.tasks t where t.group_id = g.id and t.assignee_id = m.user_id and t.status <> 'done' and t.due_date < d),
          'last_active', greatest(
             (select max(c.day) from polytrack.checkins c where c.group_id = g.id and c.user_id = m.user_id),
             (select max((s.created_at at time zone 'Asia/Ho_Chi_Minh')::date) from polytrack.submissions s join polytrack.tasks t on t.id = s.task_id
               where t.group_id = g.id and s.user_id = m.user_id)),
          'checkin', (select jsonb_build_object('yesterday', c.yesterday, 'today', c.today, 'blockers', c.blockers, 'day', c.day)
                        from polytrack.checkins c where c.group_id = g.id and c.user_id = m.user_id order by c.day desc limit 1)
        ) order by m.is_leader desc, m.joined_at)
        from polytrack.group_members m join polytrack.profiles p on p.id = m.user_id where m.group_id = g.id), '[]'::jsonb),
    'tasks', coalesce((select jsonb_agg(polytrack_private.task_json(t) order by t.week nulls last, t.due_date, t.id)
                        from polytrack.tasks t where t.group_id = g.id), '[]'::jsonb)
  );
end $$;

-- ---------- Dashboard giảng viên ----------
create or replace function polytrack.lecturer_overview()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); d date := polytrack_private.today(); is_admin boolean;
begin
  select app_role = 'admin' into is_admin from polytrack.profiles where id = uid;
  if not exists (select 1 from polytrack.profiles where id = uid and app_role in ('lecturer', 'admin')) then
    raise exception 'Chỉ dành cho giảng viên';
  end if;
  return jsonb_build_object('today', d, 'groups', coalesce((
    select jsonb_agg(x order by x->>'risk_rank', (x->>'gap')::int desc) from (
      select jsonb_build_object(
        'id', g.id, 'name', g.name, 'topic', g.topic, 'class_code', g.class_code, 'invite_code', g.invite_code,
        'week', polytrack_private.week_of(g.id, d),
        'phase', (select p.name from polytrack.phases p where p.framework_id = g.framework_id
                   and polytrack_private.week_of(g.id, d) between p.start_week and p.end_week order by p.start_week desc limit 1),
        'members', (select count(*) from polytrack.group_members m where m.group_id = g.id),
        'total', s.total, 'due', s.due, 'done', s.done,
        'expected_pct', case when s.total = 0 then 0 else round(100.0 * s.due / s.total) end,
        'done_pct', case when s.total = 0 then 0 else round(100.0 * s.done / s.total) end,
        'gap', case when s.total = 0 then 0 else round(100.0 * (s.due - s.done_due) / s.total) end,
        'overdue', s.overdue, 'overdue_3', s.overdue3,
        'n_weeks', (select max(p.end_week) from polytrack.phases p where p.framework_id = g.framework_id),
        'weeks', (select coalesce(jsonb_agg(jsonb_build_object('w', wk.week, 'total', wk.total, 'done', wk.done, 'late', wk.late) order by wk.week), '[]'::jsonb)
                  from (select t.week, count(*) as total, count(*) filter (where t.status = 'done') as done,
                               count(*) filter (where t.status <> 'done' and t.due_date < d) as late
                        from polytrack.tasks t where t.group_id = g.id and t.week is not null group by t.week) wk),
        'checked_today', (select count(distinct c.user_id) from polytrack.checkins c where c.group_id = g.id and c.day = d),
        'blockers', (select coalesce(jsonb_agg(jsonb_build_object('name', p.full_name, 'text', c.blockers, 'day', c.day) order by c.day desc), '[]'::jsonb)
                     from polytrack.checkins c join polytrack.profiles p on p.id = c.user_id
                     where c.group_id = g.id and c.day >= d - 2 and coalesce(c.blockers, '') <> ''),
        'pending_review', (select count(*) from polytrack.tasks t where t.group_id = g.id and t.status = 'submitted' and t.reviewer = 'lecturer'),
        'silent', (select count(*) from polytrack.group_members m where m.group_id = g.id
                    and coalesce(greatest(
                      (select max(c.day) from polytrack.checkins c where c.group_id = g.id and c.user_id = m.user_id),
                      (select max((sb.created_at at time zone 'Asia/Ho_Chi_Minh')::date) from polytrack.submissions sb join polytrack.tasks t on t.id = sb.task_id
                        where t.group_id = g.id and sb.user_id = m.user_id),
                      (m.joined_at at time zone 'Asia/Ho_Chi_Minh')::date), d) <= d - 3),
        'risk_rank', case
            when s.overdue3 > 0 or (s.total > 0 and 100.0 * (s.due - s.done_due) / s.total > 20) then '0'
            when s.overdue > 0 or (s.total > 0 and 100.0 * (s.due - s.done_due) / s.total > 10) then '1'
            else '2' end
      ) as x
      from polytrack.groups g
      cross join lateral (
        select count(*) as total,
               count(*) filter (where t.due_date <= d) as due,
               count(*) filter (where t.status = 'done') as done,
               count(*) filter (where t.status = 'done' and t.due_date <= d) as done_due,
               count(*) filter (where t.status <> 'done' and t.due_date < d) as overdue,
               count(*) filter (where t.status <> 'done' and t.due_date < d - 3) as overdue3
        from polytrack.tasks t where t.group_id = g.id
      ) s
      where g.lecturer_id = uid or is_admin
    ) q), '[]'::jsonb),
    'reviews', coalesce((
      select jsonb_agg(polytrack_private.task_json(t) || jsonb_build_object('group_name', g.name) order by t.updated_at)
      from polytrack.tasks t join polytrack.groups g on g.id = t.group_id
      where t.status = 'submitted' and t.reviewer = 'lecturer' and (g.lecturer_id = uid or is_admin)), '[]'::jsonb)
  );
end $$;

-- ---------- Cảnh báo cho người dùng ----------
create or replace function polytrack.my_alerts()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare uid uuid := polytrack_private.uid_required(); d date := polytrack_private.today(); res jsonb := '[]'::jsonb;
begin
  -- việc của mình
  res := res || coalesce((select jsonb_agg(jsonb_build_object('level', case when d - t.due_date > 3 then 'red' else 'yellow' end,
            'text', 'Quá hạn ' || (d - t.due_date) || ' ngày: ' || t.title, 'task_id', t.id, 'group_id', t.group_id))
          from polytrack.tasks t where t.assignee_id = uid and t.status in ('todo', 'changes') and t.due_date < d), '[]'::jsonb);
  res := res || coalesce((select jsonb_agg(jsonb_build_object('level', 'info', 'text', 'Hạn ngày mai: ' || t.title, 'task_id', t.id, 'group_id', t.group_id))
          from polytrack.tasks t where t.assignee_id = uid and t.status in ('todo', 'changes') and t.due_date = d + 1), '[]'::jsonb);
  res := res || coalesce((select jsonb_agg(jsonb_build_object('level', 'yellow', 'text', 'Cần sửa theo góp ý: ' || t.title, 'task_id', t.id, 'group_id', t.group_id))
          from polytrack.tasks t where t.assignee_id = uid and t.status = 'changes'), '[]'::jsonb);
  -- trưởng nhóm: thành viên trễ, vướng mắc
  res := res || coalesce((select jsonb_agg(jsonb_build_object('level', case when d - t.due_date > 3 then 'red' else 'yellow' end,
            'text', p.full_name || ' trễ ' || (d - t.due_date) || ' ngày: ' || t.title, 'task_id', t.id, 'group_id', t.group_id))
          from polytrack.tasks t join polytrack.profiles p on p.id = t.assignee_id
          where t.assignee_id <> uid and t.status in ('todo', 'changes') and t.due_date < d
            and polytrack_private.is_leader(t.group_id, uid)), '[]'::jsonb);
  res := res || coalesce((select jsonb_agg(jsonb_build_object('level', 'yellow', 'text', p.full_name || ' báo vướng: ' || c.blockers, 'group_id', c.group_id))
          from polytrack.checkins c join polytrack.profiles p on p.id = c.user_id
          where c.day = d and trim(c.blockers) <> '' and c.user_id <> uid and polytrack_private.is_leader(c.group_id, uid)), '[]'::jsonb);
  return res;
end $$;

-- ---------- Quyền gọi hàm ----------
revoke execute on all functions in schema polytrack from public, anon;
grant execute on all functions in schema polytrack to authenticated;
revoke execute on all functions in schema polytrack_private from public, anon;
grant execute on all functions in schema polytrack_private to authenticated;
revoke execute on function polytrack_private.ensure_profile(uuid) from authenticated;
