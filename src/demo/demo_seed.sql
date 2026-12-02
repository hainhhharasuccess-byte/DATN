-- Dữ liệu minh họa cho bản demo (tên, nhóm, tiến độ đều là giả lập)
insert into auth.users (id, email, raw_user_meta_data) values
 ('00000000-0000-4000-8000-000000000001', 'lan.demo@fpt.edu.vn', '{"full_name":"Nguyễn Thị Lan"}'),
 ('00000000-0000-4000-8000-000000000002', 'minh.demo@fpt.edu.vn', '{"full_name":"Trần Văn Minh"}'),
 ('00000000-0000-4000-8000-000000000003', 'ha.demo@fpt.edu.vn', '{"full_name":"Lê Thu Hà"}'),
 ('00000000-0000-4000-8000-000000000004', 'tuan.demo@fpt.edu.vn', '{"full_name":"Phạm Anh Tuấn"}'),
 ('00000000-0000-4000-8000-000000000005', 'quan.demo@fpt.edu.vn', '{"full_name":"Đỗ Minh Quân"}'),
 ('00000000-0000-4000-8000-000000000006', 'linh.demo@fpt.edu.vn', '{"full_name":"Vũ Khánh Linh"}'),
 ('00000000-0000-4000-8000-000000000007', 'duc.demo@fpt.edu.vn', '{"full_name":"Hoàng Văn Đức"}'),
 ('00000000-0000-4000-8000-000000000009', 'gv.demo@fpt.edu.vn', '{"full_name":"GV hướng dẫn"}');
select polytrack_private.ensure_profile(id) from auth.users;
update polytrack.profiles set student_code = 'PH6' || right(id::text, 4) where id <> '00000000-0000-4000-8000-000000000009';
update polytrack.profiles set app_role = 'lecturer' where id = '00000000-0000-4000-8000-000000000009';

do $demo$
declare
  d date := polytrack_private.today();
  g3 bigint; g5 bigint; c3 text; c5 text;
  lan uuid := '00000000-0000-4000-8000-000000000001';
  minh uuid := '00000000-0000-4000-8000-000000000002';
  ha uuid := '00000000-0000-4000-8000-000000000003';
  tuan uuid := '00000000-0000-4000-8000-000000000004';
  quan uuid := '00000000-0000-4000-8000-000000000005';
  linh uuid := '00000000-0000-4000-8000-000000000006';
  duc uuid := '00000000-0000-4000-8000-000000000007';
  gv uuid := '00000000-0000-4000-8000-000000000009';
  r jsonb;
