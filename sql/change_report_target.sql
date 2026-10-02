-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 신고(report) 를 세 가지 대상으로 늘린다
--
--  지금은 board_no 한 칸뿐이라 게시글만 신고할 수 있다.
--  기관(화면 11)과 매칭 상대(화면 8)도 신고할 수 있게 대상 구분을 둔다.
--
--    target_kind  BOARD(게시글) / AGENCY(기관) / LINK(매칭 상대)
--    target_no    그 대상의 번호
--
--  comment · helpful 이 이미 쓰는 방식과 같다.
--  대상이 세 표로 갈려서 한 칸에 외래키를 걸 수 없으므로 외래키는 두지 않는다.
--  대신 신고 폼(community/report.jsp)이 대상이 실제로 있는지 확인한다.
--
--  ★ 한 번만 돌린다. 두 번 돌리면 ① 에서 오류가 난다
--    (이미 바뀐 상태이므로 오류가 나도 그냥 두면 된다).
--  ★ 이미 있는 신고 20건은 전부 게시글 신고라 target_kind 가 BOARD 로 채워진다.
--
--  table.sql · data.sql 에도 같은 내용이 들어 있으므로
--  DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
-- ════════════════════════════════════════════════════════════
USE careshare;

-- ① 게시글에만 묶여 있던 외래키와 유니크 키를 푼다
ALTER TABLE `report` DROP FOREIGN KEY `fk_report_board_no`;
ALTER TABLE `report` DROP INDEX `uq_report_board_no_member_id`;

-- ② 대상 구분 칸을 넣고, board_no 를 target_no 로 바꾼다
--    이미 있는 줄은 전부 게시글 신고라 기본값 BOARD 가 그대로 맞다
ALTER TABLE `report`
  ADD COLUMN `target_kind` VARCHAR(10) NOT NULL DEFAULT 'BOARD'
      COMMENT 'BOARD(게시글) / AGENCY(기관) / LINK(매칭 상대)' AFTER `report_no`,
  CHANGE `board_no` `target_no` INT NOT NULL
      COMMENT '신고 대상 번호. target_kind 에 따라 board_no · agency_no · link_no 를 가리킨다';

-- ③ 같은 사람이 같은 대상을 두 번 신고하지 못하게 한다
--    (세 칸이 묶인 키라 게시글 1번과 기관 1번은 서로 다른 신고로 들어간다)
ALTER TABLE `report`
  ADD UNIQUE KEY `uq_report_target` (`target_kind`, `target_no`, `member_id`);

-- ④ 시연용으로 기관 신고와 매칭 상대 신고를 몇 건 넣는다.
--    관리자 화면에서 세 가지가 다 보여야 처리 화면을 만들 수 있다.
INSERT INTO report (target_kind, target_no, member_id, reason, process_yn)
SELECT 'AGENCY', a.agency_no,
       concat('usr', lpad(mod(crc32(concat('기관신고자', a.agency_no)),300)+1, 3, '0')),
       elt(mod(crc32(concat('기관신고사유', a.agency_no)),4)+1,
           '전화를 받지 않습니다.',
           '올라온 물품과 실제 상태가 다릅니다.',
           '운영 시간이 안내와 다릅니다.',
           '예약을 해 두고 갔는데 물품이 없었습니다.'),
       if(mod(crc32(concat('기관신고처리', a.agency_no)),10) < 3, 'Y', 'N')
  FROM agency a
 WHERE a.approve_status = 'APPROVED'
   AND mod(crc32(concat('기관신고여부', a.agency_no)),100) < 30
ON DUPLICATE KEY UPDATE report.reg_date = report.reg_date;

INSERT INTO report (target_kind, target_no, member_id, reason, process_yn)
-- 신고하는 사람은 요청서를 쓴 보호자다. care_link 에는 보호자 아이디가 없고
-- request_no 를 타고 care_request 에서 가져와야 한다
SELECT 'LINK', l.link_no, cr.member_id,
       elt(mod(crc32(concat('매칭신고사유', l.link_no)),4)+1,
           '약속한 시간에 오지 않으셨습니다.',
           '연락이 되지 않습니다.',
           '대화에서 불쾌한 말을 들었습니다.',
           '처음 이야기한 조건과 다릅니다.'),
       if(mod(crc32(concat('매칭신고처리', l.link_no)),10) < 2, 'Y', 'N')
  FROM care_link l
  JOIN care_request cr ON cr.request_no = l.request_no
 WHERE l.status IN ('ACCEPTED', 'CLOSED')
   AND mod(crc32(concat('매칭신고여부', l.link_no)),100) < 6
ON DUPLICATE KEY UPDATE report.reg_date = report.reg_date;

-- ════════ 확인 ════════
SELECT '대상별 신고' AS 확인;
SELECT target_kind 대상, count(*) 신고, sum(process_yn='N') 미처리
  FROM report GROUP BY target_kind ORDER BY 2 DESC;

SELECT '대상 이름이 제대로 붙는지 (관리자 화면이 쓸 쿼리)' AS 확인;
SELECT r.report_no 번호, r.target_kind 대상, r.target_no 번호2,
       CASE r.target_kind
         WHEN 'BOARD'  THEN (SELECT b.title       FROM board  b WHERE b.board_no  = r.target_no)
         WHEN 'AGENCY' THEN (SELECT a.agency_name FROM agency a WHERE a.agency_no = r.target_no)
         WHEN 'LINK'   THEN (SELECT concat(m.name, ' 돌보미')
                               FROM care_link l JOIN member m ON m.member_id = l.caregiver_id
                              WHERE l.link_no = r.target_no)
       END AS 대상이름,
       r.member_id 신고자, r.reason 사유
  FROM report r
 WHERE r.process_yn = 'N'
 ORDER BY r.target_kind, r.report_no
 LIMIT 10;
