-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 요청서에 "확정 뒤 취소한 사람" 칸을 넣는다 (10월 8일)
--
--  확정된 돌봄을 취소하면 취소한 사람만 신뢰 등급이 내려가야 하는데,
--  요청서 표에 누가 취소했는지 적는 칸이 없어서 MatchMgr.updateMatchGrade 가
--  "그 회원이 낀 취소 건수" 를 세고 있었다. 그래서 취소를 당한 쪽도 등급이 떨어졌다.
--
--    canceled_by  확정 뒤 취소(MATCHED → CANCELED)를 한 회원의 아이디
--                 보호자가 쓴 요청서를 취소하는 일(RECRUIT → CANCELED)에는 적지 않는다(NULL)
--
--  ★ 한 번만 돌린다. 두 번 돌리면 Duplicate column name 으로 멈춘다 (이미 바뀐 상태라는 뜻이므로 그냥 두면 된다).
--  ★ 이미 취소된 옛 건은 누가 취소했는지 알 수 없어 NULL 로 남는다.
--    등급을 셀 때 NULL 은 예전처럼 양쪽 모두의 취소로 센다 (새로 취소되는 건부터 정확해진다).
--
--  table.sql 에도 같은 내용이 들어 있으므로 DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
--
--  HeidiSQL 에서 돌리는 법 : 서버 DB(careshare)에 접속 → 파일 불러오기 → F9
-- ════════════════════════════════════════════════════════════
USE careshare;

ALTER TABLE `care_request`
  ADD COLUMN `canceled_by` VARCHAR(20) NULL
      COMMENT '확정 뒤 취소한 회원. 옛 취소 건은 NULL (MAT-11, TRS-02)'  AFTER `cancel_reason`;

SELECT count(*) AS 취소된_건수, sum(canceled_by IS NULL) AS 취소한_사람_모름
FROM care_request WHERE status = 'CANCELED' AND matched_date IS NOT NULL;
