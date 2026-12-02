\set ON_ERROR_STOP 1
insert into auth.users (id, email, raw_user_meta_data) values
 ('00000000-0000-0000-0000-0000000000a1','lead@fpt.edu.vn','{"full_name":"Lan (TN)"}'),
 ('00000000-0000-0000-0000-0000000000a2','web@fpt.edu.vn','{"full_name":"Minh (Web)"}'),
 ('00000000-0000-0000-0000-0000000000a3','fb@fpt.edu.vn','{"full_name":"Hà (FB)"}'),
 ('00000000-0000-0000-0000-0000000000a4','gv@fpt.edu.vn','{"full_name":"GV Ryan"}'),
 ('00000000-0000-0000-0000-0000000000a5','other@fpt.edu.vn','{"full_name":"Người ngoài"}');
select polytrack_private.ensure_profile(id) from auth.users;
update polytrack.profiles set app_role='lecturer' where email='gv@fpt.edu.vn';
select set_config('app.today','2026-12-16',false);
set role authenticated;
-- leader creates group starting 2026-12-07 (Mon)
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a1',false);
create temp table if not exists _g as select (polytrack.create_group('Nhóm 3','Pijama House','DM21342','2026-12-07'))->>'invite_code' as code;
\gset
select code from _g \gset
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a2',false);
select polytrack.join_group(:'code');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a3',false);
select polytrack.join_group(:'code');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a4',false);
select polytrack.join_group(:'code');
-- non-leader cannot generate
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a2',false);
do $$ begin perform polytrack.generate_tasks((select min(id) from polytrack.groups)); raise exception 'SHOULD FAIL'; exception when others then if sqlerrm = 'SHOULD FAIL' then raise; end if; raise notice 'ok blocked: %', sqlerrm; end $$;
-- leader sets roles, generates
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a1',false);
select polytrack.set_member(1,'00000000-0000-0000-0000-0000000000a2',array['WEB','SAN']);
select polytrack.set_member(1,'00000000-0000-0000-0000-0000000000a3',array['FB','TT']);
select polytrack.generate_tasks(1);
select polytrack.generate_tasks(1) as rerun;
-- swap roles then regenerate → reassign todo
select polytrack.set_member(1,'00000000-0000-0000-0000-0000000000a3',array['FB']);
select polytrack.set_member(1,'00000000-0000-0000-0000-0000000000a2',array['WEB','SAN','TT']);
select polytrack.generate_tasks(1) as after_swap;
reset role;
select p.full_name, count(*) from polytrack.tasks t join polytrack.profiles p on p.id=t.assignee_id group by 1 order by 1;
set role authenticated;
-- web student today view
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a2',false);
select jsonb_pretty(jsonb_build_object('week',v->'week','phase',v->'phase','agenda_week',v->'agenda'->'week','next',v->'next_meeting','n_tasks',jsonb_array_length(v->'tasks'),'n_up',jsonb_array_length(v->'upcoming'),'first',v->'tasks'->0->>'title','first_overdue',v->'tasks'->0->'overdue_days','prog',v->'my_progress')) from polytrack.today_view(1) v;
-- submit one, leader reviews changes then approve
select (polytrack.today_view(1)->'tasks'->0->>'id')::bigint as tid \gset
select polytrack.submit_task(:tid,'https://example.com/doc','Đã viết xong');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a1',false);
select status, reviewer from polytrack.tasks where id=:tid;
select polytrack.task_detail(:tid)->'can_review' as can_review;
select polytrack.review_task(:tid,'changes','Thiếu nguồn số liệu');
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a2',false);
select polytrack.save_checkin(1,'Viết 1.1.3','Sửa theo góp ý','Chưa có quyền GA');
select jsonb_array_length(polytrack.my_alerts()) as web_alerts;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a1',false);
select jsonb_array_length(polytrack.my_alerts()) as lead_alerts, polytrack.my_alerts()->-1->>'text' as last_alert;
select jsonb_array_length(polytrack.group_board(1)->'members') as members, polytrack.group_board(1)->'members'->1->'overdue' as web_overdue;
-- lecturer overview
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a4',false);
select jsonb_pretty((polytrack.lecturer_overview()->'groups'->0) - 'topic');
-- outsider blocked
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a5',false);
select count(*) as outsider_sees_tasks from polytrack.tasks;
do $$ begin perform polytrack.group_board(1); raise exception 'SHOULD FAIL'; exception when others then if sqlerrm='SHOULD FAIL' then raise; end if; raise notice 'outsider blocked: %', sqlerrm; end $$;
-- member sees own group tasks via RLS
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a3',false);
select count(*) as fb_sees_tasks from polytrack.tasks;
do $$ begin insert into polytrack.tasks(group_id,title,start_date,due_date) values (1,'x',now(),now()); raise exception 'SHOULD FAIL'; exception when others then if sqlerrm='SHOULD FAIL' then raise; end if; raise notice 'direct insert blocked: %', sqlerrm; end $$;
reset role;
