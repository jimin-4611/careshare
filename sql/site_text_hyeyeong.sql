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

-- 확인용 : 이번 화면 문구 수
SELECT count(*) AS 문구수
FROM site_text
WHERE page_key = 'share/rentalform';
