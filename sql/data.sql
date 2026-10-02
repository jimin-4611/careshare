-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 시연 데이터
--
--  실행 순서 :  table.sql → tag.sql → zipcode.sql → data.sql (이 파일)
--  ★ zipcode.sql 을 먼저 돌려야 한다. 회원 주소를 그 표에서 가져온다.
--
--  ★ 값을 만드는 방법
--    rand() 를 쓰지 않고 crc32 를 쓴다. 몇 번을 다시 돌려도 같은 데이터가 나와
--    발표 직전에 다시 만들어도 화면이 달라지지 않는다.
--
--  ★ 항목마다 씨앗 문자열을 다르게 준다
--    같은 씨앗을 두 항목에 쓰면 그 둘이 한 몸이 된다. 예를 들어 돌봄 대상과
--    근무 시각에 같은 씨앗을 쓰면 "아이 돌봄이 가능한 사람은 전부 오전 근무" 가
--    되어, 사람을 만 명으로 늘려도 조건이 맞는 돌보미가 한 명도 안 나온다.
--    실제로 지난 실험에서 아이 돌봄 추천이 0명으로 나왔던 원인이다.
--
--  ★ 발표용 계정 (비밀번호는 모두 1234)
--      aaa    보호자 이철수 · 해운대구 · 요청서 있음
--      bbb    돌보미 김영희 · 해운대구 · aaa 요청서에 96점으로 1위
--      admin  관리자 (비밀번호만 admin1234)
--      usr001~usr300   보호자
--      cgv001~cgv500   돌보미
--      agn01~agn30     기관
-- ════════════════════════════════════════════════════════════

USE careshare;
SET SESSION cte_max_recursion_depth = 10000;

-- zipcode 가 비어 있으면 회원 주소를 만들 수 없다. 먼저 확인한다.
SELECT if(count(*) = 0,
          '※ zipcode.sql 을 먼저 돌리십시오. 우편번호가 비어 있습니다.',
          concat('우편번호 ', count(*), '건 확인')) '확인'
FROM zipcode;

-- 다시 돌려도 되도록 먼저 비운다. 외래키 때문에 지우는 순서가 정해져 있다.
-- zipcode 는 비우지 않는다. zipcode.sql 이 따로 관리한다.
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE chat_message;   TRUNCATE TABLE care_link;
TRUNCATE TABLE recommend;      TRUNCATE TABLE request_option;
TRUNCATE TABLE care_request;   TRUNCATE TABLE caregiver_option;
TRUNCATE TABLE caregiver;      TRUNCATE TABLE job_post;
TRUNCATE TABLE rental;         TRUNCATE TABLE item;
TRUNCATE TABLE product;        TRUNCATE TABLE agency;
TRUNCATE TABLE return_alert;   TRUNCATE TABLE helpful;
TRUNCATE TABLE report;         TRUNCATE TABLE comment;
TRUNCATE TABLE answer;         TRUNCATE TABLE board_tag;
TRUNCATE TABLE board;          TRUNCATE TABLE alarm;
TRUNCATE TABLE member_option;  TRUNCATE TABLE upload_file;
TRUNCATE TABLE member;
SET FOREIGN_KEY_CHECKS = 1;

-- ════════ 회원 ════════
--  씨앗을 항목마다 다르게 준다. 같은 씨앗을 두 항목에 쓰면 두 항목이
--  한 몸이 되어, 사람을 아무리 늘려도 조건이 겹치는 사람이 안 나온다.
--  (지난 실험에서 아이 돌봄 추천이 0명으로 나왔던 원인이다)


-- 관리자
INSERT INTO member (member_id, passwd, member_type, name, phone, email, gu, status) VALUES
('admin', sha2('admin1234',256), 'ADMIN', '관리자', '051-000-0000', 'admin@careshare.kr', '연제구', 'ACTIVE');

-- 발표용 계정 두 개 (비밀번호 1234)
INSERT INTO member (member_id, passwd, member_type, name, phone, email, zipcode, addr1, addr2, gu, care_grade_yn, status) VALUES
('aaa', sha2('1234',256), 'USER',      '이철수', '010-1234-5678', 'lee@mail.com', '48001', '부산광역시 해운대구 좌동순환로', '4동 502호', '해운대구', 'Y', 'ACTIVE'),
('bbb', sha2('1234',256), 'CAREGIVER', '김영희', '010-2345-6789', 'kim@mail.com', '48000', '부산광역시 해운대구 해운대로', '11동 903호', '해운대구', 'N', 'ACTIVE');

-- 보호자 300명
INSERT INTO member (member_id, passwd, member_type, name, phone, email, zipcode, addr1, addr2, gu, care_grade_yn, rent_grade, match_grade, status)
WITH RECURSIVE seq(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM seq WHERE i < 300)
SELECT
  concat('usr', lpad(i,3,'0')),
  sha2('1234',256),
  'USER',
  concat(
    elt(mod(crc32(concat('성',i)),20)+1,'김','이','박','최','정','강','조','윤','장','임','한','오','서','신','권','황','안','송','전','홍'),
    elt(mod(crc32(concat('이름앞',i)),16)+1,'민','서','지','현','수','영','준','예','다','하','승','유','주','시','은','태'),
    elt(mod(crc32(concat('이름뒤',i)),16)+1,'준','서','아','우','호','연','진','빈','율','후','원','겸','찬','혁','린','솔')),
  concat('010-', lpad(mod(crc32(concat('폰앞',i)),9000)+1000,4,'0'), '-', lpad(mod(crc32(concat('폰뒤',i)),9000)+1000,4,'0')),
  concat('usr', lpad(i,3,'0'), '@mail.com'),
  z.zipcode, concat('부산광역시 ', z.area2, ' ', z.area3), concat(mod(crc32(concat('상세',i)),300)+1, '호'),
  z.area2,
  if(mod(crc32(concat('등급',i)),10) < 3, 'Y', 'N'),
  'NORMAL', 'NORMAL', 'ACTIVE'
FROM seq
-- 주소는 도로명만 쓴다. 법정동 행("대연동" 같은 것)은 검색용이라 주소로 쓰면
-- "부산광역시 남구 대연동 123호" 처럼 지번 주소가 섞인 모양이 된다.
JOIN LATERAL (
  SELECT zipcode, area2, area3 FROM (
    SELECT zipcode, area2, area3, row_number() OVER (ORDER BY zip_no) rn,
           count(*) OVER () tot
    FROM zipcode WHERE area3 LIKE '%로' OR area3 LIKE '%길'
  ) t WHERE rn = mod(crc32(concat('주소',seq.i)), t.tot)+1
) z;
-- ════════ 돌보미 ════════

-- 돌보미 회원 500명
--  지역은 고르게 뿌리지 않는다. 해운대·수영·남구에 더 많이 둔다.
--  균등하게 뿌리면 한 구에 31명뿐이라, 거기서 대상·요일·시각을 겹치고 나면
--  추천이 한 자릿수로 떨어져 발표에서 허전해진다.
INSERT INTO member (member_id, passwd, member_type, name, phone, email, zipcode, addr1, addr2, gu, rent_grade, match_grade, status)
WITH RECURSIVE seq(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM seq WHERE i < 500)
SELECT
  concat('cgv', lpad(i,3,'0')),
  sha2('1234',256),
  'CAREGIVER',
  concat(
    elt(mod(crc32(concat('돌성',i)),20)+1,'김','이','박','최','정','강','조','윤','장','임','한','오','서','신','권','황','안','송','전','홍'),
    elt(mod(crc32(concat('돌앞',i)),16)+1,'경','미','정','숙','영','순','옥','희','자','인','선','명','화','복','은','진'),
    elt(mod(crc32(concat('돌뒤',i)),16)+1,'자','숙','희','순','옥','경','미','영','임','례','란','주','아','연','심','남')),
  concat('010-', lpad(mod(crc32(concat('돌폰1',i)),9000)+1000,4,'0'), '-', lpad(mod(crc32(concat('돌폰2',i)),9000)+1000,4,'0')),
  concat('cgv', lpad(i,3,'0'), '@mail.com'),
  z.zipcode, concat('부산광역시 ', g.gu, ' ', z.area3), concat(mod(crc32(concat('돌상세',i)),300)+1, '호'),
  g.gu,
  'NORMAL',
  elt(mod(crc32(concat('신뢰',i)),10)+1,'NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','EXCELLENT','EXCELLENT','EXCELLENT','CAUTION'),
  'ACTIVE'
FROM seq
JOIN (SELECT 1) d
JOIN LATERAL (SELECT elt(mod(crc32(concat('돌구',seq.i)),30)+1,
   '해운대구','해운대구','해운대구','해운대구','해운대구','해운대구',
   '수영구','수영구','수영구','수영구','남구','남구','남구',
   '부산진구','부산진구','동래구','동래구','금정구','금정구',
   '사하구','사하구','북구','북구','연제구','사상구',
   '영도구','기장군','강서구','중구','서구') AS gu) g
JOIN LATERAL (
       SELECT zipcode, area3 FROM (
         SELECT zipcode, area3, row_number() OVER (ORDER BY zip_no) rn,
                count(*) OVER () tot
         FROM zipcode WHERE area2 = g.gu AND (area3 LIKE '%로' OR area3 LIKE '%길')
       ) t WHERE rn = mod(crc32(concat('돌길',seq.i)), t.tot)+1
     ) z;
-- ════════ 돌보미 상세 ════════
--  ★ 항목마다 씨앗 문자열을 다르게 준다. 같은 씨앗을 쓰면 두 항목이 한 몸이 되어
--    사람을 늘려도 조건이 겹치는 돌보미가 나오지 않는다.

INSERT INTO caregiver (member_id, gender, age_range, career_year, career_text, intro,
                       day_bit, start_time, end_time, pay, pay_nego,
                       approve_status, active_yn, avg_rating, review_count,
                       match_done_count, response_rate, answer_pick_count)
SELECT
  m.member_id,
  elt(mod(crc32(concat('성별',m.i)),10)+1,'F','F','F','F','F','F','F','F','M','M'),
  elt(mod(crc32(concat('나이',m.i)),4)+1,'30대','40대','50대','60대'),
  mod(crc32(concat('경력',m.i)),18),
  NULL,   -- career_text : 아래 '돌보미 소개 문구' 블록에서 대상에 맞춰 채운다
  NULL,   -- intro       : 같은 곳에서 채운다
  -- 요일 : 일곱 자리를 따로따로 정한다. 평일은 잘 되고 주말은 덜 된다.
  concat(
    if(mod(crc32(concat('월',m.i)),10) < 8,'1','0'),
    if(mod(crc32(concat('화',m.i)),10) < 8,'1','0'),
    if(mod(crc32(concat('수',m.i)),10) < 8,'1','0'),
    if(mod(crc32(concat('목',m.i)),10) < 8,'1','0'),
    if(mod(crc32(concat('금',m.i)),10) < 8,'1','0'),
    if(mod(crc32(concat('토',m.i)),10) < 4,'1','0'),
    if(mod(crc32(concat('일',m.i)),10) < 3,'1','0')),
  -- 시각 : 열에 하나는 야간(22시 시작)이다
  sec_to_time(if(mod(crc32(concat('야간',m.i)),10) = 0,
                 22*3600,
                 6*3600 + mod(crc32(concat('시작',m.i)),17)*1800)),
  -- 끝나는 시각 : 시작 + 4~10시간. 자정을 넘으면 그대로 익일로 둔다
  sec_to_time(mod(
     if(mod(crc32(concat('야간',m.i)),10) = 0, 22*3600, 6*3600 + mod(crc32(concat('시작',m.i)),17)*1800)
     + (4 + mod(crc32(concat('길이',m.i)),7))*3600, 86400)),
  12000 + mod(crc32(concat('금액',m.i)),11)*1000,
  if(mod(crc32(concat('협의',m.i)),10) < 4,'Y','N'),
  elt(mod(crc32(concat('승인',m.i)),20)+1,
      'APPROVED','APPROVED','APPROVED','APPROVED','APPROVED','APPROVED','APPROVED','APPROVED',
      'APPROVED','APPROVED','APPROVED','APPROVED','APPROVED','APPROVED','APPROVED','APPROVED',
      'APPROVED','APPROVED','PENDING','REJECTED'),
  if(mod(crc32(concat('활동',m.i)),20) = 0,'N','Y'),
  -- 평점 : 후기가 없으면 0.0 이다
  if(mod(crc32(concat('후기수',m.i)),10) = 0, 0.0,
     round(3.0 + mod(crc32(concat('평점',m.i)),21)/10.0, 1)),
  if(mod(crc32(concat('후기수',m.i)),10) = 0, 0, mod(crc32(concat('후기수2',m.i)),30)+1),
  mod(crc32(concat('완료',m.i)),40),
  40 + mod(crc32(concat('응답',m.i)),61),
  mod(crc32(concat('채택',m.i)),6)
FROM (SELECT member_id, cast(substring(member_id,4) AS unsigned) i
      FROM member WHERE member_type='CAREGIVER' AND member_id LIKE 'cgv%') m;

-- 발표용 돌보미 bbb — 해운대구, 어르신, 월·수·금 09시~14시. aaa 요청서와 잘 맞게 둔다.
INSERT INTO caregiver (member_id, gender, age_range, career_year, career_text, intro,
                       day_bit, start_time, end_time, pay, pay_nego,
                       approve_status, active_yn, avg_rating, review_count,
                       match_done_count, response_rate, answer_pick_count) VALUES
('bbb','F','50대',5,'요양보호사 자격 보유. 재가 방문 요양 경력 5년입니다.',
 '어르신을 가족처럼 모시겠습니다. 치매 초기 어르신을 여러 분 돌봐 드린 경험이 있습니다.',
 '1010100','09:00:00','15:00:00',15000,'Y','APPROVED','Y',4.9,12,18,94,3);
-- ════════ 돌보미 선택 항목 ════════
--  TARGET  돌봄 대상 (추천 1단계 필터)
--  REGION  활동 지역 (추천 1단계 필터)
--  TASK    가능한 업무 — 요청서의 '필요한 도움' 과 글자가 똑같아야 맞춰진다
--  EXP     경험한 상황 태그

-- ── TARGET : 어르신은 많고 아이는 적다. 한 사람이 여러 대상을 볼 수 있다.
INSERT INTO caregiver_option (member_id, kind, code_value)
SELECT m.member_id, 'TARGET', t.code
FROM (SELECT member_id, cast(substring(member_id,4) AS unsigned) i
      FROM member WHERE member_type='CAREGIVER' AND member_id LIKE 'cgv%') m
CROSS JOIN (SELECT 1 n,'SENIOR' code, 75 rate UNION ALL
            SELECT 2,'DISABLED', 35 UNION ALL
            SELECT 3,'INFANT',   30 UNION ALL
            SELECT 4,'ETC',      20) t
WHERE mod(crc32(concat('대상',t.n,'_',m.i)),100) < t.rate;

-- 대상이 하나도 안 걸린 사람은 어르신으로 채운다
INSERT INTO caregiver_option (member_id, kind, code_value)
SELECT c.member_id, 'TARGET', 'SENIOR' FROM caregiver c
WHERE c.member_id LIKE 'cgv%'
  AND NOT EXISTS (SELECT 1 FROM caregiver_option o
                  WHERE o.member_id = c.member_id AND o.kind='TARGET');

-- ════════ 돌보미 소개 문구 ════════
--  ★ 돌보미가 고른 대상(TARGET)에 맞춰 문구를 고른다.
--    어르신 돌보미 프로필에 "산후조리원 경험" 이 적히면 안 된다.
--    주 대상은 SENIOR > DISABLED > INFANT > ETC 순서로 하나를 고른다.
--  ★ 조각 세 개를 조합해 대상마다 10 × 10 × 12 = 1,200 가지를 만든다.
--    조각마다 crc32 씨앗을 다르게 주어야 세 조각이 한 몸이 되지 않는다.
--  ★ 발표용 bbb 는 손대지 않는다 (member_id LIKE 'cgv%' 조건).

