-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 화면 안내 문구 표(site_text)를 서버 DB 에 추가한다 (10월 6일)
--
--  강사님 지시 : 바뀔 수 있는 글자는 JSP 에 박아 두지 않고 DB 에 둔다.
--               관리자는 DB 나 JSP 를 고치지 않고 화면에서 직접 고친다.
--  이 파일이 하는 일
--    ① site_text 표를 만든다
--    ② 돌봄 찾기 홈(care/home.jsp)의 처음 문구 24줄을 넣는다 — 원래 화면 글자 그대로
--
--  ★ 기존 표는 하나도 건드리지 않는다. table.sql 전체를 다시 돌리지 말고 이 파일만 돌린다.
--  ★ 두 번 돌려도 괜찮다. 표가 이미 있으면 만들지 않고(IF NOT EXISTS),
--    이미 있는 문구는 넣지 않는다(INSERT IGNORE). 관리자가 고친 문구도 지켜진다.
--  ★ table.sql 에도 같은 내용이 들어 있으므로 DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
--
--  HeidiSQL 에서 돌리는 법
--    1) 서버 DB 에 접속한다
--    2) 위쪽 메뉴 "파일" → "SQL 파일 불러오기..." 로 이 파일을 연다
--    3) 키보드 F9 (또는 위쪽 파란 ▶ 실행 버튼) 를 누른다
--    4) 맨 아래 결과 칸에 문구수 24 가 나오면 끝이다
-- ════════════════════════════════════════════════════════════
USE careshare;

