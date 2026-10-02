-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 신고 처리 결과를 네 가지로 늘린다 (ADM-05)
--
--  지금은 process_yn 이 Y/N 둘뿐이라 "처리했다"만 적을 수 있고
--  관리자가 무엇을 했는지(숨겼는지 · 경고했는지 · 문제없다고 봤는지)는 남지 않는다.
--  화면설계서 24번 관리자 화면의 단추가 세 개(숨기기 · 경고 · 문제없음)이므로
--  결과를 적을 칸으로 바꾼다.
--
--    process_result  WAIT(미처리) / HIDE(숨김) / WARN(경고) / PASS(문제없음)
--    process_date    관리자가 처리한 일시
--
--  대상마다 "숨기기" 가 뜻하는 것이 다르다. 관리자 화면이 이렇게 처리한다.
--    게시글      board.status          → HIDDEN
--    기관        agency.approve_status → PENDING (검색 · 대여에서 빠진다)
--    매칭 상대   숨기기 없음. 경고만 남기고 정지는 회원 관리(ADM-04)에서 따로 한다
--                사람을 바로 정지시키면 진행 중인 매칭과 대여까지 한꺼번에 끊긴다
--
--  ★ 한 번만 돌린다. 두 번 돌리면 ① 에서 Duplicate column name 으로 멈춘다.
--  ★ table.sql · data.sql 에도 같은 내용이 들어 있으므로
--    DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
-- ════════════════════════════════════════════════════════════
USE careshare;

-- ① 칸 넣기
ALTER TABLE `report`
  ADD COLUMN `process_result` VARCHAR(10) NOT NULL DEFAULT 'WAIT'
      COMMENT 'WAIT(미처리) / HIDE(숨김) / WARN(경고) / PASS(문제없음)'  AFTER `reason`,
  ADD COLUMN `process_date` DATETIME NULL
      COMMENT '관리자가 처리한 일시. 미처리면 비어 있다'                 AFTER `process_result`;

-- ② 신고 일시와 처리 결과를 채운다 (data.sql 과 똑같은 규칙이다)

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


-- ③ 낡은 칸을 버린다. 여기까지 와야 AdminMgr 가 새 칸을 쓸 수 있다
ALTER TABLE `report` DROP COLUMN `process_yn`;


-- ════════ 확인 ════════
SELECT '대상별 · 처리 결과별' AS 확인;
SELECT target_kind 대상,
       sum(process_result = 'WAIT') 미처리,
       sum(process_result = 'HIDE') 숨김,
       sum(process_result = 'WARN') 경고,
       sum(process_result = 'PASS') 문제없음,
       count(*) 합계
  FROM report GROUP BY target_kind ORDER BY 6 DESC;

SELECT '숨김으로 처리한 글이 실제로 가려졌는지 (전부 HIDDEN 이어야 한다)' AS 확인;
SELECT b.status 글상태, count(*) 건수
  FROM report r JOIN board b ON b.board_no = r.target_no
 WHERE r.target_kind = 'BOARD' AND r.process_result = 'HIDE'
 GROUP BY 1;

SELECT '신고 일시가 흩어졌는지' AS 확인;
SELECT min(reg_date) 가장오래된신고, max(reg_date) 최근신고, count(DISTINCT date(reg_date)) 날짜가짓수
  FROM report;

SELECT '미처리 신고 (관리자 화면이 쓸 쿼리)' AS 확인;
SELECT r.report_no 번호, r.target_kind 대상,
       CASE r.target_kind
         WHEN 'BOARD'  THEN (SELECT b.title       FROM board  b WHERE b.board_no  = r.target_no)
         WHEN 'AGENCY' THEN (SELECT a.agency_name FROM agency a WHERE a.agency_no = r.target_no)
         WHEN 'LINK'   THEN (SELECT concat(m.name, ' 돌보미')
                               FROM care_link l JOIN member m ON m.member_id = l.caregiver_id
                              WHERE l.link_no = r.target_no)
       END AS 대상이름,
       r.member_id 신고자, r.reason 사유, r.reg_date 신고일시
  FROM report r
 WHERE r.process_result = 'WAIT'
 ORDER BY r.reg_date DESC
 LIMIT 10;
