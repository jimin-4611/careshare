-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 화면 안내 문구 2차 : 메인 · 커뮤니티 홈 · 통합 검색 (10월 6일)
--
--  이 파일이 하는 일 : 세 화면의 처음 문구 58줄을 site_text 표에 넣는다.
--                     처음 문구는 원래 화면에 박혀 있던 글자 그대로다.
--
--  ★ add_site_text.sql 을 먼저 돌린 뒤에 돌린다 (그 파일이 site_text 표를 만든다).
--  ★ 표 구조는 바꾸지 않는다. 문구 줄만 넣는다.
--  ★ 두 번 돌려도 괜찮다. 이미 있는 문구는 넣지 않는다(INSERT IGNORE). 관리자가 고친 문구도 지켜진다.
--  ★ table.sql 에도 같은 내용이 들어 있으므로 DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
--
--  HeidiSQL 에서 돌리는 법
--    1) 서버 DB 에 접속한다
--    2) 위쪽 메뉴 "파일" → "SQL 파일 불러오기..." 로 이 파일을 연다
--    3) 키보드 F9 (또는 위쪽 파란 ▶ 실행 버튼) 를 누른다
--    4) 맨 아래 결과 칸에 문구수 82 가 나오면 끝이다 (돌봄 찾기 홈 24 + 이번 58)
-- ════════════════════════════════════════════════════════════
USE careshare;

INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('main.hero.eyebrow',       'index', '맨 위 작은 글씨',               'CARE & SHARE', 'N', 1),
('main.hero.title',         'index', '맨 위 큰 제목',                 '돌봄이 필요할 때,\n[[케어쉐어]]에서 찾아보세요.', 'Y', 2),
('main.hero.desc',          'index', '맨 위 설명',                    '돌봄이 필요한 가족을 위한 사람과 용품을\n한 곳에서 찾고, 경험을 함께 나눌 수 있어요.', 'Y', 3),
('main.go.title',           'index', '바로가기 — 제목',               '무엇을 찾고 계신가요?', 'N', 4),
('main.go.desc',            'index', '바로가기 — 설명',               '돌봄이 필요한 상황에 맞는 서비스를 바로 찾아보세요.', 'N', 5),
('main.go.care.title',      'index', '바로가기 — 돌봄 찾기 제목',     '돌봄 찾기', 'N', 6),
('main.go.care.desc',       'index', '바로가기 — 돌봄 찾기 설명',     '돌봄 요청서를 작성하거나\n조건에 맞는 돌보미를 찾아보세요.', 'Y', 7),
('main.go.share.title',     'index', '바로가기 — 용품 찾기 제목',     '용품 찾기', 'N', 8),
('main.go.share.desc',      'index', '바로가기 — 용품 찾기 설명',     '필요한 복지·돌봄 용품을 검색하고\n대여 가능한 기관을 확인해보세요.', 'Y', 9),
('main.tag.title',          'index', '상황별로 찾아보기 — 제목',      '상황별로 찾아보기', 'N', 10),
('main.tag.desc',           'index', '상황별로 찾아보기 — 설명',      '돌봄 상황 태그를 선택하면 관련 정보와 서비스를 확인할 수 있어요.', 'N', 11),
('main.tag.none',           'index', '상황별로 찾아보기 — 태그 없을 때', '아직 등록된 상황 태그가 없습니다.', 'N', 12),
('main.now.title',          'index', '찾고 있어요 — 제목',            '케어쉐어에서 찾고 있어요', 'N', 13),
('main.now.desc',           'index', '찾고 있어요 — 설명',            '돌봄과 용품, 커뮤니티에서 지금 확인할 수 있는 정보를 모았어요.', 'N', 14),
('main.care.req.title',     'index', 'CARE 칸 — 돌보미에게 맞는 요청서 제목', '나에게 맞는 요청서', 'N', 15),
('main.care.fit.title',     'index', 'CARE 칸 — 내 요청서에 맞는 돌보미 제목', '내 요청서에 맞는 돌보미', 'N', 16),
('main.care.fit.none',      'index', 'CARE 칸 — 맞는 돌보미 없을 때', '이 요청서의 조건에 맞는 돌보미를 아직 찾지 못했습니다.\n요일·시간이나 지역을 넓히면 더 많은 돌보미를 만날 수 있습니다.', 'Y', 17),
('main.care.top.title',     'index', 'CARE 칸 — 추천 돌보미 제목',    '추천 돌보미', 'N', 18),
('main.care.top.none',      'index', 'CARE 칸 — 돌보미 없을 때',      '지금 구직 중인 돌보미가 없습니다.', 'N', 19),
('main.share.title',        'index', 'SHARE 칸 — 제목',               '인기 용품', 'N', 20),
('main.share.none',         'index', 'SHARE 칸 — 용품 없을 때',       '등록된 용품이 없습니다.', 'N', 21),
('main.qna.title',          'index', 'COMMUNITY 칸 — 제목',           '미해결 질문', 'N', 22),
('main.qna.none',           'index', 'COMMUNITY 칸 — 질문 없을 때',   '답변을 기다리는 질문이 없습니다.', 'N', 23),
('main.cmu.title',          'index', '커뮤니티 안내 — 제목',          '커뮤니티에서 함께 나눠요', 'N', 24),
('main.cmu.desc',           'index', '커뮤니티 안내 — 설명',          '돌봄 경험과 정보를 나누고 필요한 서비스로 바로 이어질 수 있어요.', 'N', 25),
('main.cmu.info.title',     'index', '커뮤니티 안내 — 돌봄 정보 제목', '돌봄 정보', 'N', 26),
('main.cmu.info.desc',      'index', '커뮤니티 안내 — 돌봄 정보 설명', '돌봄을 시작하면서 궁금했던 이야기와 실제 경험을 확인해보세요.', 'N', 27),
('main.cmu.review.title',   'index', '커뮤니티 안내 — 용품 후기 제목', '용품 후기', 'N', 28),
('main.cmu.review.desc',    'index', '커뮤니티 안내 — 용품 후기 설명', '실제로 대여하고 사용한 용품에 대한 인증 후기를 확인해보세요.', 'N', 29),
('main.cmu.qna.title',      'index', '커뮤니티 안내 — 질문과 답변 제목', '질문과 답변', 'N', 30),
('main.cmu.qna.desc',       'index', '커뮤니티 안내 — 질문과 답변 설명', '궁금한 내용을 질문하고 다른 이용자의 답변을 받아보세요.', 'N', 31),
('community.home.head.title',   'community/home', '맨 위 제목',              '커뮤니티', 'N', 1),
('community.home.head.desc',    'community/home', '맨 위 설명',              '돌봄을 겪은 분들의 이야기가 모입니다. 궁금한 것을 물어보시고, 겪어 보신 것을 나눠 주세요.', 'N', 2),
('community.home.mine.title',   'community/home', '맞춤 글 — 제목',          '내 돌봄 상황에 맞춘 글', 'N', 3),
('community.home.mine.note',    'community/home', '맞춤 글 — 설명',          '마이페이지의 돌봄 프로필에서 고른 대상과 관심 태그로 골랐습니다.', 'N', 4),
('community.home.recent.title', 'community/home', '최근 글 — 제목',          '최근 글', 'N', 5),
('community.home.recent.note',  'community/home', '최근 글 — 프로필 없을 때 안내', '마이페이지에서 돌봄 대상과 관심 태그를 정하시면 상황에 맞는 글을 먼저 보여 드립니다.', 'N', 6),
('community.home.hot.title',    'community/home', '도움이 됐던 글 — 제목',   '도움이 됐던 글', 'N', 7),
('community.home.noans.title',  'community/home', '답변 기다리는 질문 — 제목', '답변을 기다리는 질문', 'N', 8),
('community.home.empty',        'community/home', '목록에 글이 없을 때',     '아직 글이 없습니다.', 'N', 9),
('community.home.write.title',  'community/home', '글쓰기 — 제목',           '글쓰기', 'N', 10),
('community.home.write.note',   'community/home', '글쓰기 — 안내',           '질문에 답해서 채택되면 신뢰 점수가 올라가고, 돌보미 추천 점수에도 반영됩니다.', 'N', 11),
('community.home.tag.title',    'community/home', '상황으로 찾기 — 제목',    '상황으로 찾기', 'N', 12),
('community.home.tag.note',     'community/home', '상황으로 찾기 — 안내',    '태그를 누르시면 같은 상황의 [[열린 요청서]]와 [[관련 복지용구]]도 함께 보실 수 있습니다.', 'N', 13),
('community.home.rank.title',   'community/home', '답변 많이 하신 분 — 제목', '이번 주 답변을 많이 하신 분', 'N', 14),
('community.home.rank.none',    'community/home', '답변 많이 하신 분 — 없을 때', '이번 주에는 아직 답변이 없습니다.', 'N', 15),
('search.head.title',  'search', '맨 위 제목',                 '통합 검색', 'N', 1),
('search.head.desc',   'search', '맨 위 설명',                 '돌봄 상황, 용품, 커뮤니티 글을 한 번에 찾습니다. 문장으로 적으셔도 상황 태그를 찾아 드립니다.', 'N', 2),
('search.guide',       'search', '검색 전 안내',               '찾고 싶은 말을 적어 주세요.\n· 용품 이름 — [[휠체어]], [[전동 침대]]\n· 돌봄 상황 — [[치매 초기]], [[퇴원 후]], 또는 [[밤에 잠을 안 주무세요]] 처럼 문장으로\n· 돌보미 — 이름으로는 찾지 않습니다. 돌보미 검색에서 대상·지역·업무로 찾아 주세요', 'Y', 3),
('search.nothing',     'search', '결과가 없을 때',             '"{q}" 에 맞는 결과가 없습니다.\n다른 말로 적어 보시거나, 짧게 줄여서 찾아 보세요. (예 : "전동 휠체어 대여" → "휠체어")\n돌보미를 찾으신다면 돌보미 검색에서 돌봄 대상·지역·가능 업무로 찾아 주세요. 돌보미는 개인 정보 보호를 위해 이름으로 찾지 않습니다.', 'Y', 4),
('search.tag.title',   'search', '상황 태그 — 제목',           '상황 태그', 'N', 5),
('search.tag.none',    'search', '상황 태그 — 없을 때',        '맞는 상황 태그가 없습니다.', 'N', 6),
('search.item.title',  'search', '용품 — 제목',                '용품', 'N', 7),
('search.item.none',   'search', '용품 — 없을 때',             '맞는 용품이 없습니다.', 'N', 8),
('search.board.title', 'search', '커뮤니티 — 제목',            '커뮤니티', 'N', 9),
('search.board.none',  'search', '커뮤니티 — 없을 때',         '맞는 글이 없습니다.', 'N', 10),
('search.cg.title',    'search', '돌보미 — 제목',              '돌보미', 'N', 11),
('search.cg.desc',     'search', '돌보미 — 안내',              '돌보미는 개인 정보 보호를 위해 이름으로 찾지 않습니다.\n돌보미 검색에서 돌봄 대상·지역·가능 업무로 찾아 주세요.', 'Y', 12);

-- 확인
SELECT count(*) 문구수 FROM site_text;
