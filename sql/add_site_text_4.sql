-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 화면 안내 문구 4차 (로그인 · 회원가입, 10월 7일)
--
--  이 파일이 하는 일 : 로그인 · 회원가입 화면의 처음 문구 23줄을 site_text 표에 넣는다.
--    member/login 4줄 · member/join 19줄. 처음 문구는 화면에 있던 글자 그대로다.
--  ★ 두 화면은 관리자가 메뉴로 들어갈 수 없어서, 관리자 화면 "문구 수정" 탭에서 고친다.
--
--  ★ add_site_text.sql 을 먼저 돌린 뒤에 돌린다 (그 파일이 site_text 표를 만든다).
--  ★ 표 구조는 바꾸지 않는다. 문구 줄만 넣는다.
--  ★ 두 번 돌려도 괜찮다. 이미 있는 문구는 넣지 않는다(INSERT IGNORE).
--  ★ table.sql 에도 같은 줄이 들어 있으므로 DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
--
--  HeidiSQL 에서 돌리는 법
--    1) 서버 DB 에 접속한다
--    2) 위쪽 메뉴 "파일" → "SQL 파일 불러오기..." 로 이 파일을 연다
--    3) 키보드 F9 (또는 위쪽 파란 ▶ 실행 버튼) 를 누른다
--    4) 맨 아래 결과 칸에 member/join 19 · member/login 4 이 나오면 끝이다
-- ════════════════════════════════════════════════════════════
USE careshare;

INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('member.login.title', 'member/login', '제목', '로그인', 'N', 1),
('member.login.desc', 'member/login', '제목 아래 인사', '케어쉐어에 오신 것을 환영합니다.', 'N', 2),
('member.login.joined', 'member/login', '가입을 마치고 왔을 때 안내', '가입이 끝났습니다. 로그인해 주세요.', 'N', 3),
('member.login.join.ask', 'member/login', '회원가입 링크 앞 문구', '아직 회원이 아니신가요?', 'N', 4),
('member.join.head.title', 'member/join', '맨 위 제목', '회원가입', 'N', 1),
('member.join.head.desc', 'member/join', '맨 위 설명', '가입 유형에 따라 쓰실 수 있는 기능이 달라집니다.', 'N', 2),
('member.join.type.title', 'member/join', '가입 유형 — 제목', '어떤 분이신가요?', 'N', 3),
('member.join.type.desc', 'member/join', '가입 유형 — 설명', '가입 후에는 바꿀 수 없습니다. 기관은 관리자 승인 뒤에 쓰실 수 있습니다.', 'N', 4),
('member.join.type.user', 'member/join', '가입 유형 — 보호자 설명', '돌봄이 필요한\n가족이 있어요', 'Y', 5),
('member.join.type.caregiver', 'member/join', '가입 유형 — 돌보미 설명', '돌봄 일을\n하고 싶어요', 'Y', 6),
('member.join.type.agency', 'member/join', '가입 유형 — 기관 설명', '복지용구를\n빌려드려요', 'Y', 7),
('member.join.account.title', 'member/join', '계정 정보 — 제목', '계정 정보', 'N', 8),
('member.join.contact.title', 'member/join', '연락처와 주소 — 제목', '연락처와 주소', 'N', 9),
('member.join.addr.note', 'member/join', '연락처와 주소 — 주소 아래 안내', '부산광역시 안의 주소만 가입할 수 있습니다.', 'N', 10),
('member.join.target.title', 'member/join', '보호자 — 돌봄이 필요한 분 제목', '돌봄이 필요한 분', 'N', 11),
('member.join.target.desc', 'member/join', '보호자 — 돌봄이 필요한 분 설명', '여러 분을 고를 수 있습니다. 지금 고르지 않으셔도 마이페이지에서 정하실 수 있습니다.', 'N', 12),
('member.join.cg.title', 'member/join', '돌보미 — 제목', '돌보미 프로필', 'N', 13),
('member.join.cg.desc', 'member/join', '돌보미 — 설명', '가입을 마치면 바로 돌보미 등록 화면으로 넘어갑니다.', 'N', 14),
('member.join.cg.note', 'member/join', '돌보미 — 다음 화면 안내', '가능한 요일과 시각, 할 수 있는 일, 활동 지역, 자격증을 그 화면에서 받습니다. 등록을 마치셔야 보호자에게 추천됩니다.', 'N', 15),
('member.join.agency.title', 'member/join', '기관 — 제목', '기관 정보', 'N', 16),
('member.join.agency.desc', 'member/join', '기관 — 설명', '가입을 마치면 기관 등록 화면으로 넘어갑니다. 관리자 승인 뒤에 물품을 올리실 수 있습니다.', 'N', 17),
('member.join.agency.note', 'member/join', '기관 — 다음 화면 안내', '사업자등록번호, 기관 주소, 운영 시간, 사업자등록증 사본을 그 화면에서 받습니다.', 'N', 18),
('member.join.agree', 'member/join', '약관 동의 문구', '이용약관과 개인정보 처리방침에 동의합니다. 매칭이 확정되기 전에는 실명과 연락처가 상대방에게 보이지 않습니다.', 'N', 19);

-- 확인
SELECT page_key 화면, count(*) 문구수
  FROM site_text
 WHERE page_key IN ('member/login', 'member/join')
 GROUP BY page_key
 ORDER BY 1;