UPDATE caregiver c
  JOIN (SELECT c2.member_id,
               cast(substring(c2.member_id,4) AS unsigned) i,
               (SELECT o.code_value FROM caregiver_option o
                 WHERE o.member_id = c2.member_id AND o.kind = 'TARGET'
                 ORDER BY field(o.code_value,'SENIOR','DISABLED','INFANT','ETC')
                 LIMIT 1) tg
          FROM caregiver c2 WHERE c2.member_id LIKE 'cgv%') t
    ON t.member_id = c.member_id
SET
  -- 자기소개 = 대상별 도입 + 일하는 방식 + 맺음말
  c.intro = concat(
    case t.tg
      when 'SENIOR' then elt(mod(crc32(concat('도입S',t.i)),10)+1,
                '어르신 돌봄만 해 온 사람입니다.',
                '부모님 모시듯 어르신을 대합니다.',
                '어르신 말벗부터 식사까지 두루 해 왔습니다.',
                '거동이 불편하신 어르신을 돌봐 왔습니다.',
                '치매 초기 어르신을 여러 분 돌봐 드렸습니다.',
                '어르신 속도에 맞춰 천천히 하는 편입니다.',
                '요양 쪽 일을 하고 있는 사람입니다.',
                '어르신 댁을 방문하는 돌봄을 주로 합니다.',
                '어르신 건강 상태를 꼼꼼히 살핍니다.',
                '어르신과 이야기 나누는 것을 좋아합니다.')
      when 'DISABLED' then elt(mod(crc32(concat('도입D',t.i)),10)+1,
                '장애가 있는 분의 일상을 돕는 일을 해 왔습니다.',
                '활동 보조 일을 하고 있는 사람입니다.',
                '휠체어 이동 보조에 익숙합니다.',
                '발달장애 아동을 돌본 경험이 있습니다.',
                '장애인 복지관에서 일한 적이 있습니다.',
                '의사소통이 어려운 분과도 잘 지냅니다.',
                '재활 운동 보조를 도와 드릴 수 있습니다.',
                '당사자의 속도를 존중하며 돕습니다.',
                '외출과 병원 동행을 자주 해 왔습니다.',
                '장애 가정의 사정을 잘 아는 편입니다.')
      when 'INFANT' then elt(mod(crc32(concat('도입I',t.i)),10)+1,
                '아이 돌봄을 하고 있는 사람입니다.',
                '신생아 돌봄에 익숙합니다.',
                '아이들과 잘 지내는 편입니다.',
                '이유식과 수유를 챙겨 드릴 수 있습니다.',
                '등하원 동행을 주로 해 왔습니다.',
                '아이 놀이와 책 읽기를 함께 합니다.',
                '어린이집에서 근무한 경험이 있습니다.',
                '아이 생활 습관을 잡아 주는 데 익숙합니다.',
                '형제 둘 이상도 함께 봐 드릴 수 있습니다.',
                '아이가 편안해하는 분위기를 만듭니다.')
      else elt(mod(crc32(concat('도입E',t.i)),10)+1,
                '여러 상황의 돌봄을 두루 해 왔습니다.',
                '가사와 돌봄을 함께 도와 드릴 수 있습니다.',
                '산모와 아기를 함께 돌본 경험이 있습니다.',
                '병원 동행과 외출 보조를 주로 합니다.',
                '짧은 시간 돌봄도 맡아 드립니다.',
                '급한 일정도 맞춰 드리려 합니다.',
                '가족 사정에 맞춰 유연하게 합니다.',
                '필요하신 부분만 골라 도와 드립니다.',
                '처음 맡기시는 분도 편하게 오세요.',
                '무엇이 필요하신지 먼저 여쭙습니다.')
    end,
    ' ',
    elt(mod(crc32(concat('방식',t.i)),10)+1,
         '무리하지 않고 꾸준히 하는 편입니다.',
         '하루 있었던 일을 그날 정리해 알려 드립니다.',
         '급한 상황에는 바로 연락드립니다.',
         '정해진 것 말고도 눈에 보이면 먼저 챙깁니다.',
         '집안 규칙을 먼저 여쭙고 따릅니다.',
         '조용하고 차분한 편입니다.',
         '밝게 말 걸어 드리는 편입니다.',
         '기록을 남겨 두는 습관이 있습니다.',
         '위생과 청결을 특히 신경 씁니다.',
         '처음에는 천천히 맞춰 갑니다.'),
    ' ',
    elt(mod(crc32(concat('맺음',t.i)),12)+1,
         '편하게 연락 주세요.',
         '시간 약속은 꼭 지킵니다.',
         '필요하신 것을 먼저 여쭙겠습니다.',
         '성실하게 하겠습니다.',
         '작은 일도 그냥 지나치지 않습니다.',
         '믿고 맡겨 주시면 좋겠습니다.',
         '궁금하신 점은 언제든 물어보세요.',
         '첫 만남에서 충분히 이야기 나눠요.',
         '가족분들과 자주 소통하겠습니다.',
         '일정은 조율해 드릴 수 있습니다.',
         '꾸준히 오래 함께하고 싶습니다.',
         '무리한 약속은 하지 않습니다.')),
  -- 경력 = 대상별 경력 한 줄 + 실제 career_year 로 만든 연차 문장
  c.career_text = concat(
    case t.tg
      when 'SENIOR' then elt(mod(crc32(concat('경력S',t.i)),10)+1,
                '요양보호사 자격을 갖고 있습니다.',
                '주간보호센터에서 근무했습니다.',
                '재가 방문 요양을 해 왔습니다.',
                '병원 간병 경험이 있습니다.',
                '치매 전담 교육을 받았습니다.',
                '요양원에서 일한 적이 있습니다.',
                '투약과 식사 보조에 익숙합니다.',
                '어르신 목욕 보조를 해 왔습니다.',
                '노인복지관에서 일했습니다.',
                '와상 어르신 돌봄 경험이 있습니다.')
      when 'DISABLED' then elt(mod(crc32(concat('경력D',t.i)),10)+1,
                '장애인활동지원사 자격이 있습니다.',
                '장애인 복지관에서 근무했습니다.',
                '특수학교 보조 경험이 있습니다.',
                '재활병원에서 일한 적이 있습니다.',
                '활동 보조 일을 해 왔습니다.',
                '발달장애 아동 돌봄 경험이 있습니다.',
                '휠체어 이동 보조에 익숙합니다.',
                '장애인 주간보호시설에서 일했습니다.',
                '자립생활센터와 함께 일한 적이 있습니다.',
                '의사소통 보조 교육을 받았습니다.')
      when 'INFANT' then elt(mod(crc32(concat('경력I',t.i)),10)+1,
                '산후조리원에서 근무했습니다.',
                '어린이집 교사로 일했습니다.',
                '가정 아이 돌봄을 해 왔습니다.',
                '보육교사 자격이 있습니다.',
                '산후관리사 자격을 갖고 있습니다.',
                '신생아 돌봄 교육을 받았습니다.',
                '베이비시터로 일한 적이 있습니다.',
                '아동센터에서 근무한 적이 있습니다.',
                '등하원 도우미를 해 왔습니다.',
                '응급처치 교육을 받았습니다.')
      else elt(mod(crc32(concat('경력E',t.i)),10)+1,
                '가사관리사로 일한 적이 있습니다.',
                '여러 가정에서 돌봄을 해 왔습니다.',
                '산모 돌봄 경험이 있습니다.',
                '병원 동행 도우미를 해 왔습니다.',
                '요양보호사 자격이 있습니다.',
                '복지관에서 근무한 적이 있습니다.',
                '단기 돌봄을 주로 맡아 왔습니다.',
                '가정 방문 서비스를 해 왔습니다.',
                '돌봄 교육 과정을 이수했습니다.',
                '여러 연령대를 돌봐 봤습니다.')
    end,
    ' ',
    case when c.career_year = 0 then '이 일을 시작한 지 얼마 되지 않았습니다.'
         when c.career_year <= 2 then concat('이 일을 ', c.career_year, '년째 하고 있습니다.')
         else concat('이 일을 ', c.career_year, '년 해 왔습니다.') end);

-- ════════ 돌보미 프로필 사진 ════════
--  ★ 시연용 사진 40장을 webapp/img/profile 에 넣어 두었다.
--    AI 로 만든 얼굴이라 초상권 문제가 없다. 발표 때 그 사실을 한 줄 밝힌다.
--  ★ 전부에게 나눠 주면 60대는 성별당 2장을 60명이 나눠 써서 같은 얼굴이 줄줄이 나온다.
--    그래서 한 장에 한 명씩, 40명에게만 준다. 나머지는 화면에서 이니셜 아바타로 보인다.
--    실제 서비스에서도 사진을 올린 사람만 사진이 보이므로 이 편이 자연스럽다.
--  ★ 성별과 연령대를 맞춰 준다. 60대 돌보미에게 30대 얼굴이 붙으면 바로 티가 난다.

UPDATE member m
  JOIN (SELECT c.member_id, c.gender g, c.age_range a,
               row_number() OVER (PARTITION BY c.gender, c.age_range
                                  ORDER BY mod(crc32(concat('사진배정', c.member_id)), 100000)) n
          FROM caregiver c
         WHERE c.member_id LIKE 'cgv%'
           AND c.approve_status = 'APPROVED' AND c.active_yn = 'Y') t
    ON t.member_id = m.member_id
  JOIN (
  SELECT 'F' g, '30대' a, 1 n, 'female_30s_01.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 2 n, 'female_30s_02.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 3 n, 'female_30s_03.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 4 n, 'female_30s_04.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 5 n, 'female_30s_05.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 6 n, 'female_30s_06.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 7 n, 'female_30s_07.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 8 n, 'female_30s_08.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 9 n, 'female_30s_09.jpg' f UNION ALL
  SELECT 'F' g, '30대' a, 10 n, 'female_30s_10.jpg' f UNION ALL
  SELECT 'F' g, '40대' a, 1 n, 'female_40s_01.jpg' f UNION ALL
  SELECT 'F' g, '40대' a, 2 n, 'female_40s_02.jpg' f UNION ALL
  SELECT 'F' g, '40대' a, 3 n, 'female_40s_03.jpg' f UNION ALL
  SELECT 'F' g, '40대' a, 4 n, 'female_40s_04.jpg' f UNION ALL
  SELECT 'F' g, '40대' a, 5 n, 'female_40s_05.jpg' f UNION ALL
  SELECT 'F' g, '50대' a, 1 n, 'female_50s_07.jpg' f UNION ALL
  SELECT 'F' g, '50대' a, 2 n, 'female_50s_08.jpg' f UNION ALL
  SELECT 'F' g, '60대' a, 1 n, 'female_60s_09.jpg' f UNION ALL
  SELECT 'F' g, '60대' a, 2 n, 'female_60s_10.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 1 n, 'male_30s_01.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 2 n, 'male_30s_02.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 3 n, 'male_30s_03.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 4 n, 'male_30s_04.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 5 n, 'male_30s_05.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 6 n, 'male_30s_06.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 7 n, 'male_30s_07.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 8 n, 'male_30s_08.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 9 n, 'male_30s_09.jpg' f UNION ALL
  SELECT 'M' g, '30대' a, 10 n, 'male_30s_10.jpg' f UNION ALL
  SELECT 'M' g, '40대' a, 1 n, 'male_40s_01.jpg' f UNION ALL
  SELECT 'M' g, '40대' a, 2 n, 'male_40s_02.jpg' f UNION ALL
  SELECT 'M' g, '40대' a, 3 n, 'male_40s_03.jpg' f UNION ALL
  SELECT 'M' g, '40대' a, 4 n, 'male_40s_04.jpg' f UNION ALL
  SELECT 'M' g, '40대' a, 5 n, 'male_40s_05.jpg' f UNION ALL
  SELECT 'M' g, '50대' a, 1 n, 'male_50s_06.jpg' f UNION ALL
  SELECT 'M' g, '50대' a, 2 n, 'male_50s_07.jpg' f UNION ALL
  SELECT 'M' g, '50대' a, 3 n, 'male_50s_08.jpg' f UNION ALL
  SELECT 'M' g, '60대' a, 1 n, 'male_60s_09.jpg' f UNION ALL
  SELECT 'M' g, '60대' a, 2 n, 'male_60s_10.jpg' f
  ) p ON p.g = t.g AND p.a = t.a AND p.n = t.n
SET m.profile_img = p.f;

-- 발표용 bbb 김영희 (여성 50대) 는 사진을 고정한다
UPDATE member SET profile_img = 'female_50s_06.jpg' WHERE member_id = 'bbb';

-- ── REGION : 자기가 사는 구는 반드시 넣고, 다른 구를 0~2 곳 더 넣는다
INSERT INTO caregiver_option (member_id, kind, code_value)
SELECT m.member_id, 'REGION', m.gu
FROM (SELECT member_id, gu FROM member WHERE member_type='CAREGIVER' AND member_id LIKE 'cgv%') m;

INSERT INTO caregiver_option (member_id, kind, code_value)
SELECT m.member_id, 'REGION', g.gu
FROM (SELECT member_id, gu, cast(substring(member_id,4) AS unsigned) i
      FROM member WHERE member_type='CAREGIVER' AND member_id LIKE 'cgv%') m
CROSS JOIN (SELECT 1 n,'해운대구' gu UNION ALL SELECT 2,'수영구' UNION ALL SELECT 3,'남구' UNION ALL
            SELECT 4,'부산진구' UNION ALL SELECT 5,'동래구' UNION ALL SELECT 6,'연제구' UNION ALL
            SELECT 7,'금정구' UNION ALL SELECT 8,'북구' UNION ALL SELECT 9,'사상구' UNION ALL
            SELECT 10,'사하구' UNION ALL SELECT 11,'영도구' UNION ALL SELECT 12,'중구' UNION ALL
            SELECT 13,'서구' UNION ALL SELECT 14,'동구' UNION ALL SELECT 15,'강서구' UNION ALL
            SELECT 16,'기장군') g
WHERE g.gu != m.gu
  AND mod(crc32(concat('지역',g.n,'_',m.i)),100) < 9;

-- ── TASK : 요청서의 '필요한 도움' 과 글자가 똑같아야 한다 (requestForm.jsp 의 HELP_OPTIONS)
INSERT INTO caregiver_option (member_id, kind, code_value)
SELECT m.member_id, 'TASK', t.task
FROM (SELECT member_id, cast(substring(member_id,4) AS unsigned) i
      FROM member WHERE member_type='CAREGIVER' AND member_id LIKE 'cgv%') m
CROSS JOIN (SELECT 1 n,'식사 보조' task, 80 rate UNION ALL
            SELECT 2,'병원 동행',        70 UNION ALL
            SELECT 3,'투약 확인',        65 UNION ALL
            SELECT 4,'이동·외출 보조',   70 UNION ALL
            SELECT 5,'목욕·위생 보조',   45 UNION ALL
            SELECT 6,'말벗·산책',        75 UNION ALL
            SELECT 7,'간단한 가사',      60 UNION ALL
            SELECT 8,'야간 돌봄',        25 UNION ALL
            SELECT 9,'의사소통 보조',    30 UNION ALL
            SELECT 10,'수유·이유식 보조',25 UNION ALL
            SELECT 11,'등하원·외출 보조',25 UNION ALL
            SELECT 12,'놀이·학습 보조',  25) t
WHERE mod(crc32(concat('업무',t.n,'_',m.i)),100) < t.rate;

-- ── EXP : 경험한 상황 태그. 열에 둘은 아직 경험이 없다.
INSERT INTO caregiver_option (member_id, kind, tag_code, exp_count)
SELECT m.member_id, 'EXP', g.tag_code, mod(crc32(concat('횟수',g.tag_code,'_',m.i)),8)+1
FROM (SELECT member_id, cast(substring(member_id,4) AS unsigned) i
      FROM member WHERE member_type='CAREGIVER' AND member_id LIKE 'cgv%') m
CROSS JOIN (SELECT tag_code, row_number() OVER (ORDER BY sort_no) n FROM tag WHERE tag_kind='SITUATION') g
WHERE mod(crc32(concat('경험',g.tag_code,'_',m.i)),100) < 14;

