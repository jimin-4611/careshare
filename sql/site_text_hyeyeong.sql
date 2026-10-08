-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 화면 안내 문구 (쉐어 ① 대여 신청 화면) (10월 6일)
--
--  이 파일이 하는 일 : 대여 신청(share/rentalForm.jsp)의 처음 문구 14줄을
--                     site_text 표에 넣는다. 처음 문구는 화면에 있던 글자 그대로다.
--
--  ★ add_site_text.sql 을 먼저 돌린 뒤에 돌린다 (그 파일이 site_text 표를 만든다).
--  ★ 표 구조는 바꾸지 않는다. 문구 줄만 넣는다. table.sql 은 고치지 않는다.
--  ★ 두 번 돌려도 괜찮다. 이미 있는 문구는 넣지 않는다(INSERT IGNORE).
-- ════════════════════════════════════════════════════════════
USE careshare;

INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('share.rentalform.head.title',              'share/rentalform', '맨 위 제목',                 '대여 신청', 'N', 1),
('share.rentalform.head.desc',               'share/rentalform', '맨 위 설명',                 '신청하시면 기관이 확인한 뒤 승인합니다. 승인되면 알림으로 알려 드립니다.', 'N', 2),
('share.rentalform.stock.note',              'share/rentalform', '대여 가능 수량 안내',         '신청하신다고 바로 빌려지는 것은 아닙니다. 기관이 승인하면서 실물 1대를 배정합니다. 지금 빌릴 수 있는 것은 {n}개입니다.', 'N', 3),
('share.rentalform.period.title',            'share/rentalform', '대여 기간 — 제목',            '대여 기간', 'N', 4),
('share.rentalform.period.desc',             'share/rentalform', '대여 기간 — 설명',            '기본 1개월입니다. 반납일 전에 연장하실 수 있습니다.', 'N', 5),
('share.rentalform.receive.title',           'share/rentalform', '받는 방법 — 제목',            '받는 방법', 'N', 6),
('share.rentalform.visit.recipient.title',   'share/rentalform', '기관 방문 — 받는 분 제목',    '받는 분', 'N', 7),
('share.rentalform.visit.recipient.desc',    'share/rentalform', '기관 방문 — 받는 분 설명',    '기관 방문 시 사용할 정보를 입력해 주세요.', 'N', 8),
('share.rentalform.delivery.recipient.title','share/rentalform', '배송 — 받는 분 제목',         '받는 분', 'N', 9),
('share.rentalform.delivery.recipient.desc', 'share/rentalform', '배송 — 받는 분 설명',         '회원 정보에서 가져왔습니다. 다르면 고쳐 주세요.', 'N', 10),
('share.rentalform.user.title',              'share/rentalform', '쓰실 분과 상황 — 제목',       '쓰실 분과 상황', 'N', 11),
('share.rentalform.user.desc',               'share/rentalform', '쓰실 분과 상황 — 설명',       '기관에 전달할 내용이 있다면 입력해주세요.', 'N', 12),
('share.rentalform.payment.note',            'share/rentalform', '보증금·결제 안내',             '보증금은 물품 반환 시 돌려드립니다. 결제는 기관에서 직접 합니다.', 'N', 13),
('share.rentalform.foot',                    'share/rentalform', '하단 안내',                   '신청하시면 기관에 알림이 갑니다. 승인 전에는 취소하실 수 있습니다.', 'N', 14);