begin
  -- Nhóm 3: đang tuần 3, làm khá đều
  perform set_config('request.jwt.claim.sub', lan::text, true);
  r := polytrack.create_group('Nhóm 3 · Pijama House', 'Kinh doanh đồ ngủ nữ trên các kênh online', 'DM21342', d - 16);
  g3 := (r ->> 'id')::bigint; c3 := r ->> 'invite_code';
  perform set_config('request.jwt.claim.sub', minh::text, true); perform polytrack.join_group(c3);
  perform set_config('request.jwt.claim.sub', ha::text, true); perform polytrack.join_group(c3);
  perform set_config('request.jwt.claim.sub', tuan::text, true); perform polytrack.join_group(c3);
  perform set_config('request.jwt.claim.sub', gv::text, true); perform polytrack.join_group(c3);
  perform set_config('request.jwt.claim.sub', lan::text, true);
  perform polytrack.set_member(g3, minh, array['WEB', 'SAN']);
  perform polytrack.set_member(g3, ha, array['FB']);
  perform polytrack.set_member(g3, tuan, array['TT']);
  perform polytrack.generate_tasks(g3);

  -- Nhóm 5: chậm tiến độ
  perform set_config('request.jwt.claim.sub', quan::text, true);
  r := polytrack.create_group('Nhóm 5 · Lucaby', 'Đồ dùng cho mẹ và bé', 'DM21343', d - 16);
  g5 := (r ->> 'id')::bigint; c5 := r ->> 'invite_code';
  perform set_config('request.jwt.claim.sub', linh::text, true); perform polytrack.join_group(c5);
  perform set_config('request.jwt.claim.sub', duc::text, true); perform polytrack.join_group(c5);
  perform set_config('request.jwt.claim.sub', gv::text, true); perform polytrack.join_group(c5);
  perform set_config('request.jwt.claim.sub', quan::text, true);
  perform polytrack.set_member(g5, linh, array['WEB', 'FB']);
  perform polytrack.set_member(g5, duc, array['SAN', 'TT']);
  perform polytrack.generate_tasks(g5);

  -- Tiến độ giả lập
  update polytrack.tasks set status = 'done', done_at = (due_date - 1)::timestamptz
   where group_id = g3 and due_date < d and not (assignee_id = ha and week = 2 and kind = 'home');
  insert into polytrack.submissions (task_id, user_id, note, created_at)
   select id, assignee_id, 'Đã nộp (dữ liệu demo)', done_at from polytrack.tasks where group_id = g3 and status = 'done';
  update polytrack.tasks set status = 'done', done_at = (due_date - 1)::timestamptz
   where group_id = g5 and due_date < d - 7 and id % 3 <> 0;
  insert into polytrack.submissions (task_id, user_id, note, created_at)
   select id, assignee_id, 'Đã nộp (dữ liệu demo)', done_at from polytrack.tasks where group_id = g5 and status = 'done';

  -- Hà trễ nhẹ 2 ngày
  update polytrack.tasks set due_date = d - 2 where group_id = g3 and assignee_id = ha and status = 'todo' and due_date < d;

  -- Vài việc đang chờ duyệt / cần sửa ở Nhóm 3
  update polytrack.tasks set status = 'submitted', updated_at = now()
   where id in (select id from polytrack.tasks where group_id = g3 and week = 3 and assignee_id = minh and kind = 'write' order by id limit 1);
  insert into polytrack.submissions (task_id, user_id, url, note)
   select id, minh, 'https://docs.google.com/document/d/demo', 'Em viết xong phần này, nhờ chị Lan xem giúp' from polytrack.tasks
    where group_id = g3 and status = 'submitted' and assignee_id = minh;
  update polytrack.tasks set status = 'submitted', updated_at = now()
   where id in (select id from polytrack.tasks where group_id = g3 and week = 3 and assignee_id = lan and reviewer = 'lecturer' order by id limit 1);
  insert into polytrack.submissions (task_id, user_id, url, note)
   select id, lan, 'https://drive.google.com/demo', 'Nhóm gửi thầy xem trước' from polytrack.tasks
    where group_id = g3 and status = 'submitted' and assignee_id = lan;
  update polytrack.tasks set status = 'changes', updated_at = now()
   where id in (select id from polytrack.tasks where group_id = g3 and week = 3 and assignee_id = tuan order by id limit 1);
  insert into polytrack.reviews (task_id, reviewer_id, decision, comment)
   select id, lan, 'changes', 'Thiếu số liệu lượt xem 5 shop đối thủ, em bổ sung bảng nhé' from polytrack.tasks where group_id = g3 and status = 'changes';

  -- Check-in hôm nay
  insert into polytrack.checkins (group_id, user_id, day, yesterday, today, blockers) values
   (g3, lan, d, 'Tổng hợp Chương II phần 2.1–2.6', 'Chốt SWOT với cả nhóm', ''),
   (g3, minh, d - 1, 'Audit SEO website', 'Nghiên cứu từ khóa', 'Chưa được cấp quyền Google Search Console'),
   (g3, tuan, d, 'Quay 3 video TikTok', 'Sửa bảng phân tích đối thủ theo góp ý', ''),
   (g5, quan, d - 5, 'Viết mục lục', 'Chương I', '');
end $demo$;
