-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 시연 데이터의 시간 순서와 대화 내용 바로잡기
--
--  고치는 것
--    ① 돌봄 요청서 : 상태와 날짜가 맞지 않던 것 (완료인데 종료일이 미래, 모집 중인데 시작일이 지남,
--                     등록일이 시작일보다 늦음, 하루 돌봄인데 종료일이 있음)
--    ② 매칭 확정 돌보미 : 지역·대상이 맞지 않던 돌보미를 맞는 돌보미로 바꾼다.
--                     확정 돌보미의 대화방(연결)이 없던 것을 만든다.
--    ③ 대화방(연결) : 요청서 상태와 맞지 않던 상태(모집 중인데 수락 등)를 바로잡고,
--                     지역·대상이 맞지 않던 돌보미를 바꾼다.
--    ④ 대화 메시지 : 순서대로 흘러가는 대화로 다시 쓴다. 제안·수락·거절 안내 메시지를 넣는다.
--    ⑤ 커뮤니티 : 글보다 먼저 달린 답변·댓글, 질문 글이 아닌 곳에 달린 답변,
--                 질문 주제와 맞지 않는 답변, 글 성격과 맞지 않는 댓글을 바로잡는다.
--    ⑥ 가입일 · 등록일 : 가입하기 전에 쓴 글·신청이 없게 회원·돌보미·기관·제품·실물의 날짜를 앞당긴다.
--    ⑦ 알림 : 받는 사람과 문구, 시각을 실제 일과 맞춘다.
--    ⑧ 구직 공고 : 기간 만료인데 종료일이 안 지난 공고, 돌보미와 맞지 않는 소개 글을 바로잡는다.
--                  발표용 bbb 에게 구직 중인 공고를 하나 둔다.
--
--  ★ 시연 데이터만 고친다. 팀원이 화면에서 직접 만든 줄은 건드리지 않는다.
--      · 시연 회원 : usr001~usr300, cgv001~cgv500, agn01~agn30, aaa, bbb  (admin 은 건드리지 않는다)
--      · 시각을 직접 넣은 표(요청서·연결·메시지·글·답변·댓글·신고·알림)는 초가 00 인 줄만 시연 데이터로 본다.
--        화면에서 만든 줄은 now() 로 들어가 초가 붙는다.
--      · 기본값(가입·등록 시각)으로 들어간 표(회원·돌보미·기관·제품·실물·도움됐어요·반납 알림)는
--        여러 줄이 똑같은 시각을 가진 줄(한 번에 넣은 시연 데이터)만 고친다.
--        화면에서 하나씩 만든 줄은 시각이 저마다 다르다.
--  ★ 줄을 지우지 않는다. 새로 넣는 것은 확정 돌보미의 대화방이 아예 없던 요청서의
--    대화방과 그 메시지, 그리고 bbb 의 구직 공고 하나뿐이다.
--  ★ 여러 번 돌려도 결과가 같다.
--  ★ 다 돌린 뒤 localhost/careshare/recalc.jsp 를 한 번 열어 추천을 다시 계산한다
--    (모집 중 요청서의 시작일이 바뀌었다).
-- ════════════════════════════════════════════════════════════
USE careshare;

-- 시연 데이터 속 "오늘". 대여 데이터가 9월 28일을 오늘로 두고 만들어져 있어 같은 날에 맞춘다.
-- 기록(등록·매칭·완료·메시지·알림)은 이 시각을 넘지 않는다.
SET @base := '2026-09-28 21:00:00';
-- 모집 중 요청서의 가장 이른 시작일. 발표(10월 13일 예정, 늦춰질 수 있음) 뒤로 넉넉히 둔다.
SET @recruit_from := '2026-10-26';

DROP TABLE IF EXISTS zz_req, zz_reqn, zz_cand, zz_bbb, zz_pick, zz_link, zz_linkn, zz_msg,
                     zz_topic, zz_ans, zz_qna, zz_aal, zz_ral, zz_first, zz_move;

-- ════════ ① 돌봄 요청서 ════════
--  상태마다 날짜가 지켜야 할 순서
--    완료(DONE)      등록 < 매칭 < 시작 ≤ 종료 ≤ 완료 확인 ≤ 후기 ≤ 오늘
--    매칭(MATCHED)   등록 < 매칭 ≤ 오늘, 종료일은 발표 뒤 (아직 돌보는 중)
--    모집(RECRUIT)   등록 ≤ 오늘 < 시작 (시작일은 발표 뒤)
--    만료(EXPIRED)   등록 < 시작 < 오늘 (시작일이 지나도록 매칭되지 않음)
--    취소(CANCELED)  등록 ≤ 오늘
--  하루 돌봄(ONEDAY)은 종료일을 비운다 (requestProc.jsp 와 같게).
--  돌봄 기간(종료 - 시작)은 원래 값을 쓰되 14~120일 사이로 둔다.
CREATE TABLE zz_req AS
SELECT r.request_no, r.status, r.care_type, r.member_id, r.reg_date old_reg,
       if(r.care_type = 'ONEDAY', 0,
          least(greatest(ifnull(datediff(r.end_date, r.start_date), 30), 14), 120)) dur,
       mod(crc32(concat('요청시작', r.request_no)), 1000) c1,
       mod(crc32(concat('요청등록', r.request_no)), 1000) c2,
       mod(crc32(concat('요청시각', r.request_no)), 720)  c3,
       mod(crc32(concat('요청매칭', r.request_no)), 1000) c4,
       mod(crc32(concat('매칭시각', r.request_no)), 720)  c5,
       mod(crc32(concat('완료일',   r.request_no)), 1000) c6,
       mod(crc32(concat('완료시각', r.request_no)), 180)  c7,
       mod(crc32(concat('후기시각', r.request_no)), 4320) c8,
       mod(crc32(concat('요청종료', r.request_no)), 1000) c9
FROM care_request r
WHERE r.member_id REGEXP '^(usr[0-9]{3}|aaa)$'
  AND second(r.reg_date) = 0;

CREATE TABLE zz_reqn AS
SELECT y.*,
       CASE WHEN y.status = 'DONE'
            THEN least(timestampadd(MINUTE, 60 + y.c8, y.n_done), timestampadd(MINUTE, -30, @base)) END n_review
FROM (
  SELECT x.*,
         CASE WHEN x.status IN ('DONE', 'MATCHED')
              THEN timestamp(date_add(date(x.n_reg), INTERVAL 1 + mod(x.c4, 3) DAY),
                             sec_to_time((540 + x.c5) * 60)) END n_matched,
         CASE WHEN x.status = 'DONE'
              THEN timestamp(date_add(ifnull(x.n_end, x.n_start), INTERVAL mod(x.c6, 3) DAY),
                             sec_to_time((1080 + x.c7) * 60)) END n_done
  FROM (
    SELECT s.*,
           if(s.care_type = 'ONEDAY', NULL,
              CASE WHEN s.status = 'MATCHED'
                   THEN greatest(date_add(s.n_start, INTERVAL s.dur DAY),
                                 date_add(@recruit_from, INTERVAL mod(s.c9, 40) DAY))
                   ELSE date_add(s.n_start, INTERVAL s.dur DAY) END) n_end,
           CASE WHEN s.member_id = 'aaa' AND s.status = 'RECRUIT' THEN s.old_reg
                WHEN s.status = 'RECRUIT'
                THEN timestamp(date_sub(date(@base), INTERVAL 1 + mod(s.c2, 30) DAY), sec_to_time((540 + s.c3) * 60))
                WHEN s.status = 'MATCHED'
                THEN timestamp(date_sub(least(s.n_start, date(@base)), INTERVAL 6 + mod(s.c2, 20) DAY), sec_to_time((540 + s.c3) * 60))
                WHEN s.status = 'CANCELED'
                THEN s.n_canreg
                ELSE timestamp(date_sub(s.n_start, INTERVAL 5 + mod(s.c2, 20) DAY), sec_to_time((540 + s.c3) * 60))
           END n_reg
    FROM (
      SELECT z.*,
             timestamp(date_sub(date(@base), INTERVAL 5 + mod(z.c2, 60) DAY), sec_to_time((540 + z.c3) * 60)) n_canreg,
             CASE z.status
               WHEN 'DONE'     THEN date_sub(date(@base), INTERVAL 3 + mod(z.c1, 80) + z.dur DAY)
               WHEN 'MATCHED'  THEN if(z.care_type = 'ONEDAY',
                                       date_add(@recruit_from, INTERVAL mod(z.c1, 30) DAY),
                                       date_add(date_sub(date(@base), INTERVAL 20 DAY), INTERVAL mod(z.c1, 45) DAY))
               WHEN 'RECRUIT'  THEN if(z.member_id = 'aaa', date(@recruit_from),
                                       date_add(@recruit_from, INTERVAL mod(z.c1, 60) DAY))
               WHEN 'EXPIRED'  THEN date_sub(date(@base), INTERVAL 3 + mod(z.c1, 50) DAY)
               ELSE                 date_add(date(date_sub(date(@base), INTERVAL 5 + mod(z.c2, 60) DAY)), INTERVAL 7 + mod(z.c1, 30) DAY)
             END n_start
      FROM zz_req z
    ) s
  ) x
) y;

UPDATE care_request r
JOIN zz_reqn n ON n.request_no = r.request_no
SET r.start_date   = n.n_start,
    r.end_date     = n.n_end,
    r.reg_date     = n.n_reg,
    r.matched_date = if(r.status IN ('DONE', 'MATCHED'), n.n_matched, r.matched_date),
    r.done_date    = if(r.status = 'DONE', n.n_done, r.done_date),
    r.review_date  = if(r.status = 'DONE' AND r.review IS NOT NULL, n.n_review, r.review_date);

-- ════════ ② 매칭 확정 돌보미 ════════
--  돌보미는 요청서의 돌봄 대상을 돌볼 수 있고, 요청서의 구가 활동 지역에 들어 있어야 한다
--  (추천 1단계와 같은 조건). 승인되고 활동 중인 시연 돌보미만 후보로 둔다.
--  후보 순서는 요청서마다 crc32 로 섞는다.
CREATE TABLE zz_cand AS
SELECT r.request_no, c.member_id,
       row_number() OVER (PARTITION BY r.request_no
                          ORDER BY crc32(concat('후보', r.request_no, '_', c.member_id))) rk
FROM care_request r
JOIN zz_req z ON z.request_no = r.request_no
JOIN caregiver c ON c.approve_status = 'APPROVED' AND c.active_yn = 'Y'
                AND c.member_id REGEXP '^cgv[0-9]{3}$'
JOIN member m ON m.member_id = c.member_id AND m.status = 'ACTIVE'
WHERE EXISTS (SELECT 1 FROM caregiver_option o
               WHERE o.member_id = c.member_id AND o.kind = 'TARGET' AND o.code_value = r.target_type)
  AND EXISTS (SELECT 1 FROM caregiver_option o
               WHERE o.member_id = c.member_id AND o.kind = 'REGION' AND o.code_value = r.gu);
ALTER TABLE zz_cand ADD INDEX (request_no, member_id), ADD INDEX (request_no, rk);

