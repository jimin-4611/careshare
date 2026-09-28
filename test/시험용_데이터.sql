set foreign_key_checks = 0;
delete from recommend; delete from request_option; delete from care_request;
delete from caregiver_option; delete from caregiver; delete from member_option; delete from member;
delete from tag;
set foreign_key_checks = 1;

insert into tag (tag_code, tag_name, tag_kind, use_yn) values
 ('T1','치매 초기','SITUATION','Y'), ('T2','거동 불편','SITUATION','Y'),
 ('T3','퇴원 후 회복기','SITUATION','Y');

insert into member (member_id, passwd, member_type, name, phone, gu, match_grade, status) values
 ('aaa', sha2('1234',256),'USER',     '이철수','010-1111-1111','해운대구','NORMAL','ACTIVE'),
 ('bbb', sha2('1234',256),'CAREGIVER','김영순','010-2222-2222','해운대구','EXCELLENT','ACTIVE'),
 ('ccc', sha2('1234',256),'CAREGIVER','박미경','010-3333-3333','해운대구','NORMAL','ACTIVE'),
 ('ddd', sha2('1234',256),'CAREGIVER','최정호','010-4444-4444','해운대구','NORMAL','ACTIVE'),
 ('eee', sha2('1234',256),'CAREGIVER','정수미','010-5555-5555','수영구', 'NORMAL','ACTIVE'),
 ('fff', sha2('1234',256),'CAREGIVER','한동석','010-6666-6666','해운대구','LIMITED','ACTIVE'),
 ('ggg', sha2('1234',256),'CAREGIVER','조은별','010-7777-7777','해운대구','NORMAL','ACTIVE');

insert into caregiver (member_id, day_bit, start_time, end_time, approve_status, active_yn,
                       avg_rating, review_count, response_rate) values
 ('bbb','1010100','09:00:00','18:00:00','APPROVED','Y', 4.9, 12, 94),
 ('ccc','1100000','09:00:00','14:00:00','APPROVED','Y', 4.0,  5, 80),
 ('ddd','1111100','22:00:00','06:00:00','APPROVED','Y', 0.0,  0, 60),
 ('eee','1010100','09:00:00','18:00:00','APPROVED','Y', 5.0, 30,100),
 ('fff','1010100','09:00:00','18:00:00','APPROVED','Y', 5.0, 30,100),
 ('ggg','1010100','09:00:00','18:00:00','PENDING', 'Y', 5.0, 30,100);

insert into caregiver_option (member_id, kind, code_value) values
 ('bbb','TARGET','SENIOR'),('bbb','REGION','해운대구'),
 ('bbb','TASK','MEAL'),('bbb','TASK','HOSPITAL'),('bbb','TASK','MED'),('bbb','TASK','TALK'),
 ('ccc','TARGET','SENIOR'),('ccc','REGION','해운대구'),
 ('ccc','TASK','MEAL'),('ccc','TASK','HOSPITAL'),
 ('ddd','TARGET','SENIOR'),('ddd','REGION','해운대구'),
 ('ddd','TASK','MEAL'),('ddd','TASK','HOSPITAL'),('ddd','TASK','MED'),('ddd','TASK','TALK'),
 ('eee','TARGET','SENIOR'),('eee','REGION','수영구'),
 ('eee','TASK','MEAL'),('eee','TASK','HOSPITAL'),('eee','TASK','MED'),('eee','TASK','TALK'),
 ('fff','TARGET','SENIOR'),('fff','REGION','해운대구'),
 ('fff','TASK','MEAL'),('fff','TASK','HOSPITAL'),('fff','TASK','MED'),('fff','TASK','TALK'),
 ('ggg','TARGET','SENIOR'),('ggg','REGION','해운대구'),
 ('ggg','TASK','MEAL'),('ggg','TASK','HOSPITAL'),('ggg','TASK','MED'),('ggg','TASK','TALK');

insert into caregiver_option (member_id, kind, tag_code, exp_count) values
 ('bbb','EXP','T1',3),('bbb','EXP','T2',5),
 ('ccc','EXP','T1',1),
 ('ddd','EXP','T2',2);

