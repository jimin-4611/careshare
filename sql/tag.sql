-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 태그 기준 데이터
--
--  ★ 이것은 시연 데이터가 아니다. 서비스가 돌아가려면 반드시 있어야 하는 값이다.
--    태그가 없으면 메인 화면의 상황 태그, 요청서의 자동 제안, 커뮤니티의
--    태그 검색이 전부 빈 채로 나온다.
--
--  실행 순서 :  table.sql  →  tag.sql  →  (마지막에) data.sql
--
--  keywords 는 상황 설명에서 태그를 골라 줄 때 쓰는 단어 목록이다 (MAT-02).
--  쉼표로 구분하고 쉼표 뒤에 공백을 넣지 않는다.
--  관리자 화면(ADM-06)에서 고칠 수 있으므로 자바에 박아 두지 않는다.
-- ════════════════════════════════════════════════════════════

USE careshare;

-- 이미 들어 있는 태그는 지우지 않고 덮어쓴다.
-- 요청서·돌보미 경험·게시글이 태그를 외래키로 붙들고 있어서 DELETE 가 막힌다.
-- 그래서 아래 INSERT 는 전부 ON DUPLICATE KEY UPDATE 로 적었다.
-- 여러 번 돌려도 탈이 없다.
--
-- 'AS new' 를 쓴 이유 : 예전에는 VALUES(컬럼) 으로 적었으나 MySQL 8.0.20 부터
-- 없어질 예정이라는 경고가 뜬다. 별칭을 붙이는 새 문법으로 적었다.

-- ════════ 상황 태그 — 어르신 ════════
INSERT INTO tag (tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no) VALUES
('S01', '치매 초기',      'SITUATION', 'SENIOR', '치매,기억력,건망증,깜빡',                      'Y', 11),
('S02', '거동 불편',      'SITUATION', 'SENIOR', '거동,걷기 힘,부축,지팡이,보행',                'Y', 12),
('S03', '퇴원 후 회복기', 'SITUATION', 'SENIOR', '퇴원,수술 후,수술후,회복기,재활',              'Y', 13),
('S04', '욕창 관리',      'SITUATION', 'SENIOR', '욕창,체위 변경,체위변경,누워',                 'Y', 14),
('S05', '와상 상태',      'SITUATION', 'SENIOR', '와상,누워만,거동 못',                          'Y', 15),
('S06', '식사 보조 필요', 'SITUATION', 'SENIOR', '식사 보조,밥을 못,삼키기,연하',                'Y', 16),
('S07', '투약 관리',      'SITUATION', 'SENIOR', '약을 챙,투약,복약,약 시간',                    'Y', 17),
('S08', '병원 동행',      'SITUATION', 'SENIOR', '병원 동행,진료,통원',                          'Y', 18)
AS new
ON DUPLICATE KEY UPDATE
  tag_name = new.tag_name, tag_kind = new.tag_kind,
  target_type = new.target_type, keywords = new.keywords,
  use_yn = new.use_yn, sort_no = new.sort_no;

-- ════════ 상황 태그 — 장애인 ════════
INSERT INTO tag (tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no) VALUES
('S11', '이동 지원',      'SITUATION', 'DISABLED', '외출,이동 지원,휠체어,이동이 어',            'Y', 21),
('S12', '의사소통 보조',  'SITUATION', 'DISABLED', '의사소통,수어,언어 지원,말이 어',            'Y', 22),
('S13', '일상생활 보조',  'SITUATION', 'DISABLED', '일상생활,혼자 하기 어려,씻기,옷 입',         'Y', 23),
('S14', '활동 보조',      'SITUATION', 'DISABLED', '활동 보조,여가,사회 활동',                   'Y', 24)
AS new
ON DUPLICATE KEY UPDATE
  tag_name = new.tag_name, tag_kind = new.tag_kind,
  target_type = new.target_type, keywords = new.keywords,
  use_yn = new.use_yn, sort_no = new.sort_no;

-- ════════ 상황 태그 — 아이 ════════
INSERT INTO tag (tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no) VALUES
('S21', '신생아',        'SITUATION', 'INFANT', '신생아,태어난 지,갓 태어,백일',                 'Y', 31),
('S22', '수유기',        'SITUATION', 'INFANT', '수유,모유,분유,젖병',                           'Y', 32),
('S23', '이유식 시작',   'SITUATION', 'INFANT', '이유식,밥을 시작',                              'Y', 33),
('S24', '등하원 도움',   'SITUATION', 'INFANT', '등원,하원,어린이집,유치원',                     'Y', 34)
AS new
ON DUPLICATE KEY UPDATE
  tag_name = new.tag_name, tag_kind = new.tag_kind,
  target_type = new.target_type, keywords = new.keywords,
  use_yn = new.use_yn, sort_no = new.sort_no;

-- ════════ 상황 태그 — 대상을 가리지 않는 것 ════════
--   target_type 이 NULL 이면 어느 대상을 골라도 함께 나온다.
INSERT INTO tag (tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no) VALUES
('S91', '야간 돌봄',     'SITUATION', NULL, '야간,밤에,밤 시간,새벽',                            'Y', 91),
('S92', '주말 돌봄',     'SITUATION', NULL, '주말,토요일,일요일',                                'Y', 92),
('S93', '응급 상황 대비','SITUATION', NULL, '응급,갑자기,위급',                                  'Y', 93)
AS new
ON DUPLICATE KEY UPDATE
  tag_name = new.tag_name, tag_kind = new.tag_kind,
  target_type = new.target_type, keywords = new.keywords,
  use_yn = new.use_yn, sort_no = new.sort_no;

-- ════════ 물품 태그 ════════
--   쉐어 영역에서 물품을 묶는 데 쓴다. 상황 태그와 달리 자동 제안을 하지 않으므로
--   keywords 가 비어 있다.
INSERT INTO tag (tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no) VALUES
('I01', '이동 보조',   'ITEM', NULL, NULL, 'Y', 101),
('I02', '배변 관련',   'ITEM', NULL, NULL, 'Y', 102),
('I03', '목욕 관련',   'ITEM', NULL, NULL, 'Y', 103),
('I04', '침대 · 침구', 'ITEM', NULL, NULL, 'Y', 104),
('I05', '보행 보조',   'ITEM', NULL, NULL, 'Y', 105),
('I06', '자세 유지',   'ITEM', NULL, NULL, 'Y', 106),
-- 영유아 용품 (설계서 1.4 — 유축기 · 젖병소독기 · 카시트 · 아기 욕조 · 아기 체중계)
('I07', '수유 · 이유', 'ITEM', NULL, NULL, 'Y', 107),
('I08', '아기 이동',   'ITEM', NULL, NULL, 'Y', 108),
('I09', '아기 위생',   'ITEM', NULL, NULL, 'Y', 109),
-- 장애인 보조기기 (설계서 1.4). 이동식 경사로는 기존 '이동 보조' 에 넣는다
('I10', '의사소통 · 학습 보조', 'ITEM', NULL, NULL, 'Y', 110)
AS new
ON DUPLICATE KEY UPDATE
  tag_name = new.tag_name, tag_kind = new.tag_kind,
  target_type = new.target_type, keywords = new.keywords,
  use_yn = new.use_yn, sort_no = new.sort_no;

-- ════════ 확인 ════════
SELECT tag_kind 종류, count(*) 개수 FROM tag GROUP BY 1;
SELECT target_type 대상, count(*) 개수 FROM tag WHERE tag_kind = 'SITUATION' GROUP BY 1;