-- 발표용 돌보미 bbb(해운대·수영, 어르신)는 맞는 완료 돌봄 12건을 맡는다.
--  bbb 가 그 요청서의 다른 대화방(첫 번째가 아닌)에 이미 있으면 겹치므로 고르지 않는다.
CREATE TABLE zz_bbb AS
SELECT r.request_no
FROM care_request r
JOIN zz_req z ON z.request_no = r.request_no
WHERE r.status = 'DONE' AND r.rating > 0 AND r.target_type = 'SENIOR'
  AND r.gu IN (SELECT code_value FROM caregiver_option WHERE member_id = 'bbb' AND kind = 'REGION')
  AND NOT EXISTS (SELECT 1 FROM care_link l
                   WHERE l.request_no = r.request_no AND l.caregiver_id = 'bbb'
                     AND l.link_no != (SELECT min(l2.link_no) FROM care_link l2 WHERE l2.request_no = r.request_no))
ORDER BY r.request_no
LIMIT 12;

-- 그 밖의 매칭·완료 요청서는 지금 돌보미가 조건에 맞으면 그대로 두고, 아니면 후보 중에서 고른다.
--  ★ 그 요청서의 다른 대화방에 이미 있는 돌보미는 고르지 않는다 (요청서·돌보미 한 쌍은 대화방 하나).
CREATE TABLE zz_pick AS
SELECT t.request_no, t.member_id
FROM (
  SELECT c.request_no, c.member_id,
         row_number() OVER (PARTITION BY c.request_no ORDER BY c.rk) k
  FROM zz_cand c
  JOIN care_request r ON r.request_no = c.request_no
  WHERE r.status IN ('MATCHED', 'DONE')
    AND NOT EXISTS (SELECT 1 FROM care_link l WHERE l.request_no = c.request_no AND l.caregiver_id = c.member_id)
) t
WHERE t.k = 1;

UPDATE care_request r
JOIN zz_bbb b ON b.request_no = r.request_no
SET r.caregiver_id = 'bbb';

UPDATE care_request r
JOIN zz_req z ON z.request_no = r.request_no
JOIN zz_pick p ON p.request_no = r.request_no
LEFT JOIN zz_bbb b ON b.request_no = r.request_no
SET r.caregiver_id = p.member_id
WHERE r.status IN ('MATCHED', 'DONE')
  AND b.request_no IS NULL
  AND NOT (   EXISTS (SELECT 1 FROM zz_cand c WHERE c.request_no = r.request_no AND c.member_id = r.caregiver_id)
          AND NOT EXISTS (SELECT 1 FROM care_link l
                           WHERE l.request_no = r.request_no AND l.caregiver_id = r.caregiver_id
                             AND l.link_no != (SELECT min(l2.link_no) FROM care_link l2 WHERE l2.request_no = r.request_no)));

-- 매칭·완료된 요청서는 금액이 정해져 있어야 한다. 협의(0원)였던 것은 합의한 금액을 넣는다
-- (제안을 수락하면 acceptOffer 가 제안 금액을 요청서에 적는 것과 같다).
UPDATE care_request r
JOIN zz_req z ON z.request_no = r.request_no
SET r.pay = 13000 + mod(crc32(concat('합의금액', r.request_no)), 6) * 1000
WHERE r.status IN ('MATCHED', 'DONE') AND r.pay = 0;

-- 확정 돌보미의 대화방이 아예 없던 요청서에 대화방을 만든다.
--  매칭은 대화방 안에서 제안을 수락해야 이루어지므로 대화방 없이 매칭될 수 없다.
--  시각과 메시지 내용은 아래 ③ ④ 에서 다른 대화방과 같은 규칙으로 채운다.
INSERT INTO care_link (request_no, caregiver_id, started_by, status, reg_date)
SELECT r.request_no, r.caregiver_id, 'USER', 'ACCEPTED', timestamp(date(r.reg_date), '12:00:00')
FROM care_request r
JOIN zz_req z ON z.request_no = r.request_no
WHERE r.status IN ('MATCHED', 'DONE')
  AND NOT EXISTS (SELECT 1 FROM care_link l WHERE l.request_no = r.request_no);

-- 메시지가 하나도 없는 시연 대화방에는 메시지 자리 네 개를 만든다 (내용은 ④ 에서 쓴다)
INSERT INTO chat_message (link_no, sender_id, content, read_yn, reg_date)
SELECT l.link_no, r.member_id, '-', 'Y', l.reg_date
FROM care_link l
JOIN care_request r ON r.request_no = l.request_no
JOIN zz_req z ON z.request_no = r.request_no
JOIN (SELECT 1 k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4) n
WHERE second(l.reg_date) = 0
  AND NOT EXISTS (SELECT 1 FROM chat_message c WHERE c.link_no = l.link_no);

-- ════════ ③ 대화방(연결) ════════
--  요청서 상태에 맞는 연결 상태
--    매칭·완료 요청서  첫 번째 대화방 = 확정 돌보미와의 수락(ACCEPTED) 대화방
--                      나머지는 거절(REJECTED)이면 그대로, 아니면 종료(CLOSED. 다른 돌보미와 매칭되어 닫힘)
--    모집 중 요청서    수락(ACCEPTED)은 있을 수 없으므로 제안됨(OFFERED), 종료(CLOSED)는 문의 중(CHAT)
--  문의 중(CHAT)인 대화방은 보호자가 먼저 문의한 것으로 둔다. 돌보미는 제안을 보내야 대화를 열 수 있다.
--  돌보미가 요청서의 대상·지역과 맞지 않으면 후보 중에서 바꾼다 (그 요청서의 다른 대화방에 있는 돌보미는 빼고).
CREATE TABLE zz_link AS
SELECT l.link_no, l.request_no, l.caregiver_id old_cg, l.status old_st, l.started_by old_by,
       r.status rst, r.caregiver_id req_cg,
       row_number() OVER (PARTITION BY l.request_no ORDER BY l.link_no) lk
FROM care_link l
JOIN care_request r ON r.request_no = l.request_no
JOIN zz_req z ON z.request_no = r.request_no
WHERE second(l.reg_date) = 0;

CREATE TABLE zz_linkn AS
SELECT t.*,
       if(t.n_st = 'CHAT', 'USER', t.old_by) n_by
FROM (
  SELECT k.*,
         CASE WHEN k.rst IN ('MATCHED', 'DONE') AND k.lk = 1 THEN 'ACCEPTED'
              WHEN k.rst IN ('MATCHED', 'DONE') THEN if(k.old_st = 'REJECTED', 'REJECTED', 'CLOSED')
              WHEN k.rst = 'RECRUIT' AND k.old_st = 'ACCEPTED' THEN 'OFFERED'
              WHEN k.rst = 'RECRUIT' AND k.old_st = 'CLOSED' THEN 'CHAT'
              WHEN k.rst = 'RECRUIT' THEN k.old_st
              ELSE if(k.old_st = 'REJECTED', 'REJECTED', 'CLOSED')
         END n_st,
         -- 돌보미를 바꿔야 하는가 (수락 대화방은 확정 돌보미로 맞춘다)
         CASE WHEN k.rst IN ('MATCHED', 'DONE') AND k.lk = 1 THEN 0
              WHEN k.old_cg = k.req_cg THEN 1
              WHEN EXISTS (SELECT 1 FROM zz_cand c WHERE c.request_no = k.request_no AND c.member_id = k.old_cg) THEN 0
              ELSE 1 END need_cg
  FROM zz_link k
) t;

-- 바꿀 대화방마다 순번을 매기고, 후보 가운데 그 요청서에 아직 없는 돌보미를 같은 순번으로 짝짓는다
ALTER TABLE zz_linkn ADD COLUMN n_cg VARCHAR(20) NULL;

UPDATE zz_linkn k
SET k.n_cg = if(k.rst IN ('MATCHED', 'DONE') AND k.lk = 1, k.req_cg, k.old_cg);

UPDATE zz_linkn k
JOIN (
  SELECT x.link_no, x.request_no,
         row_number() OVER (PARTITION BY x.request_no ORDER BY x.link_no) j
  FROM zz_linkn x WHERE x.need_cg = 1
) a ON a.link_no = k.link_no
JOIN (
  SELECT c.request_no, c.member_id,
         row_number() OVER (PARTITION BY c.request_no ORDER BY c.rk) j
  FROM zz_cand c
  JOIN care_request r ON r.request_no = c.request_no
  WHERE NOT EXISTS (SELECT 1 FROM care_link l WHERE l.request_no = c.request_no AND l.caregiver_id = c.member_id)
    AND (r.caregiver_id IS NULL OR c.member_id != r.caregiver_id)
) p ON p.request_no = a.request_no AND p.j = a.j
SET k.n_cg = p.member_id;

-- 시각
--   한밤중 대화가 생기지 않게 시각은 "깨어 있는 시간"(08:00~22:00, 하루 840분) 위에서 벌린 뒤 실제 시각으로 되돌린다.
--     a = (2000-01-01 부터 지난 날 수) × 840 + (그날 08:00 부터 지난 분, 0~840)
--   대화방이 열리는 때 : 요청서 등록 1~5시간 뒤부터, 끝나는 때(매칭 시각 또는 오늘)까지의 앞쪽 절반 안
--   제안 : 돌보미가 먼저 연락한 대화방은 대화방이 열린 그때, 보호자가 먼저 문의한 대화방은 대화 도중
--   수락 : 요청서의 매칭 시각과 같다 (acceptOffer 가 한 번에 바꾼다)
--   거절 : 제안 뒤, 끝나는 때 전
--   제안이 있는데 메시지가 적어 [제안] 앞에 대화가 들어갈 자리가 없으면(제안 하나, 또는 제안과 답 하나)
--   돌보미가 제안으로 먼저 연락한 대화방으로 둔다.
ALTER TABLE zz_linkn
  ADD COLUMN cnt INT, ADD COLUMN has_offer TINYINT,
  ADD COLUMN a_ws INT, ADD COLUMN a_we INT, ADD COLUMN a_reg INT, ADD COLUMN a_offer INT, ADD COLUMN a_reply INT,
  ADD COLUMN n_reg DATETIME, ADD COLUMN n_offer DATETIME, ADD COLUMN n_reply DATETIME;

UPDATE zz_linkn k
SET k.cnt = (SELECT count(*) FROM chat_message c WHERE c.link_no = k.link_no AND second(c.reg_date) = 0);

UPDATE zz_linkn k
SET k.has_offer = (k.n_st IN ('OFFERED', 'ACCEPTED', 'REJECTED') OR (k.n_st = 'CLOSED' AND k.n_by = 'CAREGIVER'));

UPDATE zz_linkn k
SET k.n_by = 'CAREGIVER'
WHERE k.has_offer = 1
  AND k.cnt < if(k.n_st IN ('ACCEPTED', 'REJECTED'), 3, 2);

UPDATE zz_linkn k
JOIN care_request r ON r.request_no = k.request_no
SET k.a_we = if(k.rst IN ('MATCHED', 'DONE'), (datediff(date(r.matched_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(r.matched_date), '08:00:00'), r.matched_date), 0), 840)), (datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)));

