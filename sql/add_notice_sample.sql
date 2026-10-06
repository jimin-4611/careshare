-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 커뮤니티 공지 시연 글 2개 (10월 6일)
--
--  관리자(admin)가 쓴 공지 두 개를 넣는다. 공지 = board.status 'PINNED' (표 구조는 바뀌지 않는다).
--  게시글 목록 맨 위에 고정되고, 목록 위쪽 "공지" 버튼으로 모아 볼 수 있다.
--
--  ★ 두 번 돌려도 괜찮다. 같은 제목의 공지가 이미 있으면 넣지 않는다.
--  ★ admin 계정이 있어야 한다 (data.sql 이 만든다).
--
--  HeidiSQL 에서 돌리는 법 : 서버 DB(careshare)에 접속 → 파일 불러오기 → F9
-- ════════════════════════════════════════════════════════════
USE careshare;

INSERT INTO `board` (`member_id`, `category`, `title`, `content`, `status`, `hit`, `reg_date`)
SELECT 'admin', 'INFO', '커뮤니티 이용 안내 및 운영 원칙',
       '케어쉐어 커뮤니티는 돌봄을 겪은 분들이 서로 돕는 공간입니다.\n\n1. 서로를 존중하는 말로 적어 주세요.\n2. 이름·연락처·주소 같은 개인정보는 적지 마세요.\n3. 광고나 홍보 글은 신고로 숨겨질 수 있습니다.\n\n궁금한 점은 질문 분류에 남겨 주세요.',
       'PINNED', 0, now()
FROM DUAL
WHERE EXISTS (SELECT 1 FROM member WHERE member_id = 'admin')
  AND NOT EXISTS (SELECT 1 FROM board WHERE member_id = 'admin' AND title = '커뮤니티 이용 안내 및 운영 원칙');

INSERT INTO `board` (`member_id`, `category`, `title`, `content`, `status`, `hit`, `reg_date`)
SELECT 'admin', 'INFO', '개인정보 보호를 위한 글쓰기 안내',
       '글이나 사진에 다른 사람의 얼굴, 이름, 전화번호, 상세 주소가 나오지 않게 해 주세요.\n매칭이 확정되기 전에는 연락처를 주고받을 수 없습니다.\n\n개인정보가 들어 있는 글은 신고로 숨겨질 수 있습니다.',
       'PINNED', 0, date_sub(now(), interval 4 day)
FROM DUAL
WHERE EXISTS (SELECT 1 FROM member WHERE member_id = 'admin')
  AND NOT EXISTS (SELECT 1 FROM board WHERE member_id = 'admin' AND title = '개인정보 보호를 위한 글쓰기 안내');

SELECT board_no, title, status, reg_date FROM board WHERE status = 'PINNED' ORDER BY reg_date DESC;