-- ==========================================
-- share/agencyDetail.jsp
-- page_key: share/agencydetail
-- ==========================================
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('share.agencydetail.head.title',   'share/agencydetail', '화면 제목',       '기관 상세', 'N', 1),
('share.agencydetail.head.desc',    'share/agencydetail', '화면 설명',       '이 기관이 빌려드리는 물품과 이용 방법을 확인하세요.', 'N', 2),
('share.agencydetail.guide.title',  'share/agencydetail', '이용 안내 제목', '이용 안내', 'N', 3),
('share.agencydetail.guide.method', 'share/agencydetail', '대여 방법 안내', '신청 후 기관에서 승인하면 기관을 방문해 받아갑니다', 'N', 4),
('share.agencydetail.guide.period', 'share/agencydetail', '대여 기간 안내', '기본 1개월, 최대 6개월까지 연장할 수 있습니다', 'N', 5),
('share.agencydetail.guide.deposit','share/agencydetail', '보증금 안내',     '품목에 따라 다릅니다. 반납하시면 돌려드립니다', 'N', 6),
('share.agencydetail.guide.delivery','share/agencydetail','배송 안내',       '해운대구, 수영구 안에서는 배송해 드립니다 (실비)', 'N', 7),
('share.agencydetail.guide.overdue','share/agencydetail', '연체 안내',       '반납일이 지나면 알림이 가고, 계속 늦어지면 이용이 제한됩니다', 'N', 8),
('share.agencydetail.intro.title',   'share/agencydetail', '기관 소개 제목', '기관 소개', 'N', 9),
('share.agencydetail.products.title','share/agencydetail','물품 목록 제목', '빌릴 수 있는 물품', 'N', 10),
('share.agencydetail.products.empty','share/agencydetail','물품 없음 안내', '등록된 물품이 없습니다.', 'N', 11),
('share.agencydetail.qna.title',     'share/agencydetail', '질문과 답변 제목','질문과 답변', 'N', 12),
('share.agencydetail.qna.empty',     'share/agencydetail', '질문 없음 안내', '아직 등록된 질문이 없습니다.', 'N', 13),
('share.agencydetail.review.title',  'share/agencydetail', '이용 후기 제목', '이용 후기', 'N', 14),
('share.agencydetail.review.empty',  'share/agencydetail', '후기 없음 안내', '아직 등록된 후기가 없습니다.', 'N', 15);


-- ==========================================
-- share/search.jsp
-- page_key: share/search
-- ==========================================
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('share.search.head.title',          'share/search', '화면 제목',           '물품 검색 결과', 'N', 1),
('share.search.head.desc.available', 'share/search', '대여 가능 검색 설명', '대여 가능한 실물을 보유한 기관만 표시됩니다.', 'N', 2),
('share.search.head.desc.all',       'share/search', '전체 물품 검색 설명', '물품을 보유한 기관을 표시합니다.', 'N', 3),
('share.search.head.region.note',   'share/search', '활동 지역 안내',     '활동 지역이 기본 조건으로 적용돼요.', 'N', 4),
('share.search.filter.title',       'share/search', '검색 조건 제목',     '검색 조건', 'N', 5),
('share.search.notice.grade',       'share/search', '등급 보유 안내',     '장기요양등급 보유로 등록되어 있어 [[급여 적용 기관]]을 먼저 보여드리고 있어요.', 'N', 6),
('share.search.notice.benefit',     'share/search', '급여 적용 안내',     '장기요양 급여 적용 물품을 보유한 기관만 보여드리고 있어요.', 'N', 7),
('share.search.notice.available',   'share/search', '대여 가능 안내',     '지금 대여 가능한 실물을 보유한 기관을 보여드리고 있어요.', 'N', 8),
('share.search.notice.all',         'share/search', '전체 기관 안내',     '현재 선택한 조건에 맞는 전체 기관을 보여드리고 있어요.', 'N', 9),
('share.search.empty',              'share/search', '검색 결과 없음 제목','조건에 맞는 기관이 없어요.', 'N', 10),
('share.search.empty.desc',         'share/search', '검색 결과 없음 안내','지역을 부산 전체로 넓히거나 대여 조건을 풀어보세요.', 'N', 11);


-- ==========================================
-- share/agencyJoin.jsp
-- page_key: share/agencyjoin
-- ==========================================

