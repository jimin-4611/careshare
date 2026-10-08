
/* =========================================================
   쉐어② - 화면 문구 DB화

   share/dashboard
   share/itemlist
   share/rentalmanage
   alarm/list
   share/qnamanage
   ========================================================= */


/* =========================================================
   1. 기관 대시보드
   ========================================================= */

INSERT IGNORE INTO site_text
(text_key, page_key, label, content, multi_yn, sort_no)
VALUES
('share.dashboard.head.desc',
 'share/dashboard',
 '맨 위 설명',
 '오늘 처리하실 일과 물품 현황입니다.',
 'N', 1),

('share.dashboard.kpi.requested',
 'share/dashboard',
 '승인 대기 신청 항목',
 '승인 기다리는 신청',
 'N', 2),

('share.dashboard.kpi.return',
 'share/dashboard',
 '오늘 반납 예정 항목',
 '오늘 반납 예정',
 'N', 3),

('share.dashboard.kpi.overdue',
 'share/dashboard',
 '연체 항목',
 '연체',
 'N', 4),

('share.dashboard.kpi.unanswered',
 'share/dashboard',
 '미답변 질문 항목',
 '답 없는 질문',
 'N', 5),

('share.dashboard.recent.title',
 'share/dashboard',
 '최근 신청 제목',
 '최근 신청',
 'N', 6),

('share.dashboard.recent.empty',
 'share/dashboard',
 '최근 신청 없음 안내',
 '최근 대여 신청이 없습니다.',
 'N', 7),

('share.dashboard.return.title',
 'share/dashboard',
 '반납 예정 제목',
 '반납 예정',
 'N', 8),

('share.dashboard.return.empty',
 'share/dashboard',
 '반납 예정 없음 안내',
 '반납 예정인 대여가 없습니다.',
 'N', 9),

('share.dashboard.item.title',
 'share/dashboard',
 '물품 현황 제목',
 '물품 현황',
 'N', 10);


/* =========================================================
   2. 보유 물품 관리
   ========================================================= */

INSERT IGNORE INTO site_text
(text_key, page_key, label, content, multi_yn, sort_no)
VALUES
('share.itemlist.head.title',
 'share/itemlist',
 '맨 위 제목',
 '보유 물품 관리',
 'N', 1),

('share.itemlist.head.desc',
 'share/itemlist',
 '맨 위 설명',
 '제품은 모델 단위, 실물은 개별 1대입니다. 대여 가능 수량은 실물 상태로 계산됩니다.',
 'N', 2),

('share.itemlist.product.title',
 'share/itemlist',
 '제품 목록 제목',
 '제품 목록',
 'N', 3),

('share.itemlist.product.desc',
 'share/itemlist',
 '제품 목록 설명',
 '행을 선택하면 아래에 그 제품의 실물 목록이 표시됩니다.',
 'N', 4),

('share.itemlist.item.title',
 'share/itemlist',
 '실물 목록 제목',
 '실물 목록',
 'N', 5),

('share.itemlist.item.desc',
 'share/itemlist',
 '실물 목록 설명',
 '대여 가능 수량은 이 목록의 상태로 자동 계산됩니다. 사진은 필수입니다.',
 'N', 6),

('share.itemlist.item.empty.title',
 'share/itemlist',
 '실물 없음 제목',
 '등록된 실물이 없습니다.',
 'N', 7),

('share.itemlist.item.empty.desc',
 'share/itemlist',
 '실물 없음 안내',
 '이 제품의 실물을 등록해 주세요.',
 'N', 8),

('share.itemlist.repair.title',
 'share/itemlist',
 '수리 완료 팝업 제목',
 '수리·소독 완료 처리',
 'N', 9),

('share.itemlist.repair.desc',
 'share/itemlist',
 '수리 완료 팝업 설명',
 '해당 실물의 수리와 소독이 모두 완료되었습니까?\n완료 처리 시 대여 가능 상태로 변경됩니다.',
 'Y', 10);


/* =========================================================
   3. 신청·반납 처리
   ========================================================= */

INSERT IGNORE INTO site_text
(text_key, page_key, label, content, multi_yn, sort_no)
VALUES
('share.rentalmanage.head.title',
 'share/rentalmanage',
 '맨 위 제목',
 '신청과 반납 처리',
 'N', 1),

('share.rentalmanage.head.desc',
 'share/rentalmanage',
 '맨 위 설명',
 '승인하실 때 빌려드릴 실물 1대를 고르십니다. 고르신 물품은 바로 대여 중으로 바뀝니다.',
 'N', 2),