-- ── 발표용 bbb
INSERT INTO caregiver_option (member_id, kind, code_value) VALUES
('bbb','TARGET','SENIOR'), ('bbb','TARGET','DISABLED'),
('bbb','REGION','해운대구'), ('bbb','REGION','수영구'),
('bbb','TASK','식사 보조'), ('bbb','TASK','병원 동행'), ('bbb','TASK','투약 확인'),
('bbb','TASK','이동·외출 보조'), ('bbb','TASK','말벗·산책'), ('bbb','TASK','간단한 가사');
INSERT INTO caregiver_option (member_id, kind, tag_code, exp_count) VALUES
('bbb','EXP','S01',3), ('bbb','EXP','S02',5), ('bbb','EXP','S03',2);
-- ════════ 돌봄 요청서 ════════

INSERT INTO care_request (member_id, target_type, age_range, target_gender, mobility,
  gu, dong, care_type, start_date, end_date, day_bit, start_time, end_time,
  pay, pay_nego, pref_gender, situation, offer_yn, status, caregiver_id,
  matched_date, done_date, rating, review, review_date, reg_date)
WITH RECURSIVE seq(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM seq WHERE i < 400)
SELECT
  concat('usr', lpad(mod(crc32(concat('작성자',i)),300)+1,3,'0')),
  t.code, t.age,
  elt(mod(crc32(concat('대상성별',i)),10)+1,'F','F','F','F','F','F','M','M','M','M'),
  elt(mod(crc32(concat('거동',i)),5)+1,'ALONE','HELP','HELP','WHEEL','BED'),
  z.area2,
  z.area3,
  elt(mod(crc32(concat('형태',i)),4)+1,'REGULAR','REGULAR','REGULAR','ONEDAY'),
  date_add('2026-09-01', interval mod(crc32(concat('시작일',i)),120) day),
  date_add('2026-09-01', interval mod(crc32(concat('시작일',i)),120) + 30 + mod(crc32(concat('기간',i)),120) day),
  concat(
    if(mod(crc32(concat('요월',i)),10) < 6,'1','0'),
    if(mod(crc32(concat('요화',i)),10) < 6,'1','0'),
    if(mod(crc32(concat('요수',i)),10) < 6,'1','0'),
    if(mod(crc32(concat('요목',i)),10) < 6,'1','0'),
    if(mod(crc32(concat('요금',i)),10) < 6,'1','0'),
    if(mod(crc32(concat('요토',i)),10) < 3,'1','0'),
    if(mod(crc32(concat('요일',i)),10) < 2,'1','0')),
  sec_to_time(if(mod(crc32(concat('요야간',i)),10) = 0, 21*3600,
                 7*3600 + mod(crc32(concat('요시작',i)),15)*1800)),
  sec_to_time(mod(
     if(mod(crc32(concat('요야간',i)),10) = 0, 21*3600, 7*3600 + mod(crc32(concat('요시작',i)),15)*1800)
     + (3 + mod(crc32(concat('요길이',i)),7))*3600, 86400)),
  if(mod(crc32(concat('요금액',i)),10) < 2, 0, 12000 + mod(crc32(concat('요금액2',i)),10)*1000),
  if(mod(crc32(concat('요협의',i)),10) < 5,'Y','N'),
  elt(mod(crc32(concat('선호성별',i)),10)+1,'','','','','','','F','F','F','M'),
  concat(t.sit, elt(mod(crc32(concat('말투',i)),4)+1,
    ' 잘 부탁드립니다.',' 성실하신 분을 찾습니다.',' 편하게 연락 주세요.',' 오래 함께하실 분이면 좋겠습니다.')),
  if(mod(crc32(concat('제안받기',i)),10) < 7,'Y','N'),
  st.status,
  if(st.status in ('MATCHED','DONE'), concat('cgv', lpad(mod(crc32(concat('확정',i)),500)+1,3,'0')), null),
  if(st.status in ('MATCHED','DONE'),
     date_add('2026-09-01', interval mod(crc32(concat('시작일',i)),120) + 3 day), null),
  if(st.status = 'DONE',
     date_add('2026-09-01', interval mod(crc32(concat('시작일',i)),120) + 40 day), null),
  if(st.status = 'DONE', 3 + mod(crc32(concat('별점',i)),3), 0),
  if(st.status = 'DONE', elt(mod(crc32(concat('후기글',i)),6)+1,
     '시간 약속을 잘 지켜 주셨습니다. 어머니도 편안해하셨어요.',
     '꼼꼼하게 챙겨 주셔서 마음이 놓였습니다.',
     '처음이라 걱정했는데 잘 맞춰 주셨습니다.',
     '친절하시고 성실하셨습니다. 다음에도 부탁드리고 싶습니다.',
     '연락이 잘 되고 상황을 자세히 알려 주셔서 좋았습니다.',
     '어르신과 잘 지내 주셨습니다. 감사합니다.'), null),
  if(st.status = 'DONE',
     date_add('2026-09-01', interval mod(crc32(concat('시작일',i)),120) + 41 day), null),
  date_add('2026-08-20', interval mod(crc32(concat('작성일',i)),110) day)
FROM seq
JOIN LATERAL (SELECT
    elt(mod(crc32(concat('대상',seq.i)),10)+1,'SENIOR','SENIOR','SENIOR','SENIOR','SENIOR','SENIOR','DISABLED','DISABLED','INFANT','INFANT') code,
    elt(mod(crc32(concat('연령',seq.i)),4)+1,'60대','70대','80대','90대 이상') age,
    elt(mod(crc32(concat('상황글',seq.i)),8)+1,
      '퇴원 후 회복 중인 어머니를 돌봐주실 분을 찾습니다. 걷기 힘들어하셔서 부축이 필요합니다.',
      '치매 초기 진단을 받으셨습니다. 기억력이 예전 같지 않으셔서 곁에 계셔 주실 분이 필요합니다.',
      '거동이 불편하셔서 식사와 이동에 도움이 필요합니다.',
      '혼자 계시는 시간이 길어 말벗이 되어 주실 분을 찾습니다.',
      '병원 통원이 잦아 동행해 주실 분이 필요합니다.',
      '욕창이 생기지 않게 체위 변경을 도와주실 분을 찾습니다.',
      '수술 후 재활 중이라 일상생활 보조가 필요합니다.',
      '약을 자주 잊으셔서 투약을 챙겨 주실 분이 필요합니다.') sit) t
JOIN LATERAL (SELECT elt(mod(crc32(concat('상태',seq.i)),20)+1,
    'RECRUIT','RECRUIT','RECRUIT','RECRUIT','RECRUIT','RECRUIT',
    'MATCHED','MATCHED','MATCHED','MATCHED',
    'DONE','DONE','DONE','DONE','DONE','DONE','DONE',
    'CANCELED','CANCELED','EXPIRED') status) st
-- 요청서의 '동' 은 법정동 행에서 가져온다. 도로명에서 잘라 쓰면
-- "좌동로10번길" 이 "좌동" 이 되는 식으로 이상해진다.
JOIN LATERAL (SELECT area2, area3 FROM (
        SELECT area2, area3, row_number() OVER (ORDER BY zip_no) rn,
               count(*) OVER () tot
        FROM zipcode WHERE area3 LIKE '%동'
      ) q WHERE q.rn = mod(crc32(concat('요주소',seq.i)), q.tot)+1) z;
-- ════════ 발표용 요청서 ════════
--  aaa(보호자)가 낸 요청서. bbb(돌보미)와 조건이 잘 맞도록 두었다.
INSERT INTO care_request (member_id, target_type, age_range, target_gender, mobility, gu, dong,
  care_type, start_date, end_date, day_bit, start_time, end_time, pay, pay_nego,
  pref_gender, situation, offer_yn, status, reg_date) VALUES
('aaa','SENIOR','70대','F','HELP','해운대구','좌동','REGULAR','2026-10-01','2026-12-31',
 '1010100','09:00:00','14:00:00',15000,'Y','F',
 '퇴원 후 회복 중인 어머니를 돌봐주실 분을 찾습니다. 걷기 힘들어하셔서 부축이 필요하고, 기억력이 예전 같지 않으세요.',
 'Y','RECRUIT','2026-09-25 10:30:00');

SET @aaa_req = last_insert_id();
INSERT INTO request_option (request_no, kind, code_value) VALUES
(@aaa_req,'HELP','식사 보조'),(@aaa_req,'HELP','병원 동행'),(@aaa_req,'HELP','투약 확인'),
(@aaa_req,'HELP','이동·외출 보조'),(@aaa_req,'HELP','말벗·산책');
INSERT INTO request_option (request_no, kind, tag_code) VALUES
(@aaa_req,'SITUATION','S01'),(@aaa_req,'SITUATION','S02'),(@aaa_req,'SITUATION','S03');
-- ════════ 요청서 선택 항목 ════════
-- HELP : 돌봄 대상에 따라 고를 수 있는 항목이 다르다 (requestForm.jsp 와 같게)
INSERT INTO request_option (request_no, kind, code_value)
SELECT r.request_no, 'HELP', h.task
FROM care_request r
CROSS JOIN (
  SELECT 1 n,'식사 보조' task,        'SENIOR,DISABLED,ETC' tgt, 75 rate UNION ALL
  SELECT 2,'병원 동행',               'SENIOR,DISABLED,INFANT,ETC', 55 UNION ALL
  SELECT 3,'투약 확인',               'SENIOR,DISABLED,INFANT,ETC', 45 UNION ALL
  SELECT 4,'이동·외출 보조',          'SENIOR,DISABLED,ETC', 55 UNION ALL
  SELECT 5,'목욕·위생 보조',          'SENIOR,DISABLED,INFANT,ETC', 35 UNION ALL
  SELECT 6,'말벗·산책',               'SENIOR,ETC', 55 UNION ALL
  SELECT 7,'간단한 가사',             'SENIOR,DISABLED,INFANT,ETC', 35 UNION ALL
  SELECT 8,'야간 돌봄',               'SENIOR,DISABLED,INFANT,ETC', 20 UNION ALL
  SELECT 9,'의사소통 보조',           'DISABLED', 55 UNION ALL
  SELECT 10,'수유·이유식 보조',       'INFANT', 65 UNION ALL
  SELECT 11,'등하원·외출 보조',       'INFANT', 55 UNION ALL
  SELECT 12,'놀이·학습 보조',         'INFANT', 55) h
WHERE r.member_id != 'aaa'
  AND find_in_set(r.target_type, h.tgt) > 0
  AND mod(crc32(concat('요도움',h.n,'_',r.request_no)),100) < h.rate;

-- 도움을 하나도 안 고른 요청서는 식사 보조를 넣는다
INSERT INTO request_option (request_no, kind, code_value)
SELECT r.request_no, 'HELP', if(r.target_type='INFANT','수유·이유식 보조','식사 보조')
FROM care_request r
WHERE NOT EXISTS (SELECT 1 FROM request_option o WHERE o.request_no = r.request_no AND o.kind='HELP');

-- SITUATION : 대상에 맞는 상황 태그만 붙는다. 한 요청서에 세 개까지.
INSERT INTO request_option (request_no, kind, tag_code)
SELECT request_no, 'SITUATION', tag_code FROM (
  SELECT r.request_no, g.tag_code,
         row_number() OVER (PARTITION BY r.request_no
                            ORDER BY mod(crc32(concat('요태그순',g.tag_code,'_',r.request_no)),1000)) rn
  FROM care_request r
  JOIN tag g ON g.tag_kind='SITUATION' AND g.use_yn='Y'
            AND (g.target_type IS NULL OR g.target_type = r.target_type)
  WHERE r.member_id != 'aaa'
    AND mod(crc32(concat('요태그',g.tag_code,'_',r.request_no)),100) < 22
) t WHERE rn <= 3;
-- ════════ 돌보미 통계를 실제 기록으로 다시 맞춘다 ════════
--  앞에서 평점·후기 수를 임의로 넣었는데, 요청서에 달린 실제 후기와 어긋나면
--  "후기 12개라면서 목록에는 왜 3개뿐이냐" 는 질문을 받는다. 집계로 덮어쓴다.
UPDATE caregiver c
LEFT JOIN (
  SELECT caregiver_id, count(*) cnt, round(avg(rating),1) avg_r
  FROM care_request
  WHERE status='DONE' AND caregiver_id IS NOT NULL AND rating > 0
  GROUP BY caregiver_id
) s ON s.caregiver_id = c.member_id
SET c.review_count      = ifnull(s.cnt, 0),
    c.avg_rating        = ifnull(s.avg_r, 0.0),
    c.match_done_count  = ifnull(s.cnt, 0)
WHERE c.member_id != 'bbb';

-- 발표용 bbb 에게는 완료된 돌봄을 몇 건 붙여 준다
UPDATE care_request SET caregiver_id='bbb'
WHERE status='DONE' AND rating > 0
ORDER BY request_no LIMIT 12;

UPDATE caregiver c
JOIN (SELECT count(*) cnt, round(avg(rating),1) avg_r FROM care_request
      WHERE status='DONE' AND caregiver_id='bbb' AND rating>0) s
SET c.review_count = s.cnt, c.avg_rating = s.avg_r, c.match_done_count = s.cnt + 6
WHERE c.member_id = 'bbb';
-- 발표용 bbb 의 후기는 좋은 평가로 둔다. 추천 1위로 보여 줄 돌보미이기 때문이다.
UPDATE care_request SET rating = 4 + mod(crc32(concat('bbb별점',request_no)),2),
  review = elt(mod(crc32(concat('bbb후기',request_no)),5)+1,
    '어머니를 친정 딸처럼 살펴 주셨습니다. 늘 웃으면서 대해 주셔서 감사했어요.',
    '치매 초기라 걱정이 많았는데 차분하게 잘 이끌어 주셨습니다.',
    '시간 약속을 한 번도 어기신 적이 없습니다. 믿고 맡길 수 있었어요.',
    '병원 동행할 때 의사 말씀을 자세히 적어서 알려 주셨습니다.',
    '식사를 잘 못 드시던 아버지가 잘 드시게 됐습니다. 고맙습니다.')
WHERE caregiver_id = 'bbb' AND status = 'DONE';

UPDATE caregiver c
JOIN (SELECT count(*) cnt, round(avg(rating),1) avg_r FROM care_request
      WHERE status='DONE' AND caregiver_id='bbb') s
SET c.review_count = s.cnt, c.avg_rating = s.avg_r
WHERE c.member_id = 'bbb';
-- ════════ 연결(대화방)과 메시지 ════════
-- 모집 중이거나 매칭된 요청서에 문의가 달린다. 한 요청서에 최대 5명까지.
INSERT INTO care_link (request_no, caregiver_id, started_by, status,
                       offer_start, offer_end, offer_pay, offer_msg, offer_date, reply_date, reg_date)
SELECT request_no, caregiver_id, started_by, status,
       if(status in ('OFFERED','ACCEPTED'), offer_start, null),
       if(status in ('OFFERED','ACCEPTED'), offer_end, null),
       if(status in ('OFFERED','ACCEPTED'), offer_pay, null),
       if(status in ('OFFERED','ACCEPTED'),
          '말씀하신 조건으로 도와드릴 수 있습니다. 확인해 주시면 감사하겠습니다.', null),
       if(status in ('OFFERED','ACCEPTED'), date_add(reg_date, interval 1 day), null),
       if(status = 'ACCEPTED', date_add(reg_date, interval 2 day), null),
       reg_date
FROM (
  SELECT *, row_number() OVER (PARTITION BY request_no, caregiver_id ORDER BY reg_date) rn FROM (
  SELECT r.request_no,
         concat('cgv', lpad(mod(crc32(concat('문의',n.k,'_',r.request_no)),500)+1,3,'0')) caregiver_id,
         if(mod(crc32(concat('시작한쪽',n.k,'_',r.request_no)),10) < 7,'USER','CAREGIVER') started_by,
         elt(mod(crc32(concat('문의상태',n.k,'_',r.request_no)),10)+1,
             'CHAT','CHAT','CHAT','CHAT','OFFERED','OFFERED','ACCEPTED','REJECTED','CLOSED','CHAT') status,
         r.start_date offer_start, r.end_date offer_end,
         ifnull(nullif(r.pay,0),15000) + mod(crc32(concat('제안금액',n.k,'_',r.request_no)),3)*1000 offer_pay,
         date_add(r.reg_date, interval mod(crc32(concat('문의일',n.k,'_',r.request_no)),5) day) reg_date
  FROM care_request r
  JOIN (SELECT 1 k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5) n
  WHERE r.status IN ('RECRUIT','MATCHED','DONE')
    AND mod(crc32(concat('문의여부',n.k,'_',r.request_no)),100) < 30
) q ) t
-- 같은 돌보미가 한 요청서에 두 번 걸리지 않게 첫 줄만 남긴다.
-- GROUP BY 로 지우면 sql_mode=only_full_group_by 에 걸린다.
WHERE rn = 1;