UPDATE zz_linkn k
JOIN care_request r ON r.request_no = k.request_no
SET k.a_ws = (datediff(date(r.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(r.reg_date), '08:00:00'), r.reg_date), 0), 840))
           + least(60 + CAST(mod(crc32(concat('연결시작', k.link_no)), 240) AS SIGNED),
                   floor((k.a_we - (datediff(date(r.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(r.reg_date), '08:00:00'), r.reg_date), 0), 840))) / 3));

UPDATE zz_linkn k
SET k.a_reg = k.a_ws + floor(greatest(k.a_we - k.a_ws, 0) * mod(crc32(concat('연결일', k.link_no)), 50) / 100);

UPDATE zz_linkn k
SET k.a_offer = CASE WHEN k.has_offer = 0 THEN NULL
                     WHEN k.n_by = 'CAREGIVER' THEN k.a_reg
                     ELSE k.a_reg + greatest(floor((k.a_we - k.a_reg)
                                     * (30 + mod(crc32(concat('제안시각', k.link_no)), 40)) / 100), 10) END;

UPDATE zz_linkn k
SET k.a_reply = CASE WHEN k.n_st = 'ACCEPTED' THEN k.a_we
                     WHEN k.n_st = 'REJECTED'
                     THEN k.a_offer + greatest(floor((k.a_we - k.a_offer)
                                     * (20 + mod(crc32(concat('거절시각', k.link_no)), 60)) / 100), 5)
                     ELSE NULL END;

UPDATE zz_linkn k
JOIN care_request r ON r.request_no = k.request_no
SET k.n_reg   = timestampadd(MINUTE, 480 + mod(k.a_reg, 840), timestamp(date_add('2000-01-01', INTERVAL floor((k.a_reg) / 840) DAY))),
    k.n_offer = if(k.a_offer IS NULL, NULL, timestampadd(MINUTE, 480 + mod(k.a_offer, 840), timestamp(date_add('2000-01-01', INTERVAL floor((k.a_offer) / 840) DAY)))),
    k.n_reply = CASE WHEN k.n_st = 'ACCEPTED' THEN r.matched_date
                     WHEN k.a_reply IS NULL THEN NULL
                     ELSE timestampadd(MINUTE, 480 + mod(k.a_reply, 840), timestamp(date_add('2000-01-01', INTERVAL floor((k.a_reply) / 840) DAY))) END;

UPDATE care_link l
JOIN zz_linkn k ON k.link_no = l.link_no
JOIN care_request r ON r.request_no = l.request_no
SET l.caregiver_id = k.n_cg,
    l.status       = k.n_st,
    l.started_by   = k.n_by,
    l.reg_date     = k.n_reg,
    l.offer_start  = if(k.has_offer, r.start_date, NULL),
    l.offer_end    = if(k.has_offer, r.end_date, NULL),
    l.offer_pay    = if(k.has_offer,
                        if(k.n_st = 'ACCEPTED', r.pay,
                           if(r.pay > 0, r.pay + if(mod(crc32(concat('제안금액', l.link_no)), 3) = 2, 1000, 0),
                              13000 + mod(crc32(concat('제안금액', l.link_no)), 6) * 1000)),
                        NULL),
    l.offer_msg    = if(k.has_offer,
                        elt(mod(crc32(concat('제안말', l.link_no)), 6) + 1,
                            '말씀하신 조건으로 도와드릴 수 있습니다. 확인해 주시면 감사하겠습니다.',
                            '요청서 잘 읽었습니다. 비슷한 상황을 돌본 경험이 있어 제안드립니다.',
                            '사는 곳이 가까워서 시간 약속은 꼭 지킬 수 있습니다.',
                            '처음 한 주는 가족분과 함께 맞춰 가면서 진행하면 좋겠습니다.',
                            '편하게 대화 나눠 보시고 결정해 주세요.',
                            '경력은 프로필에 적어 두었습니다. 궁금한 점은 언제든 물어봐 주세요.'),
                        NULL),
    l.offer_date   = k.n_offer,
    l.reply_date   = k.n_reply;

-- ════════ ④ 대화 메시지 ════════
--  대화방마다 메시지 수는 그대로 두고 보낸 사람 · 내용 · 시각 · 읽음만 다시 쓴다.
--  흐름
--    보호자가 먼저 문의한 대화방 : 보호자 인사 → 돌보미 일정 답 → 보호자 걱정 → 돌보미 경험 답
--                                  → 금액 이야기 → … → (제안이 있으면) 돌보미 [제안] → 보호자 수락·거절
--    돌보미가 먼저 제안한 대화방 : 돌보미 [제안] → 보호자 질문 → 돌보미 답 → … → 보호자 수락·거절
--  [제안] 메시지는 MatchMgr.insertOffer 가 남기는 것과 같은 모양으로 쓴다.
--  화면(getOfferer)은 이 메시지를 보낸 사람을 제안한 쪽으로 읽는다.
--  걱정과 답은 돌봄 대상(어르신 · 장애가 있는 가족 · 영유아)에 맞춰 짝을 지어 고른다.
--  시각은 대화방이 열린 때부터 끝나는 때(수락·거절 시각, 매칭 시각 또는 오늘)까지 순서대로 벌린다.
CREATE TABLE zz_msg AS
SELECT c.msg_no, c.link_no,
       row_number() OVER (PARTITION BY c.link_no ORDER BY c.msg_no) i,
       count(*) OVER (PARTITION BY c.link_no) n
FROM chat_message c
JOIN zz_linkn k ON k.link_no = c.link_no
WHERE second(c.reg_date) = 0;
ALTER TABLE zz_msg ADD PRIMARY KEY (msg_no);

ALTER TABLE zz_msg
  ADD COLUMN st VARCHAR(10), ADD COLUMN by_ VARCHAR(10), ADD COLUMN has_offer TINYINT,
  ADD COLUMN m INT, ADD COLUMN kind VARCHAR(10), ADD COLUMN step INT,
  ADD COLUMN t0 INT, ADD COLUMN tm INT, ADD COLUMN t1 INT, ADD COLUMN t INT,
  ADD COLUMN guardian VARCHAR(20), ADD COLUMN cg VARCHAR(20), ADD COLUMN v INT, ADD COLUMN w INT;

UPDATE zz_msg x
JOIN care_link l ON l.link_no = x.link_no
JOIN care_request r ON r.request_no = l.request_no
JOIN zz_linkn k ON k.link_no = x.link_no
SET x.st = l.status, x.by_ = l.started_by, x.has_offer = k.has_offer,
    x.guardian = r.member_id, x.cg = l.caregiver_id,
    x.v = mod(crc32(concat('대화주제', l.link_no)), 4) + 1,
    x.w = mod(crc32(concat('대화말투', l.link_no)), 4) + 1,
    x.t0 = k.a_reg, x.tm = k.a_offer,
    x.t1 = CASE WHEN l.status IN ('ACCEPTED', 'REJECTED') THEN k.a_reply
                WHEN l.status = 'CLOSED' THEN k.a_we - 30
                WHEN l.status = 'OFFERED'
                THEN least(k.a_offer + 60 + mod(crc32(concat('대화끝', l.link_no)), 2000), (datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)))
                ELSE least(k.a_reg + 300 + mod(crc32(concat('대화끝', l.link_no)), 2500), (datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)))
           END;

-- 몇 번째 메시지가 [제안] 인가 (없으면 0)
UPDATE zz_msg x
SET x.m = CASE WHEN x.has_offer = 0 THEN 0
               WHEN x.by_ = 'CAREGIVER' THEN 1
               WHEN x.st IN ('ACCEPTED', 'REJECTED') AND x.n >= 2 THEN x.n - 1
               ELSE x.n END;

-- 메시지 종류 : OFFER([제안]) / REPLY(수락·거절 답) / TALK(대화)
--  TALK 의 step : 1 인사, 2 일정 답, 3 걱정, 4 경험 답, 5 금액, 6 금액 답, 7 마무리
--  보호자가 먼저 문의했으면 i 번째가 step i, 돌보미가 먼저 제안했으면 [제안] 다음부터 step 3 으로 이어진다.
UPDATE zz_msg x
SET x.kind = CASE WHEN x.m > 0 AND x.i = x.m THEN 'OFFER'
                  WHEN x.st IN ('ACCEPTED', 'REJECTED') AND x.n >= 2 AND x.i = x.n THEN 'REPLY'
                  ELSE 'TALK' END,
    x.step = least(if(x.by_ = 'CAREGIVER' AND x.m = 1, x.i + 1, x.i), 7);

-- 시각
UPDATE zz_msg x
SET x.t = CASE
  WHEN x.m > 0 AND x.i < x.m THEN x.t0 + floor((x.tm - x.t0) * (x.i - 1) / greatest(x.m - 1, 1))
  WHEN x.m > 0 AND x.i = x.m THEN x.tm
  WHEN x.m > 0               THEN x.tm + floor((x.t1 - x.tm) * (x.i - x.m) / (x.n - x.m))
  ELSE                            x.t0 + floor((x.t1 - x.t0) * (x.i - 1) / greatest(x.n - 1, 1))
END;

