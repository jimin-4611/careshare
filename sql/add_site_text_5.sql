-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 화면 안내 문구 5차 (회원가입, 10월 7일)
--
--  이 파일이 하는 일 : 회원가입 화면에 생긴 장기요양등급 칸의 문구 3줄을 넣고,
--                     "돌봄이 필요한 분" 설명을 바꾼다 (보호자는 이제 한 분 이상 골라야 한다).
--    · 설명은 관리자가 아직 고치지 않은 경우(처음 문구 그대로)에만 바꾼다.
--
--  ★ add_site_text_4.sql 을 돌린 뒤에 돌린다.
--  ★ 표 구조는 바꾸지 않는다. 문구 줄만 넣고 고친다.
--  ★ 두 번 돌려도 괜찮다.
--  ★ table.sql 에도 같은 내용이 들어 있으므로 DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
-- ════════════════════════════════════════════════════════════
USE careshare;

INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('member.join.grade.title', 'member/join', '보호자 — 장기요양등급 제목', '장기요양등급 (선택)', 'N', 20),
('member.join.grade.check', 'member/join', '보호자 — 장기요양등급 고르는 칸 문구', '장기요양등급을 받았고, 이 정보를 저장하는 데 동의합니다.', 'N', 21),
('member.join.grade.note', 'member/join', '보호자 — 장기요양등급 안내', '고르시면 용품을 찾으실 때 급여가 적용되는 기관을 먼저 보여 드립니다. 고르지 않으면 저장하지 않으며, 가입 뒤 마이페이지에서 바꾸실 수 있습니다.', 'N', 22);

UPDATE site_text
   SET content = '한 분 이상 골라 주세요. 여러 분을 고를 수 있고, 가입 뒤 마이페이지에서 바꾸실 수 있습니다.'
 WHERE text_key = 'member.join.target.desc'
   AND content = '여러 분을 고를 수 있습니다. 지금 고르지 않으셔도 마이페이지에서 정하실 수 있습니다.';

-- 확인 : member/join 22 가 나오면 끝이다
SELECT page_key 화면, count(*) 문구수
  FROM site_text
 WHERE page_key = 'member/join'
 GROUP BY page_key;