-- 대화 메시지
INSERT INTO chat_message (link_no, sender_id, content, read_yn, reg_date)
SELECT l.link_no,
       if(mod(crc32(concat('보낸이',n.k,'_',l.link_no)),2)=0, r.member_id, l.caregiver_id),
       elt(mod(crc32(concat('말',n.k,'_',l.link_no)),10)+1,
         '안녕하세요. 요청서 보고 연락드립니다.',
         '네 안녕하세요. 언제부터 가능하실까요?',
         '다음 주 월요일부터 가능합니다.',
         '혹시 병원 동행도 해 주실 수 있나요?',
         '네 가능합니다. 통원 일정 알려 주시면 맞춰 보겠습니다.',
         '어머니가 거동이 불편하셔서 부축이 필요합니다.',
         '경험이 있어서 괜찮습니다. 걱정하지 않으셔도 됩니다.',
         '금액은 시간당 얼마로 생각하시나요?',
         '요청하신 금액이면 괜찮습니다.',
         '그럼 한번 뵙고 말씀 나누면 좋겠습니다.'),
       if(mod(crc32(concat('읽음',n.k,'_',l.link_no)),10) < 8,'Y','N'),
       date_add(l.reg_date, interval mod(crc32(concat('말시각',n.k,'_',l.link_no)),2880) minute)
FROM care_link l
JOIN care_request r ON r.request_no = l.request_no
JOIN (SELECT 1 k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
      UNION ALL SELECT 5 UNION ALL SELECT 6) n
WHERE mod(crc32(concat('말여부',n.k,'_',l.link_no)),10) < 7;
-- ════════ 쉐어 — 기관 · 제품 · 실물 · 대여 ════════

-- 기관 회원 30곳
INSERT INTO member (member_id, passwd, member_type, name, phone, email, zipcode, addr1, addr2, gu, status)
WITH RECURSIVE seq(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM seq WHERE i < 30)
SELECT concat('agn', lpad(i,2,'0')), sha2('1234',256), 'AGENCY',
       concat(z.area2, elt(mod(crc32(concat('기관이름',i)),5)+1,
              ' 복지용구','케어센터',' 복지용구대여소',' 실버케어',' 돌봄센터')),
       concat('051-', lpad(mod(crc32(concat('기관폰1',i)),900)+100,3,'0'), '-', lpad(mod(crc32(concat('기관폰2',i)),9000)+1000,4,'0')),
       concat('agn', lpad(i,2,'0'), '@care.kr'),
       z.zipcode, concat('부산광역시 ', z.area2, ' ', z.area3), concat(mod(crc32(concat('기관상세',i)),50)+1, '호'),
       z.area2, 'ACTIVE'
FROM seq
JOIN LATERAL (SELECT zipcode, area2, area3 FROM (
        SELECT zipcode, area2, area3, row_number() OVER (ORDER BY zip_no) rn,
               count(*) OVER () tot
        FROM zipcode WHERE area3 LIKE '%로' OR area3 LIKE '%길'
      ) q WHERE q.rn = mod(crc32(concat('기관주소',seq.i)), q.tot)+1) z;

INSERT INTO agency (member_id, agency_name, agency_type, agency_code, biz_no,
                    zipcode, addr1, addr2, gu, phone, open_time, intro, approve_status)
SELECT m.member_id, m.name,
       elt(mod(crc32(concat('기관종류',m.i)),3)+1,'PUBLIC','BRANCH','RENTAL'),   -- 5.3 agency.agency_type
       concat('BS', lpad(m.i,4,'0')),
       concat(lpad(mod(crc32(concat('사업자1',m.i)),900)+100,3,'0'),'-',
              lpad(mod(crc32(concat('사업자2',m.i)),90)+10,2,'0'),'-',
              lpad(mod(crc32(concat('사업자3',m.i)),90000)+10000,5,'0')),
       m.zipcode, m.addr1, m.addr2, m.gu, m.phone,
       elt(mod(crc32(concat('운영시간',m.i)),3)+1,
           '평일 09:00~18:00 / 토요일 09:00~13:00 / 일요일·공휴일 휴무',
           '평일 09:30~18:30 / 주말 휴무',
           '평일 09:00~19:00 / 토요일 10:00~15:00'),
       elt(mod(crc32(concat('기관소개',m.i)),4)+1,
           '장기요양등급 보유자에게 복지용구를 대여해 드립니다. 상담 후 방문 설치도 가능합니다.',
           '어르신과 장애인을 위한 복지용구를 갖추고 있습니다. 편하게 문의 주세요.',
           '소독과 점검을 마친 물품만 내어 드립니다. 반납 전 연락 주시면 수거해 드립니다.',
           '지역 어르신을 위해 운영하는 대여소입니다. 등급이 없으셔도 이용하실 수 있습니다.'),
       elt(mod(crc32(concat('기관승인',m.i)),10)+1,
           'APPROVED','APPROVED','APPROVED','APPROVED','APPROVED',
           'APPROVED','APPROVED','APPROVED','PENDING','PENDING')
FROM (SELECT member_id, name, zipcode, addr1, addr2, gu, phone,
             cast(substring(member_id,4) AS unsigned) i
      FROM member WHERE member_type='AGENCY') m;

-- 기관 이름이 겹치지 않게 한다
--   위 식은 "구 이름 + 꼬리 다섯 가지" 라서 같은 구에 기관이 둘이면 이름이 겹친다
--   (30곳 중 이름이 다른 건 25개였다). 물품 검색에 같은 이름이 두 번 나오지 않도록
--   번호가 뒤인 쪽을 기관 유형에 맞는 이름으로 바꾼다. 기관 회원 이름(member.name)도 같은 값이다.
--     공단 지정 사업소 → ○○ 복지용구사업소   일반 렌탈 업체 → ○○ 렌탈   공공기관 → ○○ 대여센터
UPDATE agency a
  JOIN member m ON m.member_id = a.member_id
  JOIN (SELECT 'agn21' id, '금정구 복지용구대여소' old_name, '금정 늘봄 복지용구사업소' new_name UNION ALL
        SELECT 'agn29',    '금정구케어센터',                  '금정 메디렌탈'                     UNION ALL
        SELECT 'agn28',    '부산진구 복지용구',               '부산진 의료기 렌탈'                UNION ALL
        SELECT 'agn12',    '사상구 복지용구대여소',           '사상구 보조기기 대여센터'          UNION ALL
        SELECT 'agn11',    '서구 복지용구',                   '서구 한빛 복지용구사업소') n
    ON n.id = a.member_id AND n.old_name = a.agency_name
   SET a.agency_name = n.new_name,
       m.name        = n.new_name;

-- 제품 : 기관마다 4~9종
INSERT INTO product (agency_no, category, target_type, item_name, maker, model_name, spec,
                     rent_fee, max_days, benefit_yn, avg_satisfaction, rental_count)
SELECT a.agency_no, p.cat, p.tgt, p.nm,
       elt(mod(crc32(concat('제조사',p.n,'_',a.agency_no)),5)+1,'대세엠케어','영원메디칼','한솔케어','미래케어','디에스메디)'),
       concat(elt(mod(crc32(concat('모델',p.n,'_',a.agency_no)),3)+1,'DS','YW','HS'), '-', 100 + mod(crc32(concat('모델번호',p.n,'_',a.agency_no)),900)),
       p.spec,
       p.fee, elt(mod(crc32(concat('최대일',p.n,'_',a.agency_no)),3)+1, 30, 90, 180),
       if(p.tgt = 'SENIOR' AND a.agency_type = 'BRANCH', 'Y', 'N'),   -- 급여는 공단 지정 사업소의 어르신 복지용구에만 (설계서 1.4 · 4.2)
       0.0, 0
FROM agency a
CROSS JOIN (
  -- n · 분류(cat) · 대상(tgt) · 품목(nm) · 규격(spec) · 월 대여료(fee)
  SELECT  1 n,'이동 보조' cat,'SENIOR'   tgt,'수동 휠체어' nm,'접이식 · 최대 하중 100kg' spec,  30000 fee UNION ALL
  SELECT  2,'이동 보조','DISABLED','전동 휠체어','충전식 · 1회 충전 20km',                      90000 UNION ALL
  SELECT  3,'보행 보조','SENIOR','보행기(워커)','높이 조절 · 바퀴 4개',                         15000 UNION ALL
  SELECT  4,'보행 보조','SENIOR','실버카','좌석 겸용 · 장바구니 포함',                          20000 UNION ALL
  SELECT  5,'침대 · 침구','SENIOR','전동 침대','3모터 · 매트리스 포함',                        120000 UNION ALL
  SELECT  6,'침대 · 침구','SENIOR','욕창 예방 매트리스','교대 부양식 · 자동 펌프',              45000 UNION ALL
  SELECT  7,'목욕 관련','SENIOR','목욕 의자','미끄럼 방지 · 등받이',                            12000 UNION ALL
  SELECT  8,'목욕 관련','SENIOR','이동 욕조','접이식 · 배수 호스 포함',                         25000 UNION ALL
  SELECT  9,'배변 관련','SENIOR','이동 변기','팔걸이 · 소변통 분리',                            18000 UNION ALL
  SELECT 10,'배변 관련','SENIOR','간이 변기','경량 · 세척 편리',                                10000 UNION ALL
  SELECT 11,'자세 유지','SENIOR','자세 변환 쿠션','체위 변경용 · 커버 세탁 가능',               14000 UNION ALL
  SELECT 12,'이동 보조','SENIOR','이동 리프트','전동식 · 최대 하중 150kg',                     150000 UNION ALL
  -- 영유아 용품 (설계서 1.4). 품목은 설계서의 예시를 그대로 쓴다
  SELECT 13,'수유 · 이유','INFANT','유축기','전동식 · 2단계 흡입',                              25000 UNION ALL
  SELECT 14,'수유 · 이유','INFANT','젖병 소독기','UV 살균 · 건조 겸용',                          15000 UNION ALL
  SELECT 15,'아기 이동','INFANT','카시트','신생아 겸용 · ISOFIX',                                35000 UNION ALL
  SELECT 16,'아기 위생','INFANT','아기 욕조','접이식 · 온도계 포함',                             12000 UNION ALL
  SELECT 17,'아기 위생','INFANT','아기 체중계','0.01kg 단위 · 신장 측정 겸용',                   18000 UNION ALL
  -- 장애인 보조기기 (설계서 1.4). 전동 휠체어는 위 2번
  SELECT 18,'이동 보조','DISABLED','이동식 경사로','알루미늄 · 길이 120cm',                      22000 UNION ALL
  SELECT 19,'의사소통 · 학습 보조','DISABLED','의사소통 보조기기','버튼형 · 음성 출력',          40000 UNION ALL
  SELECT 20,'의사소통 · 학습 보조','DISABLED','확대독서기','휴대형 · 최대 15배',                 55000) p
WHERE mod(crc32(concat('제품',p.n,'_',a.agency_no)),100) < 50;

-- 실물 : 제품마다 1~5대
INSERT INTO item (product_no, mgmt_no, grade, status, last_clean_date)
SELECT p.product_no,
       concat('IT', lpad(p.product_no,4,'0'), '-', lpad(n.k,2,'0')),
       elt(mod(crc32(concat('등급',n.k,'_',p.product_no)),10)+1,'H','H','H','H','H','M','M','M','M','L'),   -- 5.3 item.grade 상 · 중 · 하
       elt(mod(crc32(concat('실물상태',n.k,'_',p.product_no)),10)+1,
           'AVAILABLE','AVAILABLE','AVAILABLE','AVAILABLE','AVAILABLE','AVAILABLE',
           'RENTED','RENTED','CHECKING','REPAIR'),   -- DB 설계서 5.3 의 item.status 코드
       date_sub('2026-09-28', interval mod(crc32(concat('소독일',n.k,'_',p.product_no)),90) day)
FROM product p
JOIN (SELECT 1 k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5) n
WHERE n.k <= mod(crc32(concat('대수',p.product_no)),5)+1;
-- ════════ 대여 ════════
--  ① 지금 나가 있는 것 : item.status='RENTED' 인 실물마다 진행 중인 대여를 하나씩 만든다.
--     이렇게 해야 "실물은 대여 중인데 대여 기록이 없다" 는 모순이 생기지 않는다.
INSERT INTO rental (product_no, item_no, member_id, start_date, period_days, due_date, visit_datetime,
                    user_name, user_relation, user_phone, grade_agree_yn, request_memo,
                    status, rent_date, reg_date)
SELECT i.product_no, i.item_no,
       concat('usr', lpad(mod(crc32(concat('대여자',i.item_no)),300)+1,3,'0')),
       d.sd, d.days, date_add(d.sd, interval d.days day),
       timestamp(d.sd, '14:00:00'),
       concat(elt(mod(crc32(concat('사용자성',i.item_no)),10)+1,'김','이','박','최','정','강','조','윤','장','임'),
              elt(mod(crc32(concat('사용자이름',i.item_no)),8)+1,'복순','정자','말순','영수','순덕','기철','명자','달수')),
       elt(mod(crc32(concat('관계',i.item_no)),5)+1,'어머니','아버지','본인','할머니','할아버지'),
       concat('010-', lpad(mod(crc32(concat('사용폰1',i.item_no)),9000)+1000,4,'0'), '-',
                      lpad(mod(crc32(concat('사용폰2',i.item_no)),9000)+1000,4,'0')),
       if(mod(crc32(concat('등급동의',i.item_no)),10) < 6,'Y','N'),
       elt(mod(crc32(concat('요청메모',i.item_no)),4)+1,
           '오전에 방문하면 좋겠습니다.','엘리베이터가 없는 3층입니다.',
           '설치까지 부탁드립니다.',''),
       if(date_add(d.sd, interval d.days day) < '2026-09-28', 'OVERDUE', 'RENTED'),
       d.sd,
       date_sub(d.sd, interval 2 day)
FROM item i
JOIN LATERAL (SELECT
       date_sub('2026-09-28', interval mod(crc32(concat('대여시작',i.item_no)),100) day) sd,
       elt(mod(crc32(concat('대여기간',i.item_no)),4)+1, 30, 60, 90, 180) days) d
WHERE i.status = 'RENTED';

--  ② 지난 대여 : 이미 반납한 것들
INSERT INTO rental (product_no, item_no, member_id, start_date, period_days, due_date, visit_datetime,
                    user_name, user_relation, user_phone, grade_agree_yn,
                    status, rent_date, return_date, check_result, check_memo, reg_date)
SELECT i.product_no, i.item_no,
       concat('usr', lpad(mod(crc32(concat('옛대여자',n.k,'_',i.item_no)),300)+1,3,'0')),
       d.sd, d.days, date_add(d.sd, interval d.days day),
       timestamp(d.sd, '11:00:00'),
       concat(elt(mod(crc32(concat('옛성',n.k,'_',i.item_no)),10)+1,'김','이','박','최','정','강','조','윤','장','임'),
              elt(mod(crc32(concat('옛이름',n.k,'_',i.item_no)),8)+1,'복순','정자','말순','영수','순덕','기철','명자','달수')),
       elt(mod(crc32(concat('옛관계',n.k,'_',i.item_no)),5)+1,'어머니','아버지','본인','할머니','할아버지'),
       concat('010-', lpad(mod(crc32(concat('옛폰1',n.k,'_',i.item_no)),9000)+1000,4,'0'), '-',
                      lpad(mod(crc32(concat('옛폰2',n.k,'_',i.item_no)),9000)+1000,4,'0')),
       if(mod(crc32(concat('옛동의',n.k,'_',i.item_no)),10) < 6,'Y','N'),
       'RETURNED', d.sd,
       date_add(d.sd, interval d.days + mod(crc32(concat('반납늦',n.k,'_',i.item_no)),5) day),
       elt(mod(crc32(concat('점검',n.k,'_',i.item_no)),10)+1,'NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','REPAIR'),   -- 5.3 rental.check_result
       elt(mod(crc32(concat('점검글',n.k,'_',i.item_no)),4)+1,'이상 없습니다.','소독 후 보관했습니다.','가벼운 흠집이 있습니다.',''),
       date_sub(d.sd, interval 3 day)
