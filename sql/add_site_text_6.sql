-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 화면 안내 문구 6차 (10월 8일)   담당 : 케어 ① (팀장)
--
--  이 파일이 하는 일 : 10월 7일에 table.sql 로 합친 뒤 팀원 문구 파일에 새로 생긴 28줄을 넣는다.
--     쉐어 ① 기관 가입 신청(share/agencyjoin) 16 · 게시글 보기(community/read) 9
--     쉐어 ② 기관 신청 관리 — 대여 승인 취소 팝업(share/rentalmanage) 3
--  ★ 표 구조는 바꾸지 않는다. 문구 줄만 넣는다. table.sql 에도 같은 줄이 들어 있다.
--  ★ 두 번 돌려도 괜찮다. 이미 있는 문구는 넣지 않는다(INSERT IGNORE).
--    팀원 파일을 먼저 돌려서 이미 들어간 줄은 그대로 둔다.
-- ════════════════════════════════════════════════════════════
USE careshare;

INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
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
('share.agencyjoin.foot', 'share/agencyjoin', '하단 승인 안내', '등록 뒤 관리자 승인을 기다립니다.', 'N', 15),
('share.agencyjoin.cert.file.hint', 'share/agencyjoin', '첨부파일 안내', 'PDF 파일, 5MB 이하', 'N', 16),
('community.read.head.title', 'community/read', '페이지 제목', '게시글 상세', 'N', 1),
('community.read.board.title', 'community/read', '게시글 영역 제목', '게시글', 'N', 2),
('community.read.hidden.notice', 'community/read', '비공개 게시글 안내', '관리자에 의해 비공개 처리된 글입니다', 'N', 3),
('community.read.comment.title', 'community/read', '댓글 영역 제목', '댓글', 'N', 4),
('community.read.comment.login.before', 'community/read', '댓글 로그인 안내 앞부분', '댓글을 작성하려면', 'N', 5),
('community.read.comment.login.after', 'community/read', '댓글 로그인 안내 뒷부분', '해 주세요.', 'N', 6),
('community.read.answer.title', 'community/read', '답변 영역 제목', '답변', 'N', 7),
('community.read.answer.login', 'community/read', '답변 로그인 안내', '답변을 작성하려면 로그인해 주세요.', 'N', 8),
('community.read.info.title', 'community/read', '게시글 정보 제목', '게시글 정보', 'N', 9),
('share.rentalmanage.cancel.title', 'share/rentalmanage', '대여 승인 취소 팝업 제목', '대여 승인 취소', 'N', 14),
('share.rentalmanage.cancel.confirm', 'share/rentalmanage', '대여 승인 취소 확인 문구', '승인된 대여를 취소하시겠습니까?', 'N', 15),
('share.rentalmanage.cancel.desc', 'share/rentalmanage', '대여 승인 취소 안내 문구', '취소하면 대여 신청이 취소 상태로 변경되고, 예약된 실물은 다시 대여 가능 상태로 돌아갑니다.', 'N', 16);

SELECT page_key, COUNT(*) AS 문구수 FROM site_text
WHERE page_key IN ('share/agencyjoin', 'community/read', 'share/rentalmanage') GROUP BY page_key;