-- ① 표 만들기
CREATE TABLE IF NOT EXISTS `site_text` (
  `text_key` VARCHAR(50) NOT NULL  COMMENT '문구 이름. 예 care.home.need.title — JSP 에는 이 이름만 적는다',
  `page_key` VARCHAR(30) NOT NULL  COMMENT '문구가 나오는 화면. 예 care/home',
  `label` VARCHAR(50) NOT NULL  COMMENT '관리자가 고칠 때 보이는 설명',
  `content` VARCHAR(500) NOT NULL  COMMENT '화면에 나오는 문구. 여러 줄은 줄바꿈으로 나눈다. {n} 자리에는 숫자가 들어간다',
  `multi_yn` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '여러 줄 문구인지 Y/N. Y 면 고칠 때 여러 줄 칸이 뜬다',
  `sort_no` INT NOT NULL DEFAULT 0  COMMENT '같은 화면 안에서의 순서',
  `upd_id` VARCHAR(20) NULL  COMMENT '마지막으로 고친 관리자 아이디. 처음 넣은 문구는 비어 있다',
  `upd_date` DATETIME NULL  COMMENT '마지막으로 고친 일시',
  PRIMARY KEY (`text_key`),
  KEY `idx_site_text_page` (`page_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='화면 안내 문구 (관리자가 화면에서 고친다)';

-- ② 처음 문구
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('care.home.head.title',       'care/home', '맨 위 제목',                    '돌봄 찾기', 'N', 1),
('care.home.head.desc',        'care/home', '맨 위 설명',                    '돌봄이 필요한 분과 돌봄을 하실 분이 서로 찾습니다. 부산광역시 안에서만 연결됩니다.', 'N', 2),
('care.home.need.title',       'care/home', '돌봄이 필요합니다 — 제목',      '돌봄이 필요합니다', 'N', 3),
('care.home.need.desc',        'care/home', '돌봄이 필요합니다 — 설명',      '어떤 도움이 필요한지 적어 두시면, 조건이 맞는 돌보미를 점수 순으로 찾아 드립니다.', 'N', 4),
('care.home.need.steps',       'care/home', '돌봄이 필요합니다 — 단계 안내', '요청서에 대상, 필요한 도움, 요일과 시각, 지역을 적습니다\n맞는 돌보미가 점수와 이유와 함께 나옵니다\n최대 5명까지 문의해 보고, 한 명과 확정합니다', 'Y', 5),
('care.home.job.title',        'care/home', '돌봄 일을 찾습니다 — 제목',     '돌봄 일을 찾습니다', 'N', 6),
('care.home.job.desc',         'care/home', '돌봄 일을 찾습니다 — 설명',     '가능한 조건을 공고로 올려 두시면, 보호자가 먼저 찾아옵니다. 열려 있는 요청서를 직접 보실 수도 있습니다.', 'N', 7),
('care.home.job.steps',        'care/home', '돌봄 일을 찾습니다 — 단계 안내', '돌보미 등록으로 가능한 조건을 적습니다\n구직 공고를 올리면 검색에 나옵니다\n열려 있는 요청서를 보고 먼저 제안할 수 있습니다', 'Y', 8),
('care.home.job.open',         'care/home', '돌봄 일을 찾습니다 — 열린 요청서 수', '지금 먼저 제안할 수 있는 요청서가 {n}건 열려 있습니다.', 'N', 9),
('care.home.job.onlycgv',      'care/home', '돌봄 일을 찾습니다 — 보호자에게 보이는 안내', '돌보미 활동은 돌보미 회원만 하실 수 있습니다.', 'N', 10),
('care.home.mine.title',       'care/home', '내 요청서 — 제목',              '내 요청서', 'N', 11),
('care.home.mine.guest.title', 'care/home', '내 요청서 — 로그인 전 안내',    '로그인하시면 내 요청서를 여기에서 보실 수 있습니다', 'N', 12),
('care.home.mine.guest.desc',  'care/home', '내 요청서 — 로그인 전 설명',    '요청서를 쓰시면 조건이 맞는 돌보미를 점수 순으로 찾아 드립니다.', 'N', 13),
('care.home.mine.cgv.title',   'care/home', '내 요청서 — 돌보미가 요청서 없을 때', '아직 쓰신 요청서가 없습니다', 'N', 14),
('care.home.mine.cgv.desc',    'care/home', '내 요청서 — 돌보미가 요청서 없을 때 설명', '지금 열려 있는 요청서가 {n}건 있습니다. 직접 보시고 먼저 제안하실 수 있습니다.\n돌봄이 필요하시면 돌보미 회원도 요청서를 쓰실 수 있습니다.', 'Y', 15),
('care.home.mine.empty.title', 'care/home', '내 요청서 — 요청서 없을 때',    '아직 진행 중인 요청서가 없습니다', 'N', 16),
('care.home.mine.empty.desc',  'care/home', '내 요청서 — 요청서 없을 때 설명', '요청서를 쓰시면 조건이 맞는 돌보미를 점수와 이유와 함께 찾아 드립니다.', 'N', 17),
('care.home.cg.title',         'care/home', '돌보미 찾아보기 — 제목',        '돌보미 찾아보기', 'N', 18),
('care.home.cg.none',          'care/home', '돌보미 찾아보기 — 돌보미 없을 때', '아직 활동 중인 돌보미가 없습니다', 'N', 19),
('care.home.fit.title',        'care/home', '맞춤 돌보미 — 제목',            '내 돌봄 프로필에 맞는 돌보미', 'N', 20),
('care.home.fit.none.title',   'care/home', '맞춤 돌보미 — 없을 때',         '지금 조건에 맞게 구직 중인 돌보미가 없습니다', 'N', 21),
('care.home.fit.none.desc',    'care/home', '맞춤 돌보미 — 없을 때 설명',    '마이페이지에서 돌봄 대상과 활동 지역을 정하시거나, 요청서를 쓰시면 일정까지 맞춰 찾아 드립니다.', 'N', 22),
('care.home.tag.title',        'care/home', '상황으로 찾아보기 — 제목',      '상황으로 찾아보기', 'N', 23),
('care.home.tag.none',         'care/home', '상황으로 찾아보기 — 요청서 없을 때', '지금은 모집 중인 요청서가 없습니다.', 'N', 24);

-- 확인
SELECT count(*) 문구수 FROM site_text;