UPDATE chat_message c
JOIN zz_msg x ON x.msg_no = c.msg_no
JOIN care_link l ON l.link_no = x.link_no
JOIN care_request r ON r.request_no = l.request_no
SET c.reg_date = CASE WHEN x.kind = 'OFFER' THEN l.offer_date
                       WHEN x.kind = 'REPLY' THEN l.reply_date
                       ELSE timestampadd(MINUTE, 480 + mod(x.t, 840), timestamp(date_add('2000-01-01', INTERVAL floor((x.t) / 840) DAY))) END,
    c.sender_id = CASE WHEN x.kind = 'OFFER' THEN x.cg
                       WHEN x.kind = 'REPLY' THEN x.guardian
                       WHEN mod(x.step, 2) = 1 THEN x.guardian
                       ELSE x.cg END,
    c.read_yn = if(l.status IN ('CHAT', 'OFFERED') AND x.i = x.n
                   AND mod(crc32(concat('안읽음', l.link_no)), 3) = 0, 'N', 'Y'),
    c.content = CASE
      -- [제안] — MatchMgr.insertOffer 와 같은 모양
      WHEN x.kind = 'OFFER' THEN concat('[제안] ',
             l.offer_start, if(l.offer_end IS NULL, ' 부터', concat(' ~ ', l.offer_end)), ' · ',
             if(l.offer_pay > 0, concat('시간당 ', format(l.offer_pay, 0), '원'), '금액 협의'),
             '\n', l.offer_msg)
      WHEN x.kind = 'REPLY' AND x.st = 'ACCEPTED'
        THEN concat('제안 수락했습니다. ', date_format(r.start_date, '%c월 %e일'), '에 뵙겠습니다. 잘 부탁드립니다.')
      WHEN x.kind = 'REPLY'
        THEN elt(mod(crc32(concat('거절말', l.link_no)), 3) + 1,
               '죄송하지만 이번에는 다른 분과 진행하기로 했습니다. 신경 써 주셔서 감사합니다.',
               '일정이 조금 맞지 않아서 이번에는 어렵겠습니다. 제안 주셔서 감사합니다.',
               '가족과 상의해 보니 이번에는 진행하기 어렵겠습니다. 죄송합니다.')
      -- 1 보호자 인사
      WHEN x.step = 1 THEN elt(x.w,
             '안녕하세요. 올려 둔 요청서 보시고 일정이 되시는지 여쭤보려고 연락드렸습니다.',
             '안녕하세요. 프로필 보고 연락드렸습니다. 요청서 내용 한번 봐 주실 수 있을까요?',
             '안녕하세요. 돌봄 요청서 올린 보호자입니다. 혹시 이번 일정 가능하실까요?',
             '안녕하세요. 추천 목록에서 보고 연락드립니다. 시간 괜찮으실 때 답 주세요.')
      -- 2 돌보미 일정 답 (요청서의 요일 · 시각을 그대로 말한다)
      WHEN x.step = 2 THEN concat(elt(x.w,
             '안녕하세요. 요청서 확인했습니다. ',
             '네, 반갑습니다. ',
             '안녕하세요. 연락 주셔서 감사합니다. ',
             '네 안녕하세요. '),
             concat_ws(' · ',
               if(substr(r.day_bit, 1, 1) = '1', '월', NULL), if(substr(r.day_bit, 2, 1) = '1', '화', NULL),
               if(substr(r.day_bit, 3, 1) = '1', '수', NULL), if(substr(r.day_bit, 4, 1) = '1', '목', NULL),
               if(substr(r.day_bit, 5, 1) = '1', '금', NULL), if(substr(r.day_bit, 6, 1) = '1', '토', NULL),
               if(substr(r.day_bit, 7, 1) = '1', '일', NULL)),
             ' ', time_format(r.start_time, '%H:%i'), '~', time_format(r.end_time, '%H:%i'),
             elt(x.w, ' 일정이면 가능합니다.', ' 시간대가 비어 있어서 맞춰 드릴 수 있습니다.',
                      ' 일정 괜찮습니다.', ' 가능합니다.'))
      -- 3 보호자 걱정 (돌보미가 먼저 제안했으면 제안에 대한 인사를 붙인다)
      WHEN x.step = 3 THEN concat(if(x.by_ = 'CAREGIVER', '제안 주셔서 감사합니다. ', ''),
             CASE r.target_type
               WHEN 'INFANT' THEN elt(x.v,
                 '아이가 낯을 좀 가리는 편인데 괜찮으실까요?',
                 '어린이집 하원 뒤에 저녁까지 봐 주실 수 있을까요?',
                 '이유식 시작한 지 얼마 안 돼서 먹이는 것도 부탁드려도 될까요?',
                 '아이가 아직 낮잠을 두 번 자는데 시간 맞춰 재워 주실 수 있을까요?')
               WHEN 'DISABLED' THEN elt(x.v,
                 '휠체어를 쓰고 있어서 이동 보조가 필요한데 경험 있으실까요?',
                 '의사 표현이 서툴러서 처음에는 낯을 좀 가립니다. 괜찮으실까요?',
                 '복지관 프로그램에 다니고 있어서 오가는 길에 동행이 필요합니다.',
                 '감각이 예민한 편이라 큰 소리를 힘들어합니다. 참고 부탁드립니다.')
               ELSE elt(x.v,
                 '어머니가 거동이 불편하셔서 이동하실 때 부축이 필요한데 괜찮으실까요?',
                 '아버지가 치매 초기셔서 같은 말씀을 반복하실 때가 많습니다. 괜찮으실까요?',
                 '병원 통원이 한 달에 두세 번 있는데 동행도 해 주실 수 있을까요?',
                 '식사를 잘 안 드시려고 하셔서 식사 챙기는 게 제일 걱정입니다.')
             END)
      -- 4 돌보미 경험 답 (3 과 같은 번호끼리 짝)
      WHEN x.step = 4 THEN CASE r.target_type
               WHEN 'INFANT' THEN elt(x.v,
                 '괜찮습니다. 처음 며칠은 부모님 계실 때 같이 놀면서 익숙해지면 좋겠습니다.',
                 '네, 하원 뒤 저녁 시간 가능합니다. 저녁 식사도 챙겨 줄 수 있습니다.',
                 '네, 이유식 먹여 본 경험 많습니다. 양과 시간만 알려 주세요.',
                 '네, 낮잠 시간은 꼭 맞추겠습니다. 생활 리듬 적어 주시면 그대로 하겠습니다.')
               WHEN 'DISABLED' THEN elt(x.v,
                 '네, 휠체어 이동 보조 경험 있습니다. 차량 타고 내리는 것도 도와드릴 수 있습니다.',
                 '처음에는 천천히 다가가겠습니다. 좋아하는 것을 알려 주시면 도움이 됩니다.',
                 '네, 복지관 오가는 길 동행 가능합니다. 시간 맞춰 모시겠습니다.',
                 '알겠습니다. 조용한 환경을 유지하도록 신경 쓰겠습니다.')
               ELSE elt(x.v,
                 '네, 거동이 불편하신 어르신 부축은 여러 번 해 봤습니다. 천천히 맞춰 걷겠습니다.',
                 '치매 어르신을 돌본 경험이 있습니다. 같은 말씀을 하셔도 편하게 대해 드리겠습니다.',
                 '네, 병원 동행 가능합니다. 진료 내용은 메모해서 알려 드리겠습니다.',
                 '드시기 편한 걸로 조금씩 자주 챙겨 드리겠습니다. 드신 양은 따로 알려 드릴게요.')
             END
      -- 5 보호자 금액 이야기 (제안을 이미 받았으면 금액 대신 만남 이야기)
      WHEN x.step = 5 THEN
             CASE WHEN x.by_ = 'CAREGIVER'
                    THEN '제안 주신 금액은 괜찮습니다. 시작 전에 한번 뵙고 이야기 나눌 수 있을까요?'
                  WHEN r.pay > 0
                    THEN concat('금액은 요청서에 적은 대로 시간당 ', format(r.pay, 0), '원으로 생각하고 있는데 괜찮으실까요?')
                  ELSE '금액은 협의로 해 두었는데 시간당 어느 정도 생각하고 계신가요?' END
      -- 6 돌보미 금액 답
      WHEN x.step = 6 THEN
             CASE WHEN x.by_ = 'CAREGIVER'
                    THEN '네, 편하신 날 알려 주시면 맞춰 가겠습니다.'
                  WHEN r.pay > 0
                    THEN elt(x.w, '네, 그 금액이면 괜찮습니다.', '네, 괜찮습니다. 일정만 맞으면 바로 시작할 수 있습니다.',
                                  '네, 그렇게 하겠습니다.', '네, 요청서 금액으로 하겠습니다.')
                  ELSE concat('보통 시간당 ', format(13000 + mod(crc32(concat('희망금액', l.link_no)), 6) * 1000, 0),
                              '원 정도 받고 있습니다. 일정에 따라 조정은 가능합니다.') END
      -- 7 보호자 마무리
      ELSE '네 알겠습니다. 가족과 이야기해 보고 다시 연락드리겠습니다.'
    END;

-- ════════ ④-2 대화방 알림 ════════
--  보호자가 먼저 문의한 대화방은 돌보미에게, 돌보미가 먼저 제안한 대화방은 보호자에게 알림이 간다.
--  이름은 성만 보이고 나머지는 가린다 (매칭 확정 전).
UPDATE alarm a
JOIN zz_linkn k ON k.link_no = CAST(substring_index(a.link_url, '=', -1) AS UNSIGNED)
JOIN care_link l ON l.link_no = k.link_no
JOIN care_request r ON r.request_no = l.request_no
JOIN member g ON g.member_id = r.member_id
JOIN member c ON c.member_id = l.caregiver_id
SET a.member_id = if(l.started_by = 'CAREGIVER', r.member_id, l.caregiver_id),
    a.content   = if(l.started_by = 'CAREGIVER',
                     concat('돌보미 ', left(c.name, 1), '○○ 님이 요청서에 제안을 보냈습니다.'),
                     concat('보호자 ', left(g.name, 1), '○○ 님이 돌봄 문의를 보냈습니다.')),
    a.reg_date  = l.reg_date
WHERE a.alarm_kind = 'MATCH'
  AND a.link_url LIKE '/care/chat.jsp?link_no=%'
  AND second(a.reg_date) = 0;

-- ════════ ⑤ 커뮤니티 ════════
-- 글 : 모두 자정(00:00)에 올라온 것으로 찍혀 있던 시각을 하루 중 아무 때로 바꾼다
UPDATE board b
SET b.reg_date = timestamp(date(b.reg_date), sec_to_time((540 + mod(crc32(concat('글시각', b.board_no)), 720)) * 60))
WHERE b.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$'
  AND time(b.reg_date) = '00:00:00';

-- 답변 알림이 어느 답변의 알림인지 미리 짝지어 둔다 (답변을 옮기기 전에)
--  시연 데이터는 답변 시각과 알림 시각을 같게 넣었다. 같은 글에 같은 시각 답변이 여럿이면 번호 순서로 짝짓는다.
CREATE TABLE zz_aal AS
SELECT x.alarm_no, y.answer_no
FROM (SELECT a.alarm_no, CAST(substring_index(a.link_url, '=', -1) AS UNSIGNED) board_no, a.reg_date,
             row_number() OVER (PARTITION BY a.link_url, a.reg_date ORDER BY a.alarm_no) k
        FROM alarm a
       WHERE a.alarm_kind = 'BOARD' AND a.link_url LIKE '/community/read.jsp?board_no=%'
         AND second(a.reg_date) = 0) x
JOIN (SELECT an.answer_no, an.board_no, an.reg_date,
             row_number() OVER (PARTITION BY an.board_no, an.reg_date ORDER BY an.answer_no) k
        FROM answer an JOIN board b ON b.board_no = an.board_no
       WHERE an.member_id != b.member_id AND second(an.reg_date) = 0) y
  ON y.board_no = x.board_no AND y.reg_date = x.reg_date AND y.k = x.k;

-- 답변은 질문(QNA) 글에만 달 수 있다 (화면 19 는 질문 글에만 답변 칸을 보여 준다).
--  정보·후기·이야기 글에 달려 있던 답변은 질문 글로 옮긴다. 질문 글에 고르게 나눠 단다.
CREATE TABLE zz_qna AS
SELECT b.board_no, row_number() OVER (ORDER BY crc32(concat('질문순', b.board_no))) - 1 q
FROM board b
WHERE b.category = 'QNA' AND b.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$' AND second(b.reg_date) = 0;

CREATE TABLE zz_ans AS
SELECT a.answer_no, row_number() OVER (ORDER BY a.answer_no) - 1 j
FROM answer a JOIN board b ON b.board_no = a.board_no
WHERE b.category != 'QNA' AND second(a.reg_date) = 0
  AND a.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$' AND b.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$';

UPDATE answer a
JOIN zz_ans x ON x.answer_no = a.answer_no
JOIN zz_qna q ON q.q = mod(x.j, (SELECT count(*) FROM (SELECT 1 FROM zz_qna) t))
SET a.board_no = q.board_no;

-- 자기 질문에 자기가 답한 것은 다른 보호자로 바꾼다 (한 번 바꿔도 겹치면 다른 씨앗으로 한 번 더)
UPDATE answer a
JOIN board b ON b.board_no = a.board_no
SET a.member_id = concat('usr', lpad(mod(crc32(concat('답변자바꿈', a.answer_no)), 300) + 1, 3, '0'))
WHERE a.member_id = b.member_id AND second(a.reg_date) = 0;