insert into care_request (request_no, member_id, target_type, gu, care_type, start_date,
                          day_bit, start_time, end_time, situation) values
 (1,'aaa','SENIOR','해운대구','REGULAR', curdate(), '1010100','09:00:00','14:00:00','주간 돌봄'),
 (2,'aaa','SENIOR','해운대구','REGULAR', curdate(), '1111100','22:00:00','06:00:00','야간 돌봄'),
 (3,'aaa','SENIOR','해운대구','REGULAR', curdate(), '1111100','22:00:00','02:00:00','초저녁 야간'),
 (4,'aaa','SENIOR','해운대구','REGULAR', curdate(), '1111100','20:00:00','00:00:00','저녁 돌봄');

insert into request_option (request_no, kind, code_value) values
 (1,'HELP','MEAL'),(1,'HELP','HOSPITAL'),(1,'HELP','MED'),(1,'HELP','TALK'),
 (2,'HELP','MEAL'),(2,'HELP','HOSPITAL'),(2,'HELP','MED'),(2,'HELP','TALK'),
 (3,'HELP','MEAL'),(3,'HELP','HOSPITAL'),(3,'HELP','MED'),(3,'HELP','TALK'),
 (4,'HELP','MEAL'),(4,'HELP','HOSPITAL'),(4,'HELP','MED'),(4,'HELP','TALK');

insert into request_option (request_no, kind, tag_code) values
 (1,'SITUATION','T1'),(1,'SITUATION','T2'),
 (2,'SITUATION','T2'),(3,'SITUATION','T2'),(4,'SITUATION','T2');
delete from request_option where request_no in (5,6);
delete from care_request   where request_no in (5,6);

-- ddd 는 22:00~06:00 (480분) 근무
-- 5번 : 20:00~00:00 (240분) 중 22:00~00:00 = 120분 겹침 → 정확히 0.50  (통과해야 함)
-- 6번 : 20:00~00:30 (270분) 중 22:00~00:30 = 150분... 아니라 계산은 프로그램이 한다
--        19:00~00:00 (300분) 중 22:00~00:00 = 120분 → 0.40           (제외돼야 함)
insert into care_request (request_no, member_id, target_type, gu, care_type, start_date,
                          day_bit, start_time, end_time, situation) values
 (5,'aaa','SENIOR','해운대구','REGULAR', curdate(), '1111100','20:00:00','00:00:00','겹침 정확히 50%'),
 (6,'aaa','SENIOR','해운대구','REGULAR', curdate(), '1111100','19:00:00','00:00:00','겹침 40%');

insert into request_option (request_no, kind, code_value) values
 (5,'HELP','MEAL'),(5,'HELP','HOSPITAL'),(5,'HELP','MED'),(5,'HELP','TALK'),
 (6,'HELP','MEAL'),(6,'HELP','HOSPITAL'),(6,'HELP','MED'),(6,'HELP','TALK');
insert into request_option (request_no, kind, tag_code) values
 (5,'SITUATION','T2'),(6,'SITUATION','T2');
delete from request_option where request_no in (7,8);
delete from care_request   where request_no in (7,8);

-- ccc 는 월·화 09:00~14:00 근무
-- 7번 : 월화수목 (4일) 09~14  → ccc 는 월화 2일 겹침 = 2/4 = 0.50  (통과해야 함)
-- 8번 : 월화수목금(5일) 09~14 → ccc 는 월화 2일 겹침 = 2/5 = 0.40  (제외돼야 함)
insert into care_request (request_no, member_id, target_type, gu, care_type, start_date,
                          day_bit, start_time, end_time, situation) values
 (7,'aaa','SENIOR','해운대구','REGULAR', curdate(), '1111000','09:00:00','14:00:00','요일 겹침 정확히 50%'),
 (8,'aaa','SENIOR','해운대구','REGULAR', curdate(), '1111100','09:00:00','14:00:00','요일 겹침 40%');

insert into request_option (request_no, kind, code_value) values
 (7,'HELP','MEAL'),(7,'HELP','HOSPITAL'),
 (8,'HELP','MEAL'),(8,'HELP','HOSPITAL');
insert into request_option (request_no, kind, tag_code) values
 (7,'SITUATION','T1'),(8,'SITUATION','T1');