FROM item i
JOIN (SELECT 1 k UNION ALL SELECT 2) n
JOIN LATERAL (SELECT
       date_sub('2026-09-28', interval 200 + mod(crc32(concat('옛시작',n.k,'_',i.item_no)),300) day) sd,
       elt(mod(crc32(concat('옛기간',n.k,'_',i.item_no)),4)+1, 30, 60, 90, 180) days) d
WHERE mod(crc32(concat('옛대여여부',n.k,'_',i.item_no)),10) < 4;

--  ③ 아직 처리되지 않은 신청 : 기관 대시보드에서 "오늘 처리할 일" 로 뜬다
INSERT INTO rental (product_no, item_no, member_id, start_date, period_days, due_date, visit_datetime,
                    user_name, user_relation, user_phone, grade_agree_yn, request_memo, status, reg_date)
SELECT t.product_no,
       /* 실물은 기관이 승인할 때 정해진다. 승인 전이면 비워 둔다 (RNT-02) */
       if(t.status = 'APPROVED', t.item_no, NULL),
       t.member_id, t.start_date, t.period_days, t.due_date, t.visit_datetime,
       t.user_name, t.user_relation, t.user_phone, t.grade_agree_yn, t.request_memo,
       t.status, t.reg_date
FROM (
SELECT i.product_no, i.item_no,
       concat('usr', lpad(mod(crc32(concat('신청자',i.item_no)),300)+1,3,'0')) member_id,
       date_add('2026-09-28', interval mod(crc32(concat('신청시작',i.item_no)),14)+1 day) start_date,
       elt(mod(crc32(concat('신청기간',i.item_no)),4)+1, 30, 60, 90, 180) period_days,
       date_add('2026-09-28', interval mod(crc32(concat('신청시작',i.item_no)),14)+31 day) due_date,
       timestamp(date_add('2026-09-28', interval mod(crc32(concat('신청시작',i.item_no)),14)+1 day), '15:00:00') visit_datetime,
       concat(elt(mod(crc32(concat('신성',i.item_no)),10)+1,'김','이','박','최','정','강','조','윤','장','임'),
              elt(mod(crc32(concat('신이름',i.item_no)),8)+1,'복순','정자','말순','영수','순덕','기철','명자','달수')) user_name,
       elt(mod(crc32(concat('신관계',i.item_no)),5)+1,'어머니','아버지','본인','할머니','할아버지') user_relation,
       concat('010-', lpad(mod(crc32(concat('신폰1',i.item_no)),9000)+1000,4,'0'), '-',
                      lpad(mod(crc32(concat('신폰2',i.item_no)),9000)+1000,4,'0')) user_phone,
       if(mod(crc32(concat('신동의',i.item_no)),10) < 6,'Y','N') grade_agree_yn,
       elt(mod(crc32(concat('신메모',i.item_no)),3)+1,'가능한 빨리 받고 싶습니다.','주말에 방문 가능하신가요?','') request_memo,
       elt(mod(crc32(concat('신상태',i.item_no)),10)+1,
           'REQUESTED','REQUESTED','REQUESTED','REQUESTED','REQUESTED','REQUESTED',
           'APPROVED','APPROVED','REJECTED','CANCELED') status,
       date_sub('2026-09-28', interval mod(crc32(concat('신청일',i.item_no)),7) day) reg_date
FROM item i
WHERE i.status = 'AVAILABLE'
  AND mod(crc32(concat('신청여부',i.item_no)),10) < 3
) t;

--  ④ 승인된 신청이 잡고 있는 실물은 예약 상태로 바꾼다 (RNT-02)
--     승인 = 실물 1대를 배정한 것이므로 그 실물은 더 이상 대여 가능이 아니다.
UPDATE item i
  JOIN rental r ON r.item_no = i.item_no
   SET i.status = 'RESERVED'
 WHERE r.status = 'APPROVED';

-- 제품 통계를 실제 대여 기록으로 맞춘다
UPDATE product p
LEFT JOIN (SELECT i.product_no, count(*) cnt FROM rental r JOIN item i ON i.item_no = r.item_no
           WHERE r.status IN ('RENTED','RETURNED','OVERDUE') GROUP BY i.product_no) s
  ON s.product_no = p.product_no
SET p.rental_count = ifnull(s.cnt,0),
    p.avg_satisfaction = if(ifnull(s.cnt,0) = 0, 0.0,
                            round(3.5 + mod(crc32(concat('만족도',p.product_no)),16)/10.0, 1));
-- ════════ 배송 수령 시연 데이터 ════════
--  화면 12 대여 신청에서 "배송(실비)" 을 고르면 받는 분 정보를 받는다.
--  신청 965건 가운데 일부를 배송 건으로 바꿔 둔다.
--    · 휠체어·침대처럼 부피가 큰 것(이동 보조 · 침대 · 침구)은 방문만 둔다.
--    · 배송이면 방문 일시가 없으므로 visit_datetime 을 비운다.
--    · 10건 중 7건은 신청하신 분이 직접 받고, 3건은 실제 쓰실 분이 받는다.
--    · 10건 중 8건은 회원 주소 그대로, 2건은 같은 구의 다른 집으로 보낸다
--      (따로 사시는 부모님 댁으로 보내는 경우).
UPDATE rental r
  JOIN member  m ON m.member_id  = r.member_id
  JOIN product p ON p.product_no = r.product_no
   SET r.get_type       = 'DELIVERY',
       r.visit_datetime = NULL,
       r.recv_name  = if(mod(crc32(concat('받는분', r.rental_no)), 10) < 7, m.name,  r.user_name),
       r.recv_phone = if(mod(crc32(concat('받는분', r.rental_no)), 10) < 7, m.phone, r.user_phone),
       r.recv_addr  = if(mod(crc32(concat('받는주소', r.rental_no)), 10) < 8,
                         concat(m.addr1, ' ', m.addr2),
                         ifnull((SELECT concat(z.area1, ' ', z.area2, ' ', z.area3, ' ',
                                               mod(crc32(concat('번지', r.rental_no)), 80) + 1, ' ',
                                               mod(crc32(concat('호수', r.rental_no)), 15) + 1, '0',
                                               mod(crc32(concat('호수2', r.rental_no)), 9) + 1, '호')
                                   FROM zipcode z
                                  WHERE z.area2 = m.gu
                                  ORDER BY crc32(concat(z.zip_no, r.rental_no))
                                  LIMIT 1),
                                concat(m.addr1, ' ', m.addr2)))
 WHERE p.category NOT IN ('이동 보조', '침대 · 침구')
   AND mod(crc32(concat('배송여부', r.rental_no)), 100) < 20;

-- ════════ 커뮤니티 ════════

-- 게시글 320건
INSERT INTO board (member_id, category, title, content, gu, rental_no, satisfaction,
                   status, hit, reg_date)
WITH RECURSIVE seq(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM seq WHERE i < 320)
SELECT
  w.writer, c.cat, c.title,
  concat(c.body, ' ', elt(mod(crc32(concat('본문끝',i)),5)+1,
    '혹시 겪어 보신 분 계시면 말씀 부탁드립니다.',
    '도움이 되셨으면 좋겠습니다.',
    '저와 같은 상황이신 분들께 도움이 되길 바랍니다.',
    '조언 주시면 감사하겠습니다.',
    '읽어 주셔서 고맙습니다.')),
  m.gu,
  null, null,
  if(mod(crc32(concat('글상태',i)),50) = 0, 'HIDDEN', 'NORMAL'),
  mod(crc32(concat('조회',i)),400),
  date_add('2026-06-01', interval mod(crc32(concat('글작성일',i)),119) day)
FROM seq
JOIN LATERAL (SELECT concat(
       elt(mod(crc32(concat('글쓴이유형',seq.i)),10)+1,'usr','usr','usr','usr','usr','usr','usr','cgv','cgv','cgv'),
       lpad(mod(crc32(concat('글쓴이번호',seq.i)),
            if(mod(crc32(concat('글쓴이유형',seq.i)),10) < 7, 300, 500))+1, 3,'0')) writer) w
JOIN member m ON m.member_id = w.writer
JOIN LATERAL (SELECT * FROM (
  SELECT 'QNA' cat,'치매 초기 어머니, 낮에 혼자 두어도 될까요' title,
         '두 달 전에 치매 초기 진단을 받으셨습니다. 아직 일상생활은 하시는데 가스불을 깜빡하신 적이 있어 걱정입니다.' body, 1 n UNION ALL
  SELECT 'QNA','전동 침대 대여 기간은 보통 얼마로 하나요',
         '어머니가 거동이 불편해지셔서 전동 침대를 알아보고 있습니다. 처음이라 기간을 어떻게 잡아야 할지 모르겠습니다.', 2 UNION ALL
  SELECT 'QNA','장기요양등급 신청은 어디서 하나요',
         '아버지가 최근에 많이 약해지셔서 등급 신청을 해 보려고 합니다. 절차를 아시는 분 계실까요.', 3 UNION ALL
  SELECT 'QNA','돌보미 분께 식사를 차려 드려야 하나요',
         '처음 돌봄을 맡기게 되었는데 이런 것도 여쭤봐야 하나 싶어 글 올립니다.', 4 UNION ALL
  SELECT 'INFO','휠체어 고를 때 확인하면 좋은 것 세 가지',
         '여러 번 빌려 보면서 알게 된 점을 적습니다. 첫째 좌석 폭, 둘째 무게, 셋째 접었을 때 크기입니다.', 5 UNION ALL
  SELECT 'INFO','복지용구 급여 품목과 자부담 정리',
         '등급이 있으시면 연간 한도 안에서 자부담 15퍼센트로 이용하실 수 있습니다. 품목마다 한도가 다릅니다.', 6 UNION ALL
  SELECT 'INFO','욕창 예방, 체위 변경은 두 시간마다',
         '병원에서 배운 대로 두 시간에 한 번씩 자세를 바꿔 드리고 있습니다. 매트리스도 도움이 됩니다.', 7 UNION ALL
  SELECT 'INFO','병원 동행 전에 챙기면 좋은 것',
         '신분증, 약봉투, 이전 검사지, 그리고 여쭤볼 것을 적은 메모를 챙기면 진료가 훨씬 수월합니다.', 8 UNION ALL
  SELECT 'REVIEW','전동 침대 세 달 써 본 후기',
         '설치부터 반납까지 적어 봅니다. 배송 기사님이 조립까지 해 주셔서 편했습니다.', 9 UNION ALL
  SELECT 'REVIEW','이동 변기 대여 후기입니다',
         '밤에 화장실 가시다 넘어지신 뒤로 들였습니다. 세척이 생각보다 번거롭지만 마음은 놓입니다.', 10 UNION ALL
  SELECT 'REVIEW','목욕 의자 쓰고 나서 달라진 점',
         '혼자 씻기 힘들어하셨는데 의자를 두니 훨씬 편해하십니다. 미끄럼 방지가 잘 되어 있습니다.', 11 UNION ALL
  SELECT 'STORY','아버지 돌보며 배운 것들',
         '처음에는 제가 다 해야 한다고 생각했습니다. 도움을 받는 것도 방법이라는 걸 이제야 알았습니다.', 12 UNION ALL
  SELECT 'STORY','돌봄을 시작한 지 일 년이 되었습니다',
         '지치는 날도 있지만 어머니가 웃으실 때 힘이 납니다. 비슷한 분들께 응원을 보냅니다.', 13 UNION ALL
  SELECT 'STORY','혼자가 아니라는 걸 알게 되었어요',
         '이곳에서 글을 읽으며 위로를 많이 받았습니다. 저도 도움이 되는 글을 써 보려 합니다.', 14
  ) x WHERE x.n = mod(crc32(concat('글내용',seq.i)),14)+1) c;

-- 게시글 상황 태그
INSERT INTO board_tag (board_no, tag_code)
SELECT board_no, tag_code FROM (
  SELECT b.board_no, g.tag_code,
         row_number() OVER (PARTITION BY b.board_no
                            ORDER BY mod(crc32(concat('글태그순',g.tag_code,'_',b.board_no)),1000)) rn
  FROM board b
  JOIN tag g ON g.tag_kind='SITUATION' AND g.use_yn='Y'
  WHERE mod(crc32(concat('글태그',g.tag_code,'_',b.board_no)),100) < 14
) t WHERE rn <= 3;

-- 답변 (QNA 글에 주로 달린다)
INSERT INTO answer (board_no, member_id, content, reg_date)
SELECT b.board_no,
       concat(elt(mod(crc32(concat('답변자유형',n.k,'_',b.board_no)),10)+1,'usr','usr','usr','usr','cgv','cgv','cgv','cgv','cgv','cgv'),
              lpad(mod(crc32(concat('답변자',n.k,'_',b.board_no)),
                   if(mod(crc32(concat('답변자유형',n.k,'_',b.board_no)),10) < 4, 300, 500))+1,3,'0')),
       elt(mod(crc32(concat('답변글',n.k,'_',b.board_no)),8)+1,
         '저도 같은 일을 겪었습니다. 처음에는 어렵지만 익숙해지시면 괜찮아집니다.',
         '주민센터나 건강보험공단에 문의하시면 자세히 안내해 주십니다.',
         '돌보미로 일하고 있습니다. 그런 경우에는 미리 말씀해 주시는 편이 서로 편합니다.',
         '저희 어머니도 비슷하셨습니다. 병원에 한번 모시고 가 보시는 것을 권해 드립니다.',
         '복지용구는 기관마다 보유 물품이 다르니 몇 군데 비교해 보시면 좋습니다.',
         '경험상 처음 한 달이 제일 힘듭니다. 무리하지 마시고 도움을 받으세요.',
         '등급 신청은 공단에 전화 한 통이면 방문 조사 일정을 잡아 주십니다.',
         '좋은 글 감사합니다. 저도 많이 배우고 갑니다.'),
       date_add(b.reg_date, interval mod(crc32(concat('답변일',n.k,'_',b.board_no)),10)+1 day)
FROM board b
JOIN (SELECT 1 k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4) n
WHERE mod(crc32(concat('답변여부',n.k,'_',b.board_no)),100)
      < if(b.category='QNA', 55, 22);

-- 채택된 답변 : 질문 글의 절반 정도가 채택한다
UPDATE board b
JOIN (SELECT board_no, answer_no,
             row_number() OVER (PARTITION BY board_no ORDER BY answer_no) rn
      FROM answer) a ON a.board_no = b.board_no AND a.rn = 1
SET b.pick_answer_no = a.answer_no
WHERE b.category='QNA' AND mod(crc32(concat('채택여부',b.board_no)),10) < 5;

UPDATE answer a JOIN board b ON b.pick_answer_no = a.answer_no SET a.pick_yn = 'Y';

-- 댓글 (게시글과 답변 양쪽에 달린다)
INSERT INTO comment (target_kind, target_no, member_id, content, reg_date)
SELECT 'BOARD', b.board_no,
       concat('usr', lpad(mod(crc32(concat('댓글쓴이',n.k,'_',b.board_no)),300)+1,3,'0')),
       elt(mod(crc32(concat('댓글',n.k,'_',b.board_no)),6)+1,
         '공감합니다. 힘내세요.','좋은 정보 감사합니다.','저도 궁금했던 내용이네요.',
         '많은 도움이 되었습니다.','감사합니다. 참고하겠습니다.','응원하겠습니다.'),
       date_add(b.reg_date, interval mod(crc32(concat('댓글일',n.k,'_',b.board_no)),12)+1 day)