UPDATE answer a
JOIN board b ON b.board_no = a.board_no
SET a.member_id = concat('usr', lpad(mod(crc32(concat('답변자바꿈2', a.answer_no)), 300) + 1, 3, '0'))
WHERE a.member_id = b.member_id AND second(a.reg_date) = 0;

-- 답변 시각 : 글이 올라온 20분 뒤부터 2주 안 (깨어 있는 시간 안에서), 오늘을 넘지 않게
UPDATE answer a
JOIN board b ON b.board_no = a.board_no
SET a.reg_date = timestampadd(MINUTE, 480 + mod((datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) + 20 + mod(crc32(concat('답변시각', a.answer_no)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) - 20, 14 * 840), 1)), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) + 20 + mod(crc32(concat('답변시각', a.answer_no)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) - 20, 14 * 840), 1))) / 840) DAY)))
WHERE second(a.reg_date) = 0 AND a.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$';

-- 답변 글 : 질문 주제에 맞는 조언 + 쓴 사람(보호자 · 돌보미)에 맞는 첫마디 + 맺음말
--  (글자 비교 규칙(collation)이 board 와 같아야 하므로 board.title 칸을 그대로 본떠 만든다)
CREATE TABLE zz_topic AS SELECT CAST(0 AS SIGNED) n, title topic FROM board WHERE 1 = 0;
INSERT INTO zz_topic VALUES
  (1, '치매 초기 어머니 낮 시간'),
  (2, '전동 침대 대여 기간'),
  (3, '장기요양등급 신청 절차'),
  (4, '돌보미 분 식사 문제'),
  (5, '휠체어 좌석 폭 고르기'),
  (6, '야간 돌봄 비용'),
  (7, '욕창 초기 대처'),
  (8, '복지용구 자부담 금액'),
  (9, '퇴원 후 집 정리'),
  (10, '이유식 시작 시기'),
  (11, '카시트 장착 방법'),
  (12, '활동지원 시간 배정'),
  (13, '돌봄 중간에 사람을 바꿀 때');

UPDATE answer a
JOIN (
  SELECT an.answer_no, t.n,
         row_number() OVER (PARTITION BY an.board_no ORDER BY an.answer_no) - 1
           + mod(crc32(concat('답변순', an.board_no)), 3) ab,
         mod(crc32(concat('첫마디', an.board_no)), 6) o2,
         row_number() OVER (ORDER BY an.answer_no) - 1 rn
  FROM answer an
  JOIN board b ON b.board_no = an.board_no
  JOIN zz_topic t ON b.title LIKE concat(t.topic, '%')
  WHERE second(an.reg_date) = 0 AND an.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$'
) q ON q.answer_no = a.answer_no
JOIN zz_topic t ON t.n = q.n
SET a.content = concat(
      if(a.member_id LIKE 'usr%',
         elt(mod(floor(q.ab / 3) + q.o2, 6) + 1,
           '저도 같은 일을 겪었습니다. ', '작년에 비슷한 상황이었습니다. ', '저희 어머니도 그러셨습니다. ',
           '삼 년째 아버지를 모시고 있습니다. ', '저도 처음에 똑같이 헤맸습니다. ', ''),
         elt(mod(floor(q.ab / 3) + q.o2, 4) + 1,
           '돌보미로 일하고 있습니다. ', '현장에서 자주 받는 질문이라 적어 봅니다. ',
           '요양보호사로 일하면서 겪은 내용입니다. ', '돌봄 일을 한 지 오 년 됐습니다. ')),
      CASE t.n
        WHEN 1 THEN elt(mod(q.ab, 3) + 1,
              '가스 차단기를 달고 나서 마음이 한결 놓였습니다. 주간보호센터도 같이 알아보시면 좋습니다.',
              '낮에 혼자 계시는 시간이 길면 주간보호센터나 방문 돌봄을 함께 쓰시는 걸 권해 드립니다.',
              '하루 일과표를 냉장고에 붙여 두니 덜 헷갈려 하셨습니다. 중간중간 전화로 확인도 하고 있습니다.')
        WHEN 2 THEN elt(mod(q.ab, 3) + 1,
              '처음에는 한 달로 잡고 써 보시다가 연장하시는 편이 안전합니다.',
              '등급이 있으시면 급여로 빌리실 수 있어서 기간을 길게 잡아도 부담이 덜합니다.',
              '회복 기간이 정해져 있지 않으면 석 달 정도로 잡고 상태를 보시는 분이 많습니다.')
        WHEN 3 THEN elt(mod(q.ab, 3) + 1,
              '건강보험공단에 전화로 신청하시면 방문 조사 일정을 잡아 줍니다.',
              '신청하고 한 달쯤 지나서 결과가 나왔습니다. 의사 소견서도 미리 받아 두세요.',
              '방문 조사 때는 평소 힘들어하시는 부분을 있는 그대로 말씀하시는 게 중요합니다.')
        WHEN 4 THEN elt(mod(q.ab, 3) + 1,
              '대부분 도시락을 챙겨 오십니다. 처음 만날 때 미리 여쭤보시면 서로 편합니다.',
              '돌봄 시간에 식사 시간이 끼어 있으면 미리 정해 두시는 편이 좋습니다. 꼭 차려 드리지 않으셔도 됩니다.',
              '서로 부담 없게 처음에 정해 두시면 됩니다. 간단한 간식 정도면 충분합니다.')
        WHEN 5 THEN elt(mod(q.ab, 3) + 1,
              '앉으셨을 때 엉덩이 양옆에 손가락 두 개 정도 여유가 있으면 맞습니다.',
              '너무 넓으면 몸이 한쪽으로 기울어서 오래 앉아 계시기 힘듭니다.',
              '대여 기관에 직접 가서 앉아 보고 고르시는 걸 추천합니다.')
        WHEN 6 THEN elt(mod(q.ab, 3) + 1,
              '야간은 낮보다 시간당 금액이 조금 높은 편입니다. 미리 협의하시는 게 좋습니다.',
              '밤새 깨어 있어야 하는지, 같이 주무셔도 되는지에 따라 금액이 많이 달라집니다.',
              '일주일에 두세 번만 야간을 맡기고 나머지는 가족이 나눠 맡는 집도 많습니다.')
        WHEN 7 THEN elt(mod(q.ab, 3) + 1,
              '붉어진 곳은 누르지 마시고 두 시간마다 자세를 바꿔 주세요. 짓무르기 시작하면 바로 병원에 가셔야 합니다.',
              '욕창 방지 매트리스를 빌려 쓰니 확실히 덜했습니다.',
              '습기가 차지 않게 관리하는 게 중요합니다. 방문 간호를 받아 보시는 것도 방법입니다.')
        WHEN 8 THEN elt(mod(q.ab, 3) + 1,
              '일반은 15퍼센트, 감경 대상이면 6~9퍼센트만 내시면 됩니다.',
              '연간 한도 안에서만 급여가 되니 품목별로 남은 금액을 확인해 보세요.',
              '급여 품목인지에 따라 자부담이 크게 달라집니다. 기관에 먼저 물어보세요.')
        WHEN 9 THEN elt(mod(q.ab, 3) + 1,
              '문턱과 미끄러운 매트부터 치우시고 화장실에 손잡이를 다시는 걸 추천합니다.',
              '침대 높이를 낮추고 다니시는 길에 짐을 두지 않는 것만으로도 많이 달라집니다.',
              '퇴원 전에 병원 사회복지사와 상담하면 필요한 용품을 정리해 줍니다.')
        WHEN 10 THEN elt(mod(q.ab, 3) + 1,
              '보통 생후 4~6개월 사이에 시작합니다. 소아과에서 한번 상담받아 보세요.',
              '쌀미음부터 한 숟가락씩 시작해서 천천히 늘렸습니다.',
              '새 재료는 사흘쯤 간격을 두고 하나씩 먹여 보시면 알레르기를 확인하기 쉽습니다.')
        WHEN 11 THEN elt(mod(q.ab, 3) + 1,
              '장착하고 나서 앞뒤로 흔들어 보세요. 2센티 넘게 움직이면 다시 고정하셔야 합니다.',
              '돌 전에는 뒤보기로 장착하는 게 안전합니다.',
              '대여하실 때 기관에 장착 방법을 보여 달라고 하시면 대부분 알려 줍니다.')
        WHEN 12 THEN elt(mod(q.ab, 3) + 1,
              '주민센터에 변경 신청을 하시면 다시 조사해서 시간을 조정해 줍니다.',
              '등하원처럼 꼭 필요한 시간을 먼저 정리해서 가시면 상담이 수월합니다.',
              '활동지원사 선생님과 요일별로 시간을 나눠 쓰는 집이 많습니다.')
        WHEN 13 THEN elt(mod(q.ab, 3) + 1,
              '바꾸시기 전에 지금 분께 먼저 솔직하게 말씀드리는 게 서로 덜 서운합니다.',
              '인수인계 날을 하루 잡아서 두 분이 함께 계시게 하면 어르신이 덜 낯설어하십니다.',
              '계약 기간이 남아 있으면 미리 상의해서 날짜를 정하세요.')
      END,
      elt(mod(q.rn, 6) + 1,
        ' 도움이 되셨으면 좋겠습니다.', ' 잘 해결되시길 바랍니다.', ' 더 궁금하신 것 있으면 댓글 남겨 주세요.',
        ' 제 경험이라 다를 수도 있습니다.', ' 힘내세요.', ''));

-- 댓글 : 자기 글에 단 댓글은 다른 보호자로, 시각은 글이 올라온 10분 뒤부터 20일 안
UPDATE comment c
JOIN board b ON c.target_kind = 'BOARD' AND b.board_no = c.target_no
SET c.member_id = concat('usr', lpad(mod(crc32(concat('댓글쓴이바꿈', c.comment_no)), 300) + 1, 3, '0'))
WHERE c.member_id = b.member_id AND second(c.reg_date) = 0;

UPDATE comment c
JOIN board b ON c.target_kind = 'BOARD' AND b.board_no = c.target_no
SET c.member_id = concat('usr', lpad(mod(crc32(concat('댓글쓴이바꿈2', c.comment_no)), 300) + 1, 3, '0'))
WHERE c.member_id = b.member_id AND second(c.reg_date) = 0;

UPDATE comment c
JOIN board b ON c.target_kind = 'BOARD' AND b.board_no = c.target_no
SET c.reg_date = timestampadd(MINUTE, 480 + mod((datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) + 10 + mod(crc32(concat('댓글시각', c.comment_no)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) - 10, 20 * 840), 1)), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) + 10 + mod(crc32(concat('댓글시각', c.comment_no)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) - 10, 20 * 840), 1))) / 840) DAY)))
WHERE second(c.reg_date) = 0 AND c.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$';