('share.rentalmanage.reject.title',
 'share/rentalmanage',
 '대여 거절 팝업 제목',
 '대여 신청 거절',
 'N', 3),

('share.rentalmanage.reject.desc',
 'share/rentalmanage',
 '대여 거절 팝업 설명',
 '거절 사유를 입력해주세요.',
 'N', 4),

('share.rentalmanage.check.title',
 'share/rentalmanage',
 '반납 점검 팝업 제목',
 '반납 실물 점검',
 'N', 5),

('share.rentalmanage.check.desc',
 'share/rentalmanage',
 '반납 점검 팝업 설명',
 '반납된 실물의 상태를 확인하고 점검 결과를 입력해주세요.',
 'N', 6),

('share.rentalmanage.return.notice',
 'share/rentalmanage',
 '자동 반납 알림 안내',
 '반납일 3일 전과 당일, 그리고 연체된 날에 이용자에게 자동으로 알림이 갑니다(return_alert).\n자동 알림은 하루에 한 번, 같은 건에 대해 중복해서 보내지 않습니다.',
 'Y', 7),

('share.rentalmanage.delivery.title',
 'share/rentalmanage',
 '배송 정보 팝업 제목',
 '배송 정보',
 'N', 8),

('share.rentalmanage.delivery.desc',
 'share/rentalmanage',
 '배송 정보 팝업 설명',
 '배송 수령인과 배송지를 확인해주세요.',
 'N', 9),

('share.rentalmanage.extend.reject.title',
 'share/rentalmanage',
 '연장 거절 팝업 제목',
 '대여 연장 거절',
 'N', 10),

('share.rentalmanage.extend.reject.desc',
 'share/rentalmanage',
 '연장 거절 팝업 설명',
 '연장 신청을 거절하는 사유를 입력해주세요.',
 'N', 11),

('share.rentalmanage.applicant.title',
 'share/rentalmanage',
 '신청 정보 팝업 제목',
 '신청 정보',
 'N', 12),

('share.rentalmanage.applicant.desc',
 'share/rentalmanage',
 '신청 정보 팝업 설명',
 '실제 사용자의 정보와 요청사항을 확인해주세요.',
 'N', 13),

/* 승인 취소 모달 - 신규 추가 */

('share.rentalmanage.cancel.title',
 'share/rentalmanage',
 '대여 승인 취소 팝업 제목',
 '대여 승인 취소',
 'N', 14),

('share.rentalmanage.cancel.confirm',
 'share/rentalmanage',
 '대여 승인 취소 확인 문구',
 '승인된 대여를 취소하시겠습니까?',
 'N', 15),

('share.rentalmanage.cancel.desc',
 'share/rentalmanage',
 '대여 승인 취소 안내 문구',
 '취소하면 대여 신청이 취소 상태로 변경되고, 예약된 실물은 다시 대여 가능 상태로 돌아갑니다.',
 'N', 16);


/* =========================================================
   4. 알림 목록
   ========================================================= */

INSERT IGNORE INTO site_text
(text_key, page_key, label, content, multi_yn, sort_no)
VALUES
('alarm.list.head.title',
 'alarm/list',
 '알림 화면 제목',
 '알림',
 'N', 1),

('alarm.list.head.desc',
 'alarm/list',
 '알림 화면 설명',
 '매칭, 대여, 커뮤니티에서 온 소식을 한 곳에서 봅니다.',
 'N', 2),

('alarm.list.empty',
 'alarm/list',
 '알림 없음 안내',
 '알림이 없습니다.',
 'N', 3),

('alarm.list.return.desc',
 'alarm/list',
 '반납 알림 안내',
 '반납 알림은 반납일 3일 전, 당일, 그리고 연체된 날에 자동으로 옵니다.\n같은 건에 대해 하루에 두 번 오지 않습니다.',
 'Y', 4);


/* =========================================================
   5. 후기·질문 관리
   ========================================================= */

INSERT IGNORE INTO site_text
(text_key, page_key, label, content, multi_yn, sort_no)
VALUES
('share.qnamanage.head.title',
 'share/qnamanage',
 '후기 질문 관리 제목',
 '후기와 질문 관리',
 'N', 1),

('share.qnamanage.head.desc',
 'share/qnamanage',
 '후기 질문 관리 설명',
 '답변이 빠를수록 기관 평점이 올라갑니다.',
 'N', 2),

('share.qnamanage.review.empty',
 'share/qnamanage',
 '후기 없음 안내',
 '등록된 후기가 없습니다.',
 'N', 3),

('share.qnamanage.question.empty',
 'share/qnamanage',
 '질문 없음 안내',
 '등록된 질문이 없습니다.',
 'N', 4);