FROM board b
JOIN (SELECT 1 k UNION ALL SELECT 2 UNION ALL SELECT 3) n
WHERE mod(crc32(concat('댓글여부',n.k,'_',b.board_no)),100) < 30;

-- 도움이 됐어요
INSERT INTO helpful (target_kind, target_no, member_id)
SELECT 'BOARD', b.board_no,
       concat('usr', lpad(mod(crc32(concat('도움',n.k,'_',b.board_no)),300)+1,3,'0'))
FROM board b
JOIN (SELECT 1 k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
      UNION ALL SELECT 5 UNION ALL SELECT 6) n
WHERE mod(crc32(concat('도움여부',n.k,'_',b.board_no)),100) < 35
-- 같은 사람이 같은 글에 두 번 눌리지 않게 한다. helpful 은 세 칸이 묶인 기본키다.
ON DUPLICATE KEY UPDATE helpful.reg_date = helpful.reg_date;

-- 신고 (드물게). 대상은 게시글 · 기관 · 매칭 상대 세 가지다 (CMU-15)
INSERT INTO report (target_kind, target_no, member_id, reason)
SELECT 'BOARD', b.board_no,
       concat('usr', lpad(mod(crc32(concat('신고자',b.board_no)),300)+1,3,'0')),
       elt(mod(crc32(concat('신고사유',b.board_no)),4)+1,
           '광고성 글로 보입니다.','같은 글이 여러 번 올라왔습니다.',
           '내용이 사실과 다른 것 같습니다.','불쾌한 표현이 있습니다.')
FROM board b
WHERE mod(crc32(concat('신고여부',b.board_no)),100) < 4;

-- 기관 신고 (화면 11)
INSERT INTO report (target_kind, target_no, member_id, reason)
SELECT 'AGENCY', a.agency_no,
       concat('usr', lpad(mod(crc32(concat('기관신고자', a.agency_no)),300)+1, 3, '0')),
       elt(mod(crc32(concat('기관신고사유', a.agency_no)),4)+1,
           '전화를 받지 않습니다.',
           '올라온 물품과 실제 상태가 다릅니다.',
           '운영 시간이 안내와 다릅니다.',
           '예약을 해 두고 갔는데 물품이 없었습니다.')
FROM agency a
WHERE a.approve_status = 'APPROVED'
  AND mod(crc32(concat('기관신고여부', a.agency_no)),100) < 30;

-- 매칭 상대 신고 (화면 8). 신고하는 사람은 요청서를 쓴 보호자다.
--   care_link 에는 보호자 아이디가 없어 request_no 를 타고 care_request 에서 가져온다
INSERT INTO report (target_kind, target_no, member_id, reason)
SELECT 'LINK', l.link_no, cr.member_id,
       elt(mod(crc32(concat('매칭신고사유', l.link_no)),4)+1,
           '약속한 시간에 오지 않으셨습니다.',
           '연락이 되지 않습니다.',
           '대화에서 불쾌한 말을 들었습니다.',
           '처음 이야기한 조건과 다릅니다.')
FROM care_link l
JOIN care_request cr ON cr.request_no = l.request_no
WHERE l.status IN ('ACCEPTED', 'CLOSED')
  AND mod(crc32(concat('매칭신고여부', l.link_no)),100) < 6;

-- 신고 일시를 흩뜨린다. 그냥 두면 reg_date 기본값 때문에
--   35건이 전부 "스크립트 돌린 그 시각" 으로 똑같이 찍혀서 목록이 어색해진다.
--   게시글 신고는 그 글이 올라온 뒤, 매칭 상대 신고는 문의가 열린 뒤에 들어온다.
UPDATE report r
  LEFT JOIN board     b ON r.target_kind = 'BOARD'  AND b.board_no  = r.target_no
  LEFT JOIN agency    a ON r.target_kind = 'AGENCY' AND a.agency_no = r.target_no
  LEFT JOIN care_link l ON r.target_kind = 'LINK'   AND l.link_no   = r.target_no
   SET r.reg_date = CASE r.target_kind
         WHEN 'BOARD'  THEN date_add(b.reg_date,
                           interval mod(crc32(concat('신고일시', b.board_no)),
                                        greatest(timestampdiff(hour, b.reg_date, '2026-09-27 23:00:00') - 1, 1))
                                  + 1 hour)
         WHEN 'AGENCY' THEN date_sub('2026-09-27 20:00:00',
                                  interval mod(crc32(concat('기관신고일시', a.agency_no)), 2160) hour)
         WHEN 'LINK'   THEN date_add(l.reg_date,
                           interval mod(crc32(concat('매칭신고일시', l.link_no)), 480) + 24 hour)
       END;

-- 신고 처리 결과 (ADM-05)
--   10건 중 4건은 관리자가 이미 처리한 것으로 둔다.
--   게시글은 숨김 · 경고 · 문제없음 세 가지, 기관과 매칭 상대는 경고 · 문제없음 두 가지다.
--     · 기관을 숨기면(승인 대기로 되돌리면) 그 기관 물품이 검색에서 통째로 빠져
--       다른 화면 시연이 흔들린다. 그래서 시연 데이터에는 숨김을 두지 않는다.
--     · 매칭 상대는 설계상 숨김이 없다. 경고만 남기고 정지는 회원 관리에서 따로 한다.
UPDATE report
   SET process_result = if(target_kind = 'BOARD',
                           elt(mod(crc32(concat('처리결과', report_no)), 3) + 1, 'HIDE', 'WARN', 'PASS'),
                           elt(mod(crc32(concat('처리결과', report_no)), 2) + 1, 'WARN', 'PASS')),
       process_date   = date_add(reg_date,
                                 interval mod(crc32(concat('처리시각', report_no)), 48) + 2 hour)
 WHERE mod(crc32(concat('처리여부', report_no)), 10) < 4;

-- 숨김으로 처리한 게시글은 실제로 가린다. 처리 결과와 글 상태가 어긋나면 안 된다.
UPDATE board b
  JOIN report r ON r.target_kind = 'BOARD' AND r.target_no = b.board_no
   SET b.status = 'HIDDEN'
 WHERE r.process_result = 'HIDE';

-- ════════ 구직 공고 · 알림 · 알림 설정 ════════

-- 돌보미 구직 공고 (활동 중인 돌보미의 일부가 올린다)
INSERT INTO job_post (member_id, start_date, end_date, day_bit, start_time, end_time,
                      care_type, pay, pay_nego, intro, status, reg_date)
SELECT c.member_id,
       date_add('2026-09-01', interval mod(crc32(concat('공고시작',c.member_id)),30) day),
       date_add('2026-11-01', interval mod(crc32(concat('공고끝',c.member_id)),60) day),
       c.day_bit, c.start_time, c.end_time,
       elt(mod(crc32(concat('공고형태',c.member_id)),3)+1,'REGULAR','REGULAR','ONEDAY'),
       c.pay, c.pay_nego,
       elt(mod(crc32(concat('공고글',c.member_id)),5)+1,
         '주중 오전에 어르신 돌봄 가능합니다. 식사와 투약 챙겨 드립니다.',
         '요양보호사 자격이 있습니다. 병원 동행도 가능합니다.',
         '해당 지역에서 오래 일했습니다. 편하게 연락 주세요.',
         '성실하게 하겠습니다. 시간 조율 가능합니다.',
         '경험이 많습니다. 어르신 말벗도 잘합니다.'),
       elt(mod(crc32(concat('공고상태',c.member_id)),10)+1,
           'OPEN','OPEN','OPEN','OPEN','OPEN','OPEN','OPEN','CLOSED','CLOSED','EXPIRED'),
       date_sub('2026-09-28', interval mod(crc32(concat('공고일',c.member_id)),40) day)
FROM caregiver c
WHERE c.approve_status='APPROVED' AND c.active_yn='Y'
  AND mod(crc32(concat('공고여부',c.member_id)),10) < 4;

-- ════════ 회원 선택 항목 ════════
--   설계서(table.sql)에 적힌 종류는 두 가지뿐이다.
--     TARGET        돌봄이 필요한 분 (code_value 에 SENIOR/DISABLED/INFANT/ETC)
--     INTEREST_TAG  관심 태그 (tag_code, 태그별 알림은 alarm_yn)
--   종류별 알림 켜고 끄기(MATCH/CHAT/RENTAL/BOARD)는 설계에 없다. 넣지 않는다.

-- ── TARGET : 보호자가 가입할 때 고른 돌봄 대상 (MEM-01 · MEM-06)
--   커뮤니티 홈의 맞춤 글(CMU-01)과 돌봄 찾기 홈의 맞춤 돌보미(MAT-15)가 이 값을 읽는다.
--   한 사람이 여러 분을 돌볼 수 있으므로 여러 줄이 될 수 있다.
INSERT INTO member_option (member_id, kind, code_value)
SELECT m.member_id, 'TARGET', t.code
FROM (SELECT member_id, cast(substring(member_id,4) AS unsigned) i
      FROM member WHERE member_type = 'USER' AND member_id LIKE 'usr%') m
CROSS JOIN (SELECT 1 n,'SENIOR' code, 70 rate UNION ALL
            SELECT 2,'DISABLED', 18 UNION ALL
            SELECT 3,'INFANT',   16 UNION ALL
            SELECT 4,'ETC',       6) t
WHERE mod(crc32(concat('내대상',t.n,'_',m.i)),100) < t.rate;

-- 하나도 안 걸린 사람은 어르신으로 채운다. 대상이 비면 맞춤 글이 안 나온다.
INSERT INTO member_option (member_id, kind, code_value)
SELECT m.member_id, 'TARGET', 'SENIOR'
FROM member m
WHERE m.member_type = 'USER' AND m.member_id LIKE 'usr%'
  AND NOT EXISTS (SELECT 1 FROM member_option o
                  WHERE o.member_id = m.member_id AND o.kind = 'TARGET');

-- '그 밖' 을 고른 사람은 직접 적은 말을 함께 둔다 (점수 계산에는 쓰지 않는다)
UPDATE member_option
   SET etc_text = elt(mod(crc32(concat('기타대상',member_id)),4)+1,
         '몸이 편찮으신 시어머니', '수술 뒤 회복 중인 남편',
         '혼자 계시는 이웃 어르신', '거동이 불편한 형')
 WHERE kind = 'TARGET' AND code_value = 'ETC';

-- 발표용 aaa — 요청서가 어르신 돌봄이므로 대상도 어르신으로 둔다
INSERT INTO member_option (member_id, kind, code_value) VALUES
('aaa', 'TARGET', 'SENIOR');

-- ── INTEREST_TAG : 관심 태그. 새 글이 올라오면 알림을 받는다 (MYP-08)
--   마이페이지에서 최대 세 개까지 고를 수 있으므로 여기서도 세 개를 넘기지 않는다.
--   알림은 열에 일곱만 켜 둔다. 모두 켜 두면 화면이 한쪽으로 치우쳐 보인다.
INSERT INTO member_option (member_id, kind, tag_code, alarm_yn)
SELECT member_id, 'INTEREST_TAG', tag_code, alarm_yn FROM (
  SELECT m.member_id, g.tag_code,
         if(mod(crc32(concat('태그알림',g.tag_code,'_',m.member_id)),10) < 7,'Y','N') alarm_yn,
         row_number() OVER (PARTITION BY m.member_id
                            ORDER BY mod(crc32(concat('관심순',g.tag_code,'_',m.member_id)),1000)) rn
  FROM member m
  JOIN tag g ON g.tag_kind = 'SITUATION' AND g.use_yn = 'Y'
  WHERE m.member_type IN ('USER','CAREGIVER')
    AND m.member_id NOT IN ('aaa','bbb')
    AND mod(crc32(concat('관심여부',g.tag_code,'_',m.member_id)),100) < 16
) t WHERE rn <= 3;

-- 발표용 두 계정은 요청서·경험과 맞물리게 직접 둔다
INSERT INTO member_option (member_id, kind, tag_code, alarm_yn) VALUES
('aaa','INTEREST_TAG','S01','Y'),   -- 치매 초기
('aaa','INTEREST_TAG','S03','Y'),   -- 퇴원 후 회복기
('bbb','INTEREST_TAG','S01','Y'),
('bbb','INTEREST_TAG','S02','N');   -- 거동 불편

-- 알림
INSERT INTO alarm (member_id, alarm_kind, content, link_url, read_yn, reg_date)
SELECT l.member_id, l.kind, l.content, l.url,
       if(mod(crc32(concat('읽음여부',l.rn)),10) < 6,'Y','N'),
       l.rd
FROM (
  -- 문의가 오면 보호자에게
  SELECT r.member_id, 'MATCH' kind,
         concat('돌보미 ', substring(k.caregiver_id,1,3), '○○ 님이 요청서에 문의를 남겼습니다.') content,
         concat('/care/chat.jsp?link_no=', k.link_no) url,
         k.reg_date rd, k.link_no rn
  FROM care_link k JOIN care_request r ON r.request_no = k.request_no
  WHERE mod(crc32(concat('알림1',k.link_no)),10) < 6
  UNION ALL
  -- 대여 승인 / 반납 예정
  SELECT rt.member_id, 'RENTAL',
         if(rt.status='RENTED','신청하신 물품 대여가 승인되었습니다.','반납 예정일이 가까워졌습니다.'),
         concat('/mypage/index.jsp?tab=rental'), rt.reg_date, rt.rental_no + 100000
  FROM rental rt
  WHERE rt.status IN ('RENTED','OVERDUE') AND mod(crc32(concat('알림2',rt.rental_no)),10) < 5
  UNION ALL
  -- 내 글에 답변
  SELECT b.member_id, 'BOARD',
         '작성하신 글에 새 답변이 달렸습니다.',
         concat('/community/read.jsp?board_no=', b.board_no), a.reg_date, a.answer_no + 200000
  FROM answer a JOIN board b ON b.board_no = a.board_no
  WHERE a.member_id != b.member_id AND mod(crc32(concat('알림3',a.answer_no)),10) < 4
) l;

-- 반납 알림 신청 (대여 중인 물품을 기다리는 사람)
INSERT INTO return_alert (product_no, member_id, done_yn)
SELECT p.product_no,
       concat('usr', lpad(mod(crc32(concat('알림신청자',p.product_no)),300)+1,3,'0')),
       if(mod(crc32(concat('알림완료',p.product_no)),10) < 3,'Y','N')
FROM product p
WHERE mod(crc32(concat('반납알림',p.product_no)),10) < 3;


-- ════════ 시연 데이터 글귀 다시 쓰기 ════════
--  돌보미 후기를 돌봄 대상에 맞게 가르고, 같은 글이 두 번 나오지 않게 한다.
--  위에서 만든 줄의 글자만 바꾼다. 줄을 새로 넣거나 지우지 않는다.
--  sql/update_demo_text.sql 과 같은 내용이다 (그 파일은 이미 올라간 서버용).

-- ① 돌보미 후기 — 어르신 돌봄 (MAT-13)
UPDATE care_request cr
JOIN (SELECT request_no, row_number() OVER (ORDER BY request_no) rn
        FROM care_request
       WHERE status = 'DONE' AND review IS NOT NULL AND review <> ''
         AND target_type = 'SENIOR'
         AND (caregiver_id IS NULL OR caregiver_id <> 'bbb')) q
  ON q.request_no = cr.request_no