UPDATE comment c
JOIN answer an ON c.target_kind = 'ANSWER' AND an.answer_no = c.target_no
SET c.reg_date = timestampadd(MINUTE, 480 + mod((datediff(date(an.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(an.reg_date), '08:00:00'), an.reg_date), 0), 840)) + 10 + mod(crc32(concat('댓글시각', c.comment_no)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(an.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(an.reg_date), '08:00:00'), an.reg_date), 0), 840)) - 10, 10 * 840), 1)), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(an.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(an.reg_date), '08:00:00'), an.reg_date), 0), 840)) + 10 + mod(crc32(concat('댓글시각', c.comment_no)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(an.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(an.reg_date), '08:00:00'), an.reg_date), 0), 840)) - 10, 10 * 840), 1))) / 840) DAY)))
WHERE second(c.reg_date) = 0 AND c.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$';

-- 댓글 글 : 글 성격에 맞춘다 (질문 · 정보 · 물품 후기 · 이야기). 사진이 없는 글에 사진 이야기를 하지 않는다.
UPDATE comment c
JOIN (
  SELECT cm.comment_no, b.category,
         row_number() OVER (PARTITION BY b.category ORDER BY cm.comment_no) - 1 rn
  FROM comment cm JOIN board b ON cm.target_kind = 'BOARD' AND b.board_no = cm.target_no
  WHERE second(cm.reg_date) = 0 AND cm.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$'
) q ON q.comment_no = c.comment_no
SET c.content = CASE q.category
  WHEN 'QNA' THEN concat(
    elt(mod(q.rn, 6) + 1, '저도 궁금했던 내용입니다.', '답변들 보고 많이 배웠습니다.', '저희 집도 같은 고민 중입니다.',
                          '좋은 답변이 많이 달렸네요.', '저도 같은 걸 물어보려던 참이었습니다.', '해결되시면 어떻게 하셨는지 알려 주세요.'),
    elt(mod(floor(q.rn / 6), 4) + 1, ' 감사합니다.', ' 참고하겠습니다.', '', ' 잘 해결되시길 바랍니다.'))
  WHEN 'INFO' THEN concat(
    elt(mod(q.rn, 6) + 1, '정리가 잘 되어 있네요.', '처음 알았습니다.', '메모해 두겠습니다.',
                          '좋은 정보네요.', '다시 읽으려고 저장했습니다.', '모르고 지나칠 뻔했습니다.'),
    elt(mod(floor(q.rn / 6), 4) + 1, ' 감사합니다.', ' 많이 배웁니다.', '', ' 또 올려 주세요.'))
  WHEN 'REVIEW' THEN concat(
    elt(mod(q.rn, 6) + 1, '후기 잘 봤습니다.', '저도 빌려 볼까 고민 중이었는데 도움이 됐습니다.', '실제로 써 본 이야기라 믿음이 갑니다.',
                          '저도 같은 걸 쓰고 있는데 공감합니다.', '꼼꼼한 후기 고맙습니다.', '반납할 때 이야기도 궁금했는데 덕분에 알았습니다.'),
    elt(mod(floor(q.rn / 6), 4) + 1, ' 감사합니다.', ' 참고하겠습니다.', '', ' 또 올려 주세요.'))
  ELSE concat(
    elt(mod(q.rn, 6) + 1, '공감합니다.', '읽으면서 눈물이 났습니다.', '저희 집 이야기 같습니다.',
                          '용기 내어 쓰신 글 같습니다.', '제 얘기인 줄 알았습니다.', '한참을 들여다봤습니다.'),
    elt(mod(floor(q.rn / 6), 4) + 1, ' 힘내세요.', ' 응원하겠습니다.', ' 건강 챙기세요.', ' 저도 힘내 보겠습니다.'))
END;

-- 도움됐어요 : 글이 올라온 뒤 30일 안 (한 번에 넣어 같은 시각이 찍혀 있던 것)
UPDATE helpful h
JOIN board b ON h.target_kind = 'BOARD' AND b.board_no = h.target_no
SET h.reg_date = timestampadd(MINUTE, 480 + mod((datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) + 5 + mod(crc32(concat('도움시각', h.target_no, '_', h.member_id)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) - 5, 30 * 840), 1)), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) + 5 + mod(crc32(concat('도움시각', h.target_no, '_', h.member_id)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(b.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(b.reg_date), '08:00:00'), b.reg_date), 0), 840)) - 5, 30 * 840), 1))) / 840) DAY)))
WHERE h.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$'
  AND h.reg_date IN (SELECT d FROM (SELECT reg_date d FROM helpful GROUP BY reg_date HAVING count(*) >= 2) zz_bulk);

-- 답변 알림 : 옮긴 답변이면 받는 사람과 주소도 새 질문 글에 맞춘다. 시각은 답변 시각과 같다.
UPDATE alarm al
JOIN zz_aal x ON x.alarm_no = al.alarm_no
JOIN answer an ON an.answer_no = x.answer_no
JOIN board b ON b.board_no = an.board_no
SET al.member_id = b.member_id,
    al.link_url  = concat('/community/read.jsp?board_no=', b.board_no),
    al.reg_date  = an.reg_date;

-- ════════ ⑧ 구직 공고 ════════
--  공고 상태와 날짜를 맞춘다 (기능설계서 9.2)
--    구직 중(OPEN)   가능 기간이 발표 뒤까지 남아 있다 (그대로 둔다)
--    마감(CLOSED)    돌보미가 스스로 닫았다 (날짜는 그대로 둔다)
--    기간 만료(EXPIRED) 가능 종료일이 이미 지났다 → 종료일을 오늘 전으로 옮긴다
--  공고 소개 글은 돌보미가 돌볼 수 있는 대상과 가능 일정에 맞춘다.
--    어르신을 돌보지 않는 돌보미가 "어르신 말벗을 잘합니다", 자격이 없는 돌보미가
--    "요양보호사 자격이 있습니다" 라고 쓰던 것을 없앤다. 자격 이야기는 넣지 않는다.
--  시연 공고만 고친다 (시연 돌보미 · 등록 시각의 초가 00).
UPDATE job_post j
SET j.end_date   = date_sub(date(@base), INTERVAL 1 + mod(crc32(concat('만료일', j.post_no)), 25) DAY),
    j.start_date = date_sub(date(@base), INTERVAL 1 + mod(crc32(concat('만료일', j.post_no)), 25)
                                               + 30 + mod(crc32(concat('만료기간', j.post_no)), 60) DAY),
    j.reg_date   = timestamp(date_sub(date(@base), INTERVAL 1 + mod(crc32(concat('만료일', j.post_no)), 25)
                                                 + 30 + mod(crc32(concat('만료기간', j.post_no)), 60)
                                                 + 1 + mod(crc32(concat('만료등록', j.post_no)), 10) DAY),
                             sec_to_time((540 + mod(crc32(concat('공고시각', j.post_no)), 720)) * 60))
WHERE j.status = 'EXPIRED' AND j.member_id REGEXP '^cgv[0-9]{3}$' AND second(j.reg_date) = 0
  AND j.end_date >= date(@base);

UPDATE job_post j
SET j.reg_date = timestamp(date(j.reg_date), sec_to_time((540 + mod(crc32(concat('공고시각', j.post_no)), 720)) * 60))
WHERE j.member_id REGEXP '^cgv[0-9]{3}$' AND time(j.reg_date) = '00:00:00';

-- 발표용 bbb 는 구직 중인 공고를 하나 둔다. 돌보미 프로필의 "돌봄 요청 보내기" 를 보여 줄 수 있게
-- (공고가 없으면 그 버튼이 나오지 않는다). 일정 · 금액은 bbb 프로필과 같게 둔다.
INSERT INTO job_post (member_id, start_date, end_date, day_bit, start_time, end_time,
                      care_type, pay, pay_nego, intro, status, reg_date)
SELECT c.member_id, '2026-09-15', '2026-12-31', c.day_bit, c.start_time, c.end_time,
       'REGULAR', c.pay, c.pay_nego, '', 'OPEN', '2026-09-14 10:20:00'
FROM caregiver c
WHERE c.member_id = 'bbb'
  AND NOT EXISTS (SELECT 1 FROM job_post x WHERE x.member_id = 'bbb');

UPDATE job_post j
JOIN caregiver c ON c.member_id = j.member_id
JOIN (SELECT o.member_id,
             CASE WHEN sum(o.code_value = 'SENIOR')   > 0 THEN 'SENIOR'
                  WHEN sum(o.code_value = 'DISABLED') > 0 THEN 'DISABLED'
                  WHEN sum(o.code_value = 'INFANT')   > 0 THEN 'INFANT'
                  ELSE 'ETC' END tgt
        FROM caregiver_option o WHERE o.kind = 'TARGET' GROUP BY o.member_id) t ON t.member_id = j.member_id
SET j.intro = concat(
      CASE t.tgt
        WHEN 'INFANT' THEN elt(mod(crc32(concat('공고첫말', j.post_no)), 3) + 1,
          '아이 돌봄 경험이 있습니다.', '등하원과 놀이, 식사 챙기기를 맡아 왔습니다.', '이유식과 낮잠 시간을 잘 맞춰 드립니다.')
        WHEN 'DISABLED' THEN elt(mod(crc32(concat('공고첫말', j.post_no)), 3) + 1,
          '장애가 있는 분의 이동과 활동 보조를 해 왔습니다.', '복지관 동행과 일상생활 보조가 가능합니다.', '천천히 맞춰 가며 돌봐 드립니다.')
        ELSE elt(mod(crc32(concat('공고첫말', j.post_no)), 3) + 1,
          '어르신 돌봄 경험이 있습니다.', '어르신 말벗과 식사 보조를 주로 해 왔습니다.', '병원 동행과 투약 확인을 꼼꼼히 챙깁니다.')
      END,
      ' ',
      concat_ws(' · ',
        if(substr(j.day_bit, 1, 1) = '1', '월', NULL), if(substr(j.day_bit, 2, 1) = '1', '화', NULL),
        if(substr(j.day_bit, 3, 1) = '1', '수', NULL), if(substr(j.day_bit, 4, 1) = '1', '목', NULL),
        if(substr(j.day_bit, 5, 1) = '1', '금', NULL), if(substr(j.day_bit, 6, 1) = '1', '토', NULL),
        if(substr(j.day_bit, 7, 1) = '1', '일', NULL)),
      ' ', time_format(j.start_time, '%H:%i'), '~', time_format(j.end_time, '%H:%i'), ' 가능합니다. ',
      if(j.pay_nego = 'Y', '금액과 시간은 조율할 수 있습니다.',
         elt(mod(crc32(concat('공고끝말', j.post_no)), 2) + 1, '편하게 연락 주세요.', '성실하게 하겠습니다.')))
WHERE j.member_id REGEXP '^(cgv[0-9]{3}|bbb)$' AND second(j.reg_date) = 0;

-- ════════ ⑦ 대여 알림 ════════
--  승인 알림은 신청한 뒤 승인된 때, 연체 알림은 반납 예정일 다음 날 아침에 간다.
--  연체인데 "반납 예정일이 가까워졌습니다" 로 되어 있던 문구도 고친다.
CREATE TABLE zz_ral AS
SELECT a.alarm_no, r.rental_no, r.status, r.reg_date, r.start_date, r.due_date
FROM alarm a
JOIN rental r ON r.member_id = a.member_id AND r.reg_date = a.reg_date AND r.status IN ('RENTED', 'OVERDUE')
WHERE a.alarm_kind = 'RENTAL' AND a.link_url = '/mypage/index.jsp?tab=rental' AND second(a.reg_date) = 0;

