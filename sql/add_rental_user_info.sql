-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 대여 신청에 "쓰실 분 연세 · 몸무게" 를 저장할 칸을 넣는다 (10월 6일)
--
--  화면 12(대여 신청, rentalForm.jsp)는 연세와 몸무게를 이미 받고 있는데
--  rental 표에 받을 칸이 없어서 그대로 버려지고 있었다.
--    user_age     실제 사용자 연세        — 비워 둘 수 있다
--    user_weight  실제 사용자 몸무게(kg)  — 비워 둘 수 있다
--  휠체어 크기나 침대 하중처럼 기관이 물품을 고를 때 본다.
--
--  ★ 한 번만 돌린다. 두 번 돌리면 Duplicate column name 으로 멈춘다
--    (이미 바뀐 상태라는 뜻이므로 그냥 두면 된다).
--  ★ 이미 있는 신청은 두 칸이 비어 있는 채로 남는다. 다른 값은 바뀌지 않는다.
--  ★ table.sql 에도 같은 내용이 들어 있으므로 DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
--
--  HeidiSQL 에서 돌리는 법
--    1) 서버 DB 에 접속한다
--    2) 위쪽 메뉴 "파일" → "SQL 파일 불러오기..." 로 이 파일을 연다
--    3) 키보드 F9 (또는 위쪽 파란 ▶ 실행 버튼) 를 누른다
--    4) 맨 아래 결과 칸에 user_age 와 user_weight 두 줄이 나오면 끝이다
-- ════════════════════════════════════════════════════════════
USE careshare;

ALTER TABLE `rental`
  ADD COLUMN `user_age`    INT NULL
      COMMENT '실제 사용자 연세. 안 적으면 비어 있다 (10월 6일 추가 — 기관이 물품 크기·하중을 고를 때 본다)' AFTER `user_phone`,
  ADD COLUMN `user_weight` INT NULL
      COMMENT '실제 사용자 몸무게(kg). 안 적으면 비어 있다 (10월 6일 추가)' AFTER `user_age`;

-- 확인
SELECT column_name 칸, column_type 형식
  FROM information_schema.columns
 WHERE table_schema = DATABASE() AND table_name = 'rental'
   AND column_name IN ('user_age', 'user_weight');