SET cr.review = concat(
  elt((q.rn - 1) % 9 + 1,
    '시간 약속을 한 번도 어기지 않으셨습니다.',
    '처음 뵀을 때부터 말씀이 차분하셔서 믿음이 갔습니다.',
    '어머니가 먼저 편해하셨습니다.',
    '첫날부터 능숙하게 해 주셨습니다.',
    '연락이 늘 빨라서 좋았습니다.',
    '궂은일도 마다하지 않으셨습니다.',
    '약속한 시간보다 늘 조금 일찍 와 주셨습니다.',
    '아버지와 옛날이야기를 많이 나눠 주셨습니다.',
    '처음이라 걱정이 많았는데 잘 맞춰 주셨습니다.'),
  elt((q.rn - 1) % 10 + 1,
    ' 식사를 잘 못 드시던 분이 요즘 잘 드십니다.',
    ' 다녀가시면 집안이 늘 정돈되어 있었습니다.',
    ' 그날 상태를 사진과 함께 알려 주셨습니다.',
    ' 병원 동행 때 의사 선생님 말씀을 적어다 주셨습니다.',
    ' 약 드시는 시간을 한 번도 놓치지 않으셨습니다.',
    ' 날이 좋으면 산책을 꾸준히 시켜 주셨습니다.',
    ' 두 시간마다 체위 변경을 잊지 않고 해 주셨습니다.',
    ' 기억이 흐려지셔도 서두르지 않고 기다려 주셨습니다.',
    ' 욕창이 생기지 않게 늘 살펴 주셨습니다.',
    ' 목욕을 도와주실 때 특히 조심스러우셨습니다.'),
  elt((q.rn - 1) % 11 + 1,
    ' 다음에도 꼭 부탁드리고 싶습니다.',
    ' 믿고 맡길 수 있었습니다.',
    ' 감사한 마음뿐입니다.',
    ' 주변 어르신 모시는 분들께도 권하고 싶습니다.',
    ' 오래 함께할 수 있으면 좋겠습니다.',
    ' 덕분에 저도 한숨 돌렸습니다.',
    ' 좋은 분 만나 다행이었습니다.',
    ' 처음 걱정이 무색했습니다.',
    ' 다시 뵙게 되면 좋겠습니다.',
    ' 고맙다는 말씀 꼭 드리고 싶습니다.',
    ' 오시는 날이면 집 분위기가 밝아졌던 기억이 납니다.')
);

-- ② 돌보미 후기 — 장애가 있는 가족 돌봄 (MAT-13)
UPDATE care_request cr
JOIN (SELECT request_no, row_number() OVER (ORDER BY request_no) rn
        FROM care_request
       WHERE status = 'DONE' AND review IS NOT NULL AND review <> ''
         AND target_type = 'DISABLED'
         AND (caregiver_id IS NULL OR caregiver_id <> 'bbb')) q
  ON q.request_no = cr.request_no
SET cr.review = concat(
  elt((q.rn - 1) % 9 + 1,
    '처음부터 아이를 한 사람으로 대해 주셨습니다.',
    '서두르지 않고 기다려 주시는 분이었습니다.',
    '동생이 먼저 마음을 열었습니다.',
    '휠체어를 다루는 손이 익숙하셨습니다.',
    '말이 느려도 끝까지 들어 주셨습니다.',
    '처음 뵙고 십 분 만에 마음이 놓였습니다.',
    '우리 아이 방식에 맞춰 주셨습니다.',
    '큰 소리 한 번 내신 적이 없습니다.',
    '약속한 시간을 정확히 지켜 주셨습니다.'),
  elt((q.rn - 1) % 10 + 1,
    ' 이동할 때 안전벨트와 자세를 늘 먼저 확인하셨습니다.',
    ' 의사 표현을 알아듣고 그림판을 같이 만들어 주셨습니다.',
    ' 복지관 수업에 빠지지 않게 챙겨 주셨습니다.',
    ' 혼자 옷 입는 연습을 매일 조금씩 시켜 주셨습니다.',
    ' 발작이 왔을 때 당황하지 않고 대처해 주셨습니다.',
    ' 외출할 때 경사로가 있는 길을 미리 찾아 두셨습니다.',
    ' 숙제를 봐 주시면서 속도를 아이에게 맞춰 주셨습니다.',
    ' 식사 보조를 하실 때 사레들리지 않게 조심하셨습니다.',
    ' 그날 있었던 일을 공책에 적어 남겨 주셨습니다.',
    ' 활동지원사 선생님과도 이야기를 잘 맞춰 주셨습니다.'),
  elt((q.rn - 1) % 11 + 1,
    ' 다음에도 꼭 부탁드리고 싶습니다.',
    ' 믿고 맡길 수 있었습니다.',
    ' 아이가 한 뼘 자란 것 같습니다.',
    ' 같은 상황이신 분들께 권하고 싶습니다.',
    ' 오래 함께할 수 있으면 좋겠습니다.',
    ' 덕분에 저도 숨 돌릴 틈이 생겼습니다.',
    ' 좋은 분 만나 다행이었습니다.',
    ' 걱정했던 게 미안할 정도였습니다.',
    ' 다시 뵙게 되면 좋겠습니다.',
    ' 고맙다는 말씀 꼭 드리고 싶습니다.',
    ' 오시는 날이면 집 분위기가 밝아졌던 기억이 납니다.')
);

-- ③ 돌보미 후기 — 영유아 돌봄 (MAT-13)
UPDATE care_request cr
JOIN (SELECT request_no, row_number() OVER (ORDER BY request_no) rn
        FROM care_request
       WHERE status = 'DONE' AND review IS NOT NULL AND review <> ''
         AND target_type = 'INFANT'
         AND (caregiver_id IS NULL OR caregiver_id <> 'bbb')) q
  ON q.request_no = cr.request_no
SET cr.review = concat(
  elt((q.rn - 1) % 9 + 1,
    '아이가 낯을 많이 가리는데 금방 안겼습니다.',
    '첫날부터 손이 익숙하셨습니다.',
    '조리원 다녀오신 분이라 그런지 안정감이 있었습니다.',
    '제가 잘 때 소리 없이 봐 주셨습니다.',
    '물어보는 것마다 차근차근 알려 주셨습니다.',
    '시간 약속을 한 번도 어기지 않으셨습니다.',
    '둘째까지 부탁드리고 싶을 만큼 좋았습니다.',
    '초보 엄마라 서툰 것을 탓하지 않으셨습니다.',
    '아이 울음을 금방 알아들으셨습니다.'),
  elt((q.rn - 1) % 10 + 1,
    ' 수유 간격과 양을 꼼꼼히 적어 주셨습니다.',
    ' 젖병 소독을 늘 먼저 해 두셨습니다.',
    ' 이유식을 조금씩 바꿔 가며 먹여 주셨습니다.',
    ' 밤중 수유를 맡아 주셔서 제가 좀 잤습니다.',
    ' 목욕을 능숙하게 시켜 주셨습니다.',
    ' 아이 기저귀 발진을 먼저 발견해 알려 주셨습니다.',
    ' 외출할 때 카시트 설치까지 봐 주셨습니다.',
    ' 그날 먹고 잔 시간을 표로 남겨 주셨습니다.',
    ' 아이와 눈 맞추며 놀아 주시는 게 보기 좋았습니다.',
    ' 예방접종 일정을 같이 챙겨 주셨습니다.'),
  elt((q.rn - 1) % 11 + 1,
    ' 다음에도 꼭 부탁드리고 싶습니다.',
    ' 믿고 맡길 수 있었습니다.',
    ' 산후에 큰 힘이 되었습니다.',
    ' 주변 산모들께도 권하고 싶습니다.',
    ' 오래 함께할 수 있으면 좋겠습니다.',
    ' 덕분에 저도 한숨 돌렸습니다.',
    ' 좋은 분 만나 다행이었습니다.',
    ' 처음 걱정이 무색했습니다.',
    ' 다시 뵙게 되면 좋겠습니다.',
    ' 고맙다는 말씀 꼭 드리고 싶습니다.',
    ' 오시는 날이면 집 분위기가 밝아졌던 기억이 납니다.')
);

-- ④ 발표용 bbb 의 후기 (12건에 12가지)
UPDATE care_request cr
JOIN (SELECT request_no, row_number() OVER (ORDER BY request_no) rn
        FROM care_request
       WHERE caregiver_id = 'bbb' AND status = 'DONE') q
  ON q.request_no = cr.request_no
SET cr.review = elt((q.rn - 1) % 12 + 1,
  '어머니를 친정 딸처럼 살펴 주셨습니다. 늘 웃으면서 대해 주셔서 감사했어요.',
  '치매 초기라 걱정이 많았는데 차분하게 잘 이끌어 주셨습니다.',
  '시간 약속을 한 번도 어기신 적이 없습니다. 믿고 맡길 수 있었어요.',
  '병원 동행하실 때 의사 선생님 말씀을 자세히 적어다 주셨습니다.',
  '식사를 잘 못 드시던 아버지가 요즘 잘 드십니다. 고맙습니다.',
  '처음 뵙고 십 분 만에 마음이 놓였습니다. 그런 분이 흔치 않습니다.',
  '어머니가 돌보미 선생님 오시는 날을 기다리십니다.',
  '급하게 일정을 바꿔야 했는데 선뜻 맞춰 주셨습니다.',
  '체위 변경을 빠뜨리지 않으셔서 욕창 걱정을 덜었습니다.',
  '그날 있었던 일을 매번 사진과 함께 알려 주셨습니다.',
  '말벗이 되어 주신 덕에 어머니 표정이 달라졌습니다.',
  '삼 개월 내내 한결같으셨습니다. 다음에도 꼭 부탁드리고 싶습니다.');

-- ⑤ 게시글 — 질문. 제목과 본문이 서로 어긋나지 않게 주제는 같은 자리를 쓴다
UPDATE board b
JOIN (SELECT board_no, row_number() OVER (ORDER BY board_no) rn
        FROM board WHERE category = 'QNA') q
  ON q.board_no = b.board_no
SET
  b.title = concat(
  elt((q.rn - 1) % 13 + 1,
    '치매 초기 어머니 낮 시간',
    '전동 침대 대여 기간',
    '장기요양등급 신청 절차',
    '돌보미 분 식사 문제',
    '휠체어 좌석 폭 고르기',
    '야간 돌봄 비용',
    '욕창 초기 대처',
    '복지용구 자부담 금액',
    '퇴원 후 집 정리',
    '이유식 시작 시기',
    '카시트 장착 방법',
    '활동지원 시간 배정',
    '돌봄 중간에 사람을 바꿀 때'),
  elt((q.rn - 1) % 9 + 1,
    '',
    ' 여쭤봅니다',
    ' 관련해서 여쭙니다',
    ', 조언 부탁드립니다',
    ' 질문입니다',
    ' 어떻게들 하시는지',
    ' 경험 있으신 분',
    ' 도움 부탁드립니다',
    ' 조심스레 여쭙니다')
  ),
  b.content = concat(
  elt((q.rn - 1) % 13 + 1,
    '두 달 전에 치매 초기 진단을 받으셨습니다. 아직 일상생활은 하시는데 가스불을 깜빡하신 적이 있어 걱정입니다.',
    '어머니가 거동이 불편해지셔서 전동 침대를 알아보고 있습니다. 처음이라 기간을 어떻게 잡아야 할지 모르겠습니다.',
    '아버지가 최근에 많이 약해지셔서 등급 신청을 해 보려고 합니다. 어디서부터 시작해야 할지 모르겠습니다.',
    '처음 돌봄을 맡기게 되었는데 이런 것까지 여쭤봐야 하나 싶어 글 올립니다.',
    '어머니 체형에 맞는 폭을 어떻게 재야 하는지 모르겠습니다. 빌려 보고 바꾸면 번거로울 것 같아서요.',
    '밤에 자주 깨셔서 야간에 와 주실 분을 찾고 있는데 시세를 모르겠습니다.',
    '꼬리뼈 쪽이 붉어진 것을 어제 발견했습니다. 아직 벗겨지지는 않았습니다.',
    '급여 품목이라고 들었는데 실제로 얼마를 내는지 감이 안 옵니다.',
    '다음 주에 퇴원하십니다. 집에서 뭘 미리 바꿔 두면 좋을지 고민입니다.',
    '아이가 다섯 달이 되었습니다. 주변 말이 다 달라서 여쭤봅니다.',
    '차를 바꾸고 나서 고정이 헐거운 것 같습니다. 직접 해도 되는지 모르겠습니다.',
    '아이 등하원 시간과 겹쳐서 조정이 가능한지 궁금합니다.',
    '처음 뵌 분과 잘 맞지 않는 것 같은데 말씀드리기가 조심스럽습니다.'),
  elt((q.rn - 1) % 8 + 1,
    ' 비슷한 경험 있으신 분 계실까요.',
    ' 찾아봐도 사람마다 말이 달라서 여쭙습니다.',
    ' 처음이라 뭘 모르는지도 모르겠습니다.',
    ' 급한 건 아닌데 미리 알아 두고 싶습니다.',
    ' 주변에 물어볼 사람이 없어 여기에 올립니다.',
    ' 어제부터 계속 고민하고 있습니다.',
    ' 혹시 제가 놓친 게 있을까요.',
    ' 겪어 보신 분 말씀이 제일 도움이 될 것 같습니다.'),
  elt((q.rn - 1) % 5 + 1,
    '',
    ' 미리 감사드립니다.',
    ' 짧게라도 답 주시면 고맙겠습니다.',
    ' 읽어 주셔서 고맙습니다.',
    ' 부탁드립니다.')
  );

-- ⑥ 게시글 — 정보. 제목과 본문이 서로 어긋나지 않게 주제는 같은 자리를 쓴다
UPDATE board b
JOIN (SELECT board_no, row_number() OVER (ORDER BY board_no) rn
        FROM board WHERE category = 'INFO') q
  ON q.board_no = b.board_no
SET
  b.title = concat(
  elt((q.rn - 1) % 13 + 1,
    '휠체어 고를 때 보는 세 가지',
    '복지용구 급여 품목과 자부담',
    '욕창 예방 체위 변경',
    '병원 동행 전 준비물',
    '등급 판정 방문 조사',
    '전동 침대 설치 공간',
    '약 봉투 정리 방법',
    '집 안 낙상 줄이기',
    '대여 전 실물 확인',
    '돌봄 일지 쓰기',
    '장애인 보조기기 지원 사업',
    '이동식 경사로 고르기',
    '아기 용품 대여가 나은 경우'),
  elt((q.rn - 1) % 9 + 1,
    '',
    ' 정리해 봤습니다',
    ' 적어 둡니다',
    ' 공유합니다',
    ' 메모',
    ' 알아 두면 좋습니다',
    ' 겪어 보고 적습니다',
    ' 남겨 둡니다',
    ' 다시 정리')
  ),
  b.content = concat(
  elt((q.rn - 1) % 13 + 1,
    '여러 번 빌려 보면서 알게 된 점입니다. 첫째 좌석 폭, 둘째 무게, 셋째 접었을 때 크기입니다.',
    '등급이 있으시면 연간 한도 안에서 자부담 15퍼센트로 이용하실 수 있습니다. 품목마다 한도가 다릅니다.',
    '병원에서 배운 대로 두 시간에 한 번씩 자세를 바꿔 드리고 있습니다. 매트리스도 함께 쓰면 한결 낫습니다.',
    '신분증, 약봉투, 이전 검사지, 그리고 여쭤볼 것을 적은 메모를 챙기면 진료가 훨씬 수월합니다.',
    '조사원이 집으로 오셔서 평소 모습을 보고 가십니다. 평소보다 잘하시려 하면 오히려 등급이 낮게 나옵니다.',
    '생각보다 자리를 많이 차지합니다. 양옆으로 사람이 설 자리를 남겨 두셔야 돌봄이 편합니다.',
    '요일별로 통을 나눠 두면 드셨는지 안 드셨는지 한눈에 보입니다. 돌보미 분과도 공유하기 좋습니다.',
    '문턱, 욕실 바닥, 밤에 어두운 복도 세 곳이 제일 위험합니다. 야간 등 하나만 달아도 다릅니다.',
    '사진만 보고 고르면 상태가 다를 수 있습니다. 전화로 등급과 사용감을 먼저 물어보세요.',
    '간단히라도 남겨 두면 병원에서 설명하기가 훨씬 쉽습니다. 저는 사진 한 장씩 같이 둡니다.',
    '지자체마다 품목과 한도가 다릅니다. 주민센터에 먼저 물어보시는 편이 빠릅니다.',
    '턱 높이의 세 배쯤 되는 길이가 필요합니다. 짧으면 경사가 급해 오히려 위험합니다.',
    '쓰는 기간이 짧은 물건은 빌리는 쪽이 낫습니다. 유축기와 아기 욕조가 대표적입니다.'),
  elt((q.rn - 1) % 8 + 1,
    ' 제 경우에 그랬다는 것이니 참고만 해 주세요.',
    ' 기관마다 조금씩 다를 수 있습니다.',
    ' 저는 이 방법으로 한참 편해졌습니다.',
    ' 처음 하시는 분들이 많이 묻는 내용입니다.',
    ' 몰라서 손해 본 적이 있어 적어 둡니다.',
    ' 올해 기준으로 확인한 내용입니다.',
    ' 더 좋은 방법 아시면 알려 주세요.',
    ' 길어졌는데 도움이 되면 좋겠습니다.'),
  elt((q.rn - 1) % 5 + 1,
    '',
    ' 도움이 되셨으면 좋겠습니다.',
    ' 읽어 주셔서 고맙습니다.',
    ' 궁금한 점은 댓글 주세요.',
    ' 틀린 부분 있으면 알려 주세요.')
  );