UPDATE alarm a
JOIN zz_ral x ON x.alarm_no = a.alarm_no
SET a.content  = if(x.status = 'OVERDUE', '대여하신 물품의 반납 예정일이 지났습니다. 반납해 주세요.',
                                          '신청하신 물품 대여가 승인되었습니다.'),
    a.reg_date = if(x.status = 'OVERDUE',
                    least(timestamp(date_add(x.due_date, INTERVAL 1 DAY), '09:00:00'), @base),
                    timestampadd(MINUTE, 480 + mod((datediff(date(x.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(x.reg_date), '08:00:00'), x.reg_date), 0), 840)) + 60 + mod(crc32(concat('승인시각', x.rental_no)), greatest(least((datediff(date(timestamp(x.start_date, '09:00:00')), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(timestamp(x.start_date, '09:00:00')), '08:00:00'), timestamp(x.start_date, '09:00:00')), 0), 840)) - (datediff(date(x.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(x.reg_date), '08:00:00'), x.reg_date), 0), 840)) - 60, 2 * 840), 1)), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(x.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(x.reg_date), '08:00:00'), x.reg_date), 0), 840)) + 60 + mod(crc32(concat('승인시각', x.rental_no)), greatest(least((datediff(date(timestamp(x.start_date, '09:00:00')), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(timestamp(x.start_date, '09:00:00')), '08:00:00'), timestamp(x.start_date, '09:00:00')), 0), 840)) - (datediff(date(x.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(x.reg_date), '08:00:00'), x.reg_date), 0), 840)) - 60, 2 * 840), 1))) / 840) DAY))));

-- ════════ ⑥ 기관 · 제품 · 실물 · 반납 알림 신청 ════════
--  한 번에 넣어 같은 시각이 찍혀 있어 "등록하기 전에 빌려 간" 모양이 되던 것을 앞당긴다.
--    제품 : 그 제품의 첫 대여 신청 10~130일 전
--    실물 : 제품 등록 10분 뒤부터 4일 안
--    기관 : 첫 제품 등록 3~32일 전 (승인 대기 기관은 최근 1~10일 안에 가입)
--  ★ 시험용 기관(agn31 이후)에 시연 제품이 붙어 있으면 시연 기관으로 옮긴다.
--    영유아·장애인 제품을 넣던 스크립트가 그때 있던 기관 전부에 제품을 나눠 주어,
--    승인 대기 중인 시험 기관에 시연 대여 기록까지 붙었다.
--    시연 회원(usr)의 시연 대여(시각 초 00)가 붙은 제품만 옮긴다. 같은 품목이 없는 승인된 시연 기관으로 간다.
CREATE TABLE zz_move AS
SELECT m.product_no, c.agency_no
FROM (SELECT p.product_no, p.item_name,
             row_number() OVER (PARTITION BY p.item_name ORDER BY p.product_no) k
        FROM product p JOIN agency ag ON ag.agency_no = p.agency_no
       WHERE ag.member_id NOT REGEXP '^agn(0[1-9]|[12][0-9]|30)$'
         AND EXISTS (SELECT 1 FROM rental r WHERE r.product_no = p.product_no
                        AND second(r.reg_date) = 0 AND r.member_id REGEXP '^usr[0-9]{3}$')) m
JOIN (SELECT n.item_name, ag.agency_no,
             row_number() OVER (PARTITION BY n.item_name ORDER BY crc32(concat('옮길기관', n.item_name, ag.agency_no))) k
        FROM (SELECT DISTINCT item_name FROM product) n
        JOIN agency ag ON ag.approve_status = 'APPROVED' AND ag.member_id REGEXP '^agn(0[1-9]|[12][0-9]|30)$'
       WHERE NOT EXISTS (SELECT 1 FROM product x WHERE x.agency_no = ag.agency_no AND x.item_name = n.item_name)) c
  ON c.item_name = m.item_name AND c.k = m.k;

UPDATE product p
JOIN zz_move z ON z.product_no = p.product_no
SET p.agency_no = z.agency_no;

--  날짜를 고칠 제품 : 한 번에 넣어 같은 시각이 찍힌 것, 또는 첫 대여보다 늦게 등록된 것
CREATE TABLE zz_first AS
SELECT p.product_no, min(least(r.reg_date, timestamp(r.start_date))) f
FROM product p JOIN rental r ON r.product_no = p.product_no
GROUP BY p.product_no;
ALTER TABLE zz_first ADD PRIMARY KEY (product_no);

UPDATE product p
JOIN agency ag ON ag.agency_no = p.agency_no
JOIN member m ON m.member_id = ag.member_id
LEFT JOIN zz_first f ON f.product_no = p.product_no
SET p.reg_date = timestamp(date_sub(date(least(ifnull(f.f, @base), @base)), INTERVAL 10 + mod(crc32(concat('제품등록', p.product_no)), 120) DAY),
                           sec_to_time((540 + mod(crc32(concat('제품시각', p.product_no)), 720)) * 60))
WHERE m.member_id REGEXP '^agn(0[1-9]|[12][0-9]|30)$'
  AND (p.reg_date IN (SELECT d FROM (SELECT reg_date d FROM product GROUP BY reg_date HAVING count(*) >= 2) zz_bulk) OR p.reg_date > ifnull(f.f, '9999-12-31'));

UPDATE item i
JOIN product p ON p.product_no = i.product_no
JOIN agency ag ON ag.agency_no = p.agency_no
LEFT JOIN (SELECT item_no, min(least(reg_date, timestamp(start_date))) f FROM rental WHERE item_no IS NOT NULL GROUP BY item_no) fi
       ON fi.item_no = i.item_no
SET i.reg_date = timestampadd(MINUTE, 480 + mod((datediff(date(p.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(p.reg_date), '08:00:00'), p.reg_date), 0), 840)) + 10 + mod(crc32(concat('실물등록', i.item_no)), 4 * 840), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(p.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(p.reg_date), '08:00:00'), p.reg_date), 0), 840)) + 10 + mod(crc32(concat('실물등록', i.item_no)), 4 * 840)) / 840) DAY)))
WHERE ag.member_id REGEXP '^agn(0[1-9]|[12][0-9]|30)$'
  AND (i.reg_date IN (SELECT d FROM (SELECT reg_date d FROM item GROUP BY reg_date HAVING count(*) >= 2) zz_bulk) OR i.reg_date < p.reg_date OR i.reg_date > ifnull(fi.f, '9999-12-31'));

UPDATE agency ag
LEFT JOIN (SELECT agency_no, min(reg_date) f FROM product GROUP BY agency_no) p ON p.agency_no = ag.agency_no
SET ag.reg_date = timestamp(CASE WHEN ag.approve_status = 'PENDING' AND p.f IS NULL
                                 THEN date_sub(date(@base), INTERVAL 1 + mod(crc32(concat('기관등록', ag.agency_no)), 10) DAY)
                                 WHEN p.f IS NULL
                                 THEN date_sub(date(@base), INTERVAL 30 + mod(crc32(concat('기관등록', ag.agency_no)), 300) DAY)
                                 ELSE date_sub(date(p.f), INTERVAL 3 + mod(crc32(concat('기관등록', ag.agency_no)), 30) DAY) END,
                            sec_to_time((540 + mod(crc32(concat('기관시각', ag.agency_no)), 720)) * 60))
WHERE ag.member_id REGEXP '^agn(0[1-9]|[12][0-9]|30)$'
  AND (ag.reg_date IN (SELECT d FROM (SELECT reg_date d FROM agency GROUP BY reg_date HAVING count(*) >= 2) zz_bulk) OR ag.reg_date > ifnull(p.f, '9999-12-31'));

UPDATE return_alert ra
JOIN product p ON p.product_no = ra.product_no
SET ra.reg_date = greatest(timestampadd(MINUTE, 480 + mod((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - mod(crc32(concat('반납알림신청', ra.alert_no)), 20 * 840), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - mod(crc32(concat('반납알림신청', ra.alert_no)), 20 * 840)) / 840) DAY))),
                           timestampadd(DAY, 1, p.reg_date))
WHERE ra.member_id REGEXP '^usr[0-9]{3}$' AND ra.reg_date IN (SELECT d FROM (SELECT reg_date d FROM return_alert GROUP BY reg_date HAVING count(*) >= 2) zz_bulk);

-- ════════ ⑤-2 신고 ════════
--  신고는 대상(글 · 기관 · 대화방)이 생긴 뒤 30분~30일 안, 처리는 신고 뒤 오늘 전까지
UPDATE report rp
LEFT JOIN board b    ON rp.target_kind = 'BOARD'  AND b.board_no  = rp.target_no
LEFT JOIN agency ag  ON rp.target_kind = 'AGENCY' AND ag.agency_no = rp.target_no
LEFT JOIN care_link l ON rp.target_kind = 'LINK'  AND l.link_no   = rp.target_no
SET rp.reg_date = timestampadd(MINUTE, 480 + mod((datediff(date(coalesce(b.reg_date, ag.reg_date, l.reg_date)), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(coalesce(b.reg_date, ag.reg_date, l.reg_date)), '08:00:00'), coalesce(b.reg_date, ag.reg_date, l.reg_date)), 0), 840)) + 30 + mod(crc32(concat('신고시각', rp.report_no)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(coalesce(b.reg_date, ag.reg_date, l.reg_date)), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(coalesce(b.reg_date, ag.reg_date, l.reg_date)), '08:00:00'), coalesce(b.reg_date, ag.reg_date, l.reg_date)), 0), 840)) - 30, 30 * 840), 1)), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(coalesce(b.reg_date, ag.reg_date, l.reg_date)), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(coalesce(b.reg_date, ag.reg_date, l.reg_date)), '08:00:00'), coalesce(b.reg_date, ag.reg_date, l.reg_date)), 0), 840)) + 30 + mod(crc32(concat('신고시각', rp.report_no)), greatest(least((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(coalesce(b.reg_date, ag.reg_date, l.reg_date)), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(coalesce(b.reg_date, ag.reg_date, l.reg_date)), '08:00:00'), coalesce(b.reg_date, ag.reg_date, l.reg_date)), 0), 840)) - 30, 30 * 840), 1))) / 840) DAY)))
WHERE second(rp.reg_date) = 0 AND rp.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|aaa|bbb)$'
  AND coalesce(b.reg_date, ag.reg_date, l.reg_date) IS NOT NULL;

UPDATE report rp
SET rp.process_date = timestampadd(MINUTE, 480 + mod((datediff(date(rp.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(rp.reg_date), '08:00:00'), rp.reg_date), 0), 840)) + 60 + mod(crc32(concat('처리시각', rp.report_no)), greatest((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(rp.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(rp.reg_date), '08:00:00'), rp.reg_date), 0), 840)) - 60, 1)), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(rp.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(rp.reg_date), '08:00:00'), rp.reg_date), 0), 840)) + 60 + mod(crc32(concat('처리시각', rp.report_no)), greatest((datediff(date(@base), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(@base), '08:00:00'), @base), 0), 840)) - (datediff(date(rp.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(rp.reg_date), '08:00:00'), rp.reg_date), 0), 840)) - 60, 1))) / 840) DAY)))
WHERE second(rp.reg_date) = 0 AND rp.process_date IS NOT NULL
  AND rp.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|aaa|bbb)$';