INSERT IGNORE INTO `site_text`
(`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`)
VALUES
('share.agencyjoin.head.title', 'share/agencyjoin', '맨 위 제목', '기관 가입 신청', 'N', 1),
('share.agencyjoin.head.desc', 'share/agencyjoin', '맨 위 설명', '기관 정보를 확인한 뒤 관리자 승인을 받으면 물품을 등록할 수 있습니다.', 'N', 2),
('share.agencyjoin.notice.default', 'share/agencyjoin', '기본 안내 문구', '기관 유형을 선택하면 유형별 확인 항목을 안내합니다.', 'N', 3),
('share.agencyjoin.info.title', 'share/agencyjoin', '기관 정보 제목', '기관 정보', 'N', 4),
('share.agencyjoin.select.hint', 'share/agencyjoin', '사전 등록 기관 안내', '가입하지 않은 사전 등록 기관만 표시됩니다.', 'N', 5),
('share.agencyjoin.branch.hint', 'share/agencyjoin', '기관 정보 일치 안내', '기관 코드·기관명·기본 주소가 사전 등록 정보와 모두 일치해야 합니다.', 'N', 6),
('share.agencyjoin.contact.title', 'share/agencyjoin', '연락처 제목', '연락처', 'N', 7),
('share.agencyjoin.address.title', 'share/agencyjoin', '기관 주소 제목', '기관 주소', 'N', 8),
('share.agencyjoin.address.desc', 'share/agencyjoin', '주소 등록 안내', '부산광역시 안의 주소만 등록할 수 있습니다.', 'N', 9),
('share.agencyjoin.hours.title', 'share/agencyjoin', '운영 시간 제목', '운영 시간', 'N', 10),
('share.agencyjoin.hours.desc', 'share/agencyjoin', '운영 시간 안내', '운영 요일을 하나 이상 선택하고 여는 시각과 닫는 시각을 입력하세요.', 'N', 11),
('share.agencyjoin.cert.title', 'share/agencyjoin', '사업자등록증 제목', '사업자등록증', 'N', 12),
('share.agencyjoin.cert.desc', 'share/agencyjoin', '사업자등록증 안내', '일반 렌탈 업체 신청 시 필수이며 관리자만 확인합니다.', 'N', 13),
('share.agencyjoin.intro.title', 'share/agencyjoin', '기관 소개 제목', '기관 소개', 'N', 14),
('share.agencyjoin.foot', 'share/agencyjoin', '하단 승인 안내', '등록 뒤 관리자 승인을 기다립니다.', 'N', 15);
('share.agencyjoin.cert.file.hint', 'share/agencyjoin', '첨부파일 안내', 'PDF 파일, 5MB 이하','N', 14)


SELECT COUNT(*) AS 문구수
FROM site_text
WHERE page_key = 'share/agencyjoin';

-- community/read.jsp 안내 문구

INSERT IGNORE INTO `site_text`
(`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`)
VALUES
('community.read.head.title', 'community/read', '페이지 제목', '게시글 상세', 'N', 1),
('community.read.board.title', 'community/read', '게시글 영역 제목', '게시글', 'N', 2),
('community.read.hidden.notice', 'community/read', '비공개 게시글 안내', '관리자에 의해 비공개 처리된 글입니다', 'N', 3),
('community.read.comment.title', 'community/read', '댓글 영역 제목', '댓글', 'N', 4),
('community.read.comment.login.before', 'community/read', '댓글 로그인 안내 앞부분', '댓글을 작성하려면', 'N', 5),
('community.read.comment.login.after', 'community/read', '댓글 로그인 안내 뒷부분', '해 주세요.', 'N', 6),
('community.read.answer.title', 'community/read', '답변 영역 제목', '답변', 'N', 7),
('community.read.answer.login', 'community/read', '답변 로그인 안내', '답변을 작성하려면 로그인해 주세요.', 'N', 8),
('community.read.info.title', 'community/read', '게시글 정보 제목', '게시글 정보', 'N', 9);

SELECT text_key, content
FROM site_text
WHERE page_key = 'community/read'
ORDER BY sort_no;