-- ⑦ 게시글 — 물품 후기. 제목과 본문이 서로 어긋나지 않게 주제는 같은 자리를 쓴다
UPDATE board b
JOIN (SELECT board_no, row_number() OVER (ORDER BY board_no) rn
        FROM board WHERE category = 'REVIEW') q
  ON q.board_no = b.board_no
SET
  b.title = concat(
  elt((q.rn - 1) % 13 + 1,
    '전동 침대 세 달',
    '이동 변기',
    '목욕 의자',
    '욕창 예방 매트리스',
    '보행기 두 달',
    '자세 변환 쿠션',
    '수동 휠체어',
    '유축기',
    '아기 욕조',
    '이동식 경사로',
    '확대독서기',
    '의사소통 보조기기',
    '젖병 소독기'),
  elt((q.rn - 1) % 9 + 1,
    ' 후기',
    ' 대여 후기',
    ' 써 보고 달라진 점',
    ' 빌려 본 이야기',
    ' 솔직 후기',
    ' 쓰면서 느낀 것',
    ' 사용기',
    ' 두 번째 대여',
    ' 반납하며')
  ),
  b.content = concat(
  elt((q.rn - 1) % 13 + 1,
    '설치부터 반납까지 적어 봅니다. 기사님이 조립까지 해 주셔서 편했습니다.',
    '밤에 화장실 가시다 넘어지신 뒤로 들였습니다. 세척이 번거롭지만 마음은 놓입니다.',
    '혼자 씻기 힘들어하셨는데 의자를 두니 훨씬 편해하십니다. 미끄럼 방지가 잘 되어 있습니다.',
    '펌프 소리가 조금 나지만 금방 익숙해집니다. 붉어졌던 자리가 많이 나아졌습니다.',
    '처음에는 쓰기 싫어하셨는데 지금은 혼자 마당까지 나가십니다.',
    '체위 변경할 때 힘이 훨씬 덜 듭니다. 커버를 빨 수 있는 점이 좋았습니다.',
    '가벼운 모델로 빌렸더니 차에 싣기 편했습니다. 접었을 때 크기를 꼭 보세요.',
    '처음 써 봤는데 단계 조절이 되어 아팠던 게 덜합니다. 소독만 신경 쓰면 됩니다.',
    '접히는 제품이라 좁은 욕실에도 괜찮았습니다. 온도계가 달려 있어 편했습니다.',
    '현관 턱 때문에 휠체어가 못 넘어갔는데 이걸로 해결됐습니다. 혼자 설치할 수 있습니다.',
    '글씨가 작아 신문을 못 보셨는데 다시 읽기 시작하셨습니다.',
    '버튼으로 말이 나오니 아이가 먼저 눌러 봅니다. 단어를 더 넣을 수 있어 좋습니다.',
    '밤에 돌려 놓고 자면 아침에 다 말라 있습니다. 손이 많이 줄었습니다.'),
  elt((q.rn - 1) % 8 + 1,
    ' 다음에도 같은 걸로 빌릴 생각입니다.',
    ' 고민하시는 분들께 도움이 될까 싶어 적습니다.',
    ' 생각보다 금방 익숙해졌습니다.',
    ' 처음 이틀은 적응이 좀 필요했습니다.',
    ' 기관에서 사용법을 자세히 알려 주셨습니다.',
    ' 가격 대비 만족합니다.',
    ' 아쉬운 점도 솔직히 적습니다.',
    ' 저희 집 구조에는 잘 맞았습니다.'),
  elt((q.rn - 1) % 5 + 1,
    '',
    ' 참고되시길 바랍니다.',
    ' 궁금한 점은 댓글 주세요.',
    ' 읽어 주셔서 고맙습니다.',
    ' 사진은 다음에 올리겠습니다.')
  );

-- ⑧ 게시글 — 겪은 이야기. 제목과 본문이 서로 어긋나지 않게 주제는 같은 자리를 쓴다
UPDATE board b
JOIN (SELECT board_no, row_number() OVER (ORDER BY board_no) rn
        FROM board WHERE category = 'STORY') q
  ON q.board_no = b.board_no
SET
  b.title = concat(
  elt((q.rn - 1) % 13 + 1,
    '아버지를 돌보며 배운 것',
    '돌봄 일 년',
    '혼자가 아니라는 것',
    '형제들과 나눠 맡기까지',
    '어머니가 저를 못 알아보신 날',
    '일과 돌봄 사이',
    '첫 돌보미를 보내던 날',
    '나를 챙기는 일',
    '아이와 어머니를 함께',
    '퇴원하던 날의 집',
    '동생이 처음 혼자 옷을 입던 날',
    '산후 백일을 넘기며',
    '요양원을 보고 온 날'),
  elt((q.rn - 1) % 9 + 1,
    '',
    ' 이야기',
    ' 그 뒤의 이야기',
    ' 기록',
    ' 다시 적어 봅니다',
    ' 짧은 글',
    ' 그날의 기록',
    ' 늦은 기록',
    ' 혼잣말')
  ),
  b.content = concat(
  elt((q.rn - 1) % 13 + 1,
    '처음에는 제가 다 해야 한다고 생각했습니다. 도움을 받는 것도 방법이라는 걸 이제야 알았습니다.',
    '지치는 날도 있지만 어머니가 웃으실 때 힘이 납니다.',
    '이곳에서 글을 읽으며 위로를 많이 받았습니다. 저도 도움이 되는 글을 써 보려 합니다.',
    '서로 미루다 크게 다퉜습니다. 역할을 적어 놓고 나서야 좀 나아졌습니다.',
    '한참을 멍하니 앉아 있었습니다. 그래도 다음 날은 또 웃으셨습니다.',
    '회사에 사정을 말씀드리기까지 반년이 걸렸습니다. 말하고 나니 오히려 편해졌습니다.',
    '정이 들어서 헤어지는 게 이렇게 섭섭할 줄 몰랐습니다.',
    '제가 먼저 쓰러지면 아무 소용이 없다는 말을 늦게 알았습니다.',
    '양쪽 다 챙기려다 어느 쪽에도 못 미치는 것 같아 자주 울었습니다.',
    '침대를 들이고 가구를 밀어내며 집이 달라졌습니다. 마음도 같이 달라졌습니다.',
    '십 분이 걸렸지만 아무도 거들지 않았습니다. 다들 숨만 쉬고 봤습니다.',
    '하루가 한 달 같았는데 지나고 보니 금방이었습니다.',
    '아직 결정하지 못했습니다. 돌아오는 길이 유난히 멀었습니다.'),
  elt((q.rn - 1) % 8 + 1,
    ' 쓰다 보니 길어졌습니다.',
    ' 비슷한 분들이 계실 것 같아 올립니다.',
    ' 누구에게도 못 한 이야기였습니다.',
    ' 지금은 조금 괜찮아졌습니다.',
    ' 그때는 몰랐던 것들이 이제 보입니다.',
    ' 오늘따라 생각이 나서 적습니다.',
    ' 자랑도 하소연도 아니고 그냥 기록입니다.',
    ' 몇 번을 지웠다 다시 씁니다.'),
  elt((q.rn - 1) % 5 + 1,
    '',
    ' 읽어 주셔서 고맙습니다.',
    ' 모두 건강하셨으면 합니다.',
    ' 다들 힘내시길 바랍니다.',
    ' 내일은 좀 낫겠지요.')
  );

-- ⑨ 답변 (CMU-06)
UPDATE answer a
JOIN (SELECT answer_no, row_number() OVER (ORDER BY answer_no) rn FROM answer) q
  ON q.answer_no = a.answer_no
SET a.content = concat(
  elt((q.rn - 1) % 9 + 1,
    '저도 같은 일을 겪었습니다.',
    '작년에 비슷한 상황이었습니다.',
    '돌보미로 일하고 있습니다.',
    '저희 어머니도 그러셨습니다.',
    '기관에서 일하는 사람입니다.',
    '삼 년째 아버지를 모시고 있습니다.',
    '요양보호사 자격증을 따면서 배운 내용입니다.',
    '공단에 직접 물어본 적이 있습니다.',
    '저도 처음에 똑같이 헤맸습니다.'),
  elt((q.rn - 1) % 10 + 1,
    ' 주민센터나 건강보험공단에 문의하시면 자세히 안내해 주십니다.',
    ' 등급 신청은 공단에 전화 한 통이면 방문 조사 일정을 잡아 주십니다.',
    ' 복지용구는 기관마다 보유 물품이 달라서 몇 군데 비교해 보시는 편이 낫습니다.',
    ' 미리 말씀해 두시면 서로 편합니다. 저희도 그렇게 하고 있습니다.',
    ' 병원에 한번 모시고 가 보시는 것을 권해 드립니다.',
    ' 급여 품목인지부터 확인해 보세요. 자부담이 많이 달라집니다.',
    ' 대여 기간은 처음에 짧게 잡고 연장하시는 쪽이 안전합니다.',
    ' 처음 한 달이 제일 힘듭니다. 무리하지 마시고 도움을 받으세요.',
    ' 기관에 전화해서 실물 상태를 먼저 물어보시면 헛걸음을 덜 수 있습니다.',
    ' 혼자 다 하려 하지 마시고 나눠 맡기시는 것도 방법입니다.'),
  elt((q.rn - 1) % 11 + 1,
    ' 도움이 되셨으면 좋겠습니다.',
    ' 잘 해결되시길 바랍니다.',
    ' 더 궁금하신 것 있으면 댓글 남겨 주세요.',
    ' 힘내시길 바랍니다.',
    ' 좋은 글 고맙습니다. 저도 배우고 갑니다.',
    ' 제 경험이라 다를 수도 있습니다.',
    ' 참고만 해 주세요.',
    ' 응원하겠습니다.',
    ' 비슷한 글이 아래에도 있었습니다.',
    ' 저도 그때 많이 물어봤습니다.',
    ' 혼자 끙끙 앓지 마세요.')
);

-- ⑩ 댓글 (CMU-07)
UPDATE comment c
JOIN (SELECT comment_no, row_number() OVER (ORDER BY comment_no) rn FROM comment) q
  ON q.comment_no = c.comment_no
SET c.content = concat(
  elt((q.rn - 1) % 19 + 1,
    '공감합니다.',
    '좋은 정보네요.',
    '저도 궁금했던 내용입니다.',
    '많은 도움이 되었습니다.',
    '읽으면서 눈물이 났습니다.',
    '저희 집 이야기 같습니다.',
    '메모해 두겠습니다.',
    '이런 글이 참 고맙습니다.',
    '저도 같은 고민 중이었습니다.',
    '정리가 잘 되어 있네요.',
    '처음 알았습니다.',
    '덕분에 마음이 놓입니다.',
    '용기 내어 쓰신 글 같습니다.',
    '저도 해 봐야겠습니다.',
    '다시 읽으려고 저장했습니다.',
    '한참을 들여다봤습니다.',
    '제 얘기인 줄 알았습니다.',
    '모르고 지나칠 뻔했습니다.',
    '사진까지 있어 이해가 쉬웠습니다.'),
  elt((q.rn - 1) % 16 + 1,
    ' 힘내세요.',
    ' 감사합니다.',
    ' 참고하겠습니다.',
    ' 응원하겠습니다.',
    ' 건강 챙기세요.',
    ' 좋은 하루 되세요.',
    ' 고맙습니다.',
    ' 잘 되시길 바랍니다.',
    ' 또 올려 주세요.',
    ' 많이 배웁니다.',
    ' 저도 힘내 보겠습니다.',
    ' 덕분입니다.',
    ' 오래 기억할 것 같습니다.',
    ' 복 받으실 겁니다.',
    ' 저장해 둡니다.',
    ' 다음 글도 기다리겠습니다.')
);

-- ⑪ 점검 비고 · 대여 요청 메모. 짧은 업무 메모라 겹치는 것이 자연스러워 가짓수만 늘린다
UPDATE rental r
JOIN (SELECT rental_no, row_number() OVER (ORDER BY rental_no) rn
        FROM rental WHERE check_result IS NOT NULL) q
  ON q.rental_no = r.rental_no
SET r.check_memo = elt((q.rn - 1) % 12 + 1,
  '이상 없습니다.',
  '소독 후 보관했습니다.',
  '가벼운 흠집이 있습니다.',
  '바퀴 한쪽이 뻑뻑해 손봤습니다.',
  '쿠션 커버는 새것으로 갈았습니다.',
  '충전기 포함해 모두 반납되었습니다.',
  '사용감 있으나 작동에는 문제없습니다.',
  '나사 조임만 다시 했습니다.',
  '세척 후 건조까지 마쳤습니다.',
  '배터리 성능이 조금 떨어져 교체 예정입니다.',
  '외관 흠집 외에는 깨끗합니다.',
  '');

UPDATE rental r
JOIN (SELECT rental_no, row_number() OVER (ORDER BY rental_no) rn
        FROM rental WHERE request_memo IS NOT NULL) q
  ON q.rental_no = r.rental_no
SET r.request_memo = elt((q.rn - 1) % 12 + 1,
  '오전에 방문하면 좋겠습니다.',
  '엘리베이터가 없는 3층입니다.',
  '설치까지 부탁드립니다.',
  '주차 공간이 좁으니 미리 연락 주세요.',
  '어르신이 낮에 주무셔서 오후가 낫습니다.',
  '사용법을 간단히 알려 주시면 감사하겠습니다.',
  '반납일에 맞춰 수거도 가능한지 궁금합니다.',
  '현관이 좁아 분해해서 들여야 할 수도 있습니다.',
  '가능하면 평일 저녁에 받고 싶습니다.',
  '아이가 자는 시간은 피해 주시면 좋겠습니다.',
  '경비실에 맡겨 주셔도 괜찮습니다.',
  '');

-- ════════ 확인 ════════
SELECT '회원' 항목, count(*) 개수 FROM member
UNION ALL SELECT '  보호자', count(*) FROM member WHERE member_type='USER'
UNION ALL SELECT '  돌보미', count(*) FROM member WHERE member_type='CAREGIVER'
UNION ALL SELECT '  기관',   count(*) FROM member WHERE member_type='AGENCY'
UNION ALL SELECT '요청서',   count(*) FROM care_request
UNION ALL SELECT '문의(대화방)', count(*) FROM care_link
UNION ALL SELECT '대화 메시지', count(*) FROM chat_message
UNION ALL SELECT '구직 공고', count(*) FROM job_post
UNION ALL SELECT '기관',     count(*) FROM agency
UNION ALL SELECT '제품',     count(*) FROM product
UNION ALL SELECT '실물',     count(*) FROM item
UNION ALL SELECT '대여',     count(*) FROM rental
UNION ALL SELECT '게시글',   count(*) FROM board
UNION ALL SELECT '답변',     count(*) FROM answer
UNION ALL SELECT '댓글',     count(*) FROM comment
UNION ALL SELECT '알림',     count(*) FROM alarm
UNION ALL SELECT '우편번호', count(*) FROM zipcode;

-- ★ 추천(recommend)은 이 파일에서 만들지 않는다.
--   점수 계산은 RecommendMgr 가 한다. SQL 로 따로 넣으면 자바가 계산한 값과
--   어긋나서 "화면 점수와 DB 점수가 다르다" 는 문제가 생긴다.
--   데이터를 넣은 뒤 한 번만 아래 주소를 열면 전체 요청서의 추천이 계산된다.
--
--      localhost/careshare/recalc.jsp