-- ════════ ⑥-2 돌보미 · 회원 가입일 ════════
--  회원마다 처음 한 일(요청서 · 대여 신청 · 글 · 답변 · 댓글 · 신고 · 도움됐어요 · 반납 알림 · 메시지 ·
--  돌보미라면 대화방 · 구직 공고 · 매칭)의 가장 이른 시각을 구한다.
DROP TABLE zz_first;
CREATE TABLE zz_first AS
SELECT member_id, min(t) f FROM (
  SELECT member_id, reg_date t FROM care_request
  UNION ALL SELECT caregiver_id, matched_date FROM care_request WHERE caregiver_id IS NOT NULL
  UNION ALL SELECT caregiver_id, reg_date FROM care_link
  UNION ALL SELECT member_id, reg_date FROM job_post
  UNION ALL SELECT member_id, least(reg_date, timestamp(start_date)) FROM rental
  UNION ALL SELECT member_id, reg_date FROM board
  UNION ALL SELECT member_id, reg_date FROM answer
  UNION ALL SELECT member_id, reg_date FROM comment
  UNION ALL SELECT member_id, reg_date FROM report
  UNION ALL SELECT member_id, reg_date FROM helpful
  UNION ALL SELECT member_id, reg_date FROM return_alert
  UNION ALL SELECT sender_id, reg_date FROM chat_message
) u WHERE t IS NOT NULL
GROUP BY member_id;
ALTER TABLE zz_first ADD PRIMARY KEY (member_id);

--  돌보미 등록 : 처음 한 일 5~154일 전. 한 일이 없으면 승인 대기 · 반려는 최근, 승인된 사람은 예전
UPDATE caregiver c
LEFT JOIN zz_first f ON f.member_id = c.member_id
SET c.reg_date = timestamp(CASE WHEN f.f IS NOT NULL
                                THEN date_sub(date(f.f), INTERVAL 5 + mod(crc32(concat('돌보미등록', c.member_id)), 150) DAY)
                                WHEN c.approve_status != 'APPROVED'
                                THEN date_sub(date(@base), INTERVAL 1 + mod(crc32(concat('돌보미등록', c.member_id)), 15) DAY)
                                ELSE date_sub(date(@base), INTERVAL 20 + mod(crc32(concat('돌보미등록', c.member_id)), 300) DAY) END,
                           sec_to_time((540 + mod(crc32(concat('돌보미시각', c.member_id)), 720)) * 60))
WHERE c.member_id REGEXP '^(cgv[0-9]{3}|bbb)$'
  AND (c.reg_date IN (SELECT d FROM (SELECT reg_date d FROM caregiver GROUP BY reg_date HAVING count(*) >= 2) zz_bulk) OR c.member_id = 'bbb' OR c.reg_date > ifnull(f.f, '9999-12-31'));

--  회원 가입 : 돌보미 · 기관은 돌보미 등록 · 기관 등록 바로 전(30분~25시간),
--              보호자는 처음 한 일 7~206일 전 (한 일이 없으면 오늘부터 10~409일 전)
UPDATE member m
LEFT JOIN caregiver c ON c.member_id = m.member_id
LEFT JOIN agency ag   ON ag.member_id = m.member_id
LEFT JOIN zz_first f  ON f.member_id = m.member_id
SET m.reg_date = CASE
      WHEN c.member_id IS NOT NULL
        THEN timestampadd(MINUTE, 480 + mod((datediff(date(c.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(c.reg_date), '08:00:00'), c.reg_date), 0), 840)) - 30 - mod(crc32(concat('가입시각', m.member_id)), 1500), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(c.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(c.reg_date), '08:00:00'), c.reg_date), 0), 840)) - 30 - mod(crc32(concat('가입시각', m.member_id)), 1500)) / 840) DAY)))
      WHEN ag.member_id IS NOT NULL
        THEN timestampadd(MINUTE, 480 + mod((datediff(date(ag.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(ag.reg_date), '08:00:00'), ag.reg_date), 0), 840)) - 30 - mod(crc32(concat('가입시각', m.member_id)), 1500), 840), timestamp(date_add('2000-01-01', INTERVAL floor(((datediff(date(ag.reg_date), '2000-01-01') * 840 + least(greatest(timestampdiff(MINUTE, timestamp(date(ag.reg_date), '08:00:00'), ag.reg_date), 0), 840)) - 30 - mod(crc32(concat('가입시각', m.member_id)), 1500)) / 840) DAY)))
      WHEN f.f IS NOT NULL
        THEN timestamp(date_sub(date(f.f), INTERVAL 7 + mod(crc32(concat('가입일', m.member_id)), 200) DAY), sec_to_time((540 + mod(crc32(concat('가입시각', m.member_id)), 720)) * 60))
      ELSE timestamp(date_sub(date(@base), INTERVAL 10 + mod(crc32(concat('가입일', m.member_id)), 400) DAY), sec_to_time((540 + mod(crc32(concat('가입시각', m.member_id)), 720)) * 60))
    END
WHERE m.member_id REGEXP '^(usr[0-9]{3}|cgv[0-9]{3}|agn(0[1-9]|[12][0-9]|30)|aaa|bbb)$'
  AND (m.reg_date IN (SELECT d FROM (SELECT reg_date d FROM member GROUP BY reg_date HAVING count(*) >= 2) zz_bulk)
       OR m.reg_date > ifnull(c.reg_date, ifnull(ag.reg_date, ifnull(f.f, '9999-12-31'))));

-- ════════ ② -2 돌보미 통계를 실제 기록으로 다시 맞춘다 ════════
--  확정 돌보미가 바뀌었으므로 후기 수 · 평균 평점 · 완료 수를 다시 센다 (data.sql 과 같은 규칙)
UPDATE caregiver c
LEFT JOIN (
  SELECT caregiver_id, count(*) cnt, round(avg(rating), 1) avg_r
  FROM care_request
  WHERE status = 'DONE' AND caregiver_id IS NOT NULL AND rating > 0
  GROUP BY caregiver_id
) s ON s.caregiver_id = c.member_id
SET c.review_count     = ifnull(s.cnt, 0),
    c.avg_rating       = ifnull(s.avg_r, 0.0),
    c.match_done_count = ifnull(s.cnt, 0) + if(c.member_id = 'bbb', 6, 0)
WHERE c.member_id REGEXP '^(cgv[0-9]{3}|bbb)$';

-- ════════ ②-3 돌보미 후기 글귀 ════════
--  확정 돌보미가 바뀌었으므로 후기 글을 돌봄 대상과 bbb 에 맞게 다시 고른다 (data.sql 과 같은 문장).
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


-- 하루 돌봄은 종료일을 비워 두었으므로, 대화방 제안의 종료일도 같이 비어 있다 (화면에는 "○○ 부터" 로 보인다).
-- recommend(추천) 는 여기서 고치지 않는다. 다 돌린 뒤 recalc.jsp 를 열어 다시 계산한다.

DROP TABLE IF EXISTS zz_req, zz_reqn, zz_cand, zz_bbb, zz_pick, zz_link, zz_linkn, zz_msg,
                     zz_topic, zz_ans, zz_qna, zz_aal, zz_ral, zz_first, zz_move;

-- ════════ 확인 (0 이 아니면 알려 주세요) ════════
SELECT '가입 전에 한 일' 항목, (SELECT count(*) FROM board b JOIN member m ON m.member_id = b.member_id WHERE b.reg_date < m.reg_date)
                       + (SELECT count(*) FROM rental r JOIN member m ON m.member_id = r.member_id WHERE r.reg_date < m.reg_date)
                       + (SELECT count(*) FROM care_request r JOIN member m ON m.member_id = r.member_id WHERE r.reg_date < m.reg_date) 건수
UNION ALL SELECT '글보다 먼저 단 답변·댓글',
         (SELECT count(*) FROM answer a JOIN board b ON b.board_no = a.board_no WHERE a.reg_date < b.reg_date)
       + (SELECT count(*) FROM comment c JOIN board b ON c.target_kind = 'BOARD' AND b.board_no = c.target_no WHERE c.reg_date < b.reg_date)
UNION ALL SELECT '질문 글이 아닌 곳의 답변', (SELECT count(*) FROM answer a JOIN board b ON b.board_no = a.board_no WHERE b.category != 'QNA')
UNION ALL SELECT '등록하기 전에 빌려 간 제품', (SELECT count(*) FROM rental r JOIN product p ON p.product_no = r.product_no WHERE r.reg_date < p.reg_date)
UNION ALL SELECT '메시지 순서 뒤바뀜', (SELECT count(*) FROM chat_message a JOIN chat_message b ON a.link_no = b.link_no AND b.msg_no > a.msg_no AND b.reg_date < a.reg_date)
UNION ALL SELECT '같은 대화방 같은 문장', (SELECT count(*) FROM (SELECT link_no, content FROM chat_message GROUP BY link_no, content HAVING count(*) > 1) x)
UNION ALL SELECT '완료인데 종료일이 오늘 뒤', (SELECT count(*) FROM care_request WHERE status = 'DONE' AND ifnull(end_date, start_date) > '2026-09-28')
UNION ALL SELECT '모집 중인데 시작일이 10/26 전', (SELECT count(*) FROM care_request WHERE status = 'RECRUIT' AND start_date < '2026-10-26' AND second(reg_date) = 0)
UNION ALL SELECT '매칭됐는데 수락 대화방 없음', (SELECT count(*) FROM care_request r WHERE r.status IN ('MATCHED', 'DONE')
                                              AND NOT EXISTS (SELECT 1 FROM care_link l WHERE l.request_no = r.request_no
                                                                AND l.caregiver_id = r.caregiver_id AND l.status = 'ACCEPTED'))
UNION ALL SELECT '모집 중 요청서의 수락·종료 대화방', (SELECT count(*) FROM care_link l JOIN care_request r ON r.request_no = l.request_no
                                                  WHERE r.status = 'RECRUIT' AND l.status IN ('ACCEPTED', 'CLOSED'))
UNION ALL SELECT '지역이 안 맞는 확정 돌보미', (SELECT count(*) FROM care_request r WHERE r.caregiver_id IS NOT NULL
                                             AND NOT EXISTS (SELECT 1 FROM caregiver_option o WHERE o.member_id = r.caregiver_id
                                                               AND o.kind = 'REGION' AND o.code_value = r.gu))
UNION ALL SELECT '기간 만료인데 종료일이 안 지난 공고', (SELECT count(*) FROM job_post WHERE status = 'EXPIRED' AND end_date >= '2026-09-28')
UNION ALL SELECT '구직 중인데 발표 전에 끝나는 공고', (SELECT count(*) FROM job_post WHERE status = 'OPEN' AND end_date < '2026-10-26')
UNION ALL SELECT '돌보미 등록 전에 올린 공고', (SELECT count(*) FROM job_post j JOIN caregiver c ON c.member_id = j.member_id WHERE j.reg_date < c.reg_date);
