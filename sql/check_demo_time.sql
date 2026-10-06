-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 시연 데이터 시간 순서 점검 (읽기만 한다. 아무것도 바꾸지 않는다)
--
--  HeidiSQL 에서 전체 실행(F9) 후 결과 표 하나를 그대로 캡처해 주시면 됩니다.
--  건수가 0 이 아닌 줄이 고칠 곳입니다.
-- ════════════════════════════════════════════════════════════
USE careshare;

select '00 지금 시각' 항목, now() 건수
union all
select '01 회원가입 전에 쓴 글' 항목, count(*) 건수 from board b join member m on m.member_id=b.member_id where b.reg_date < m.reg_date
union all select '02 회원가입 전 답변', count(*) from answer a join member m on m.member_id=a.member_id where a.reg_date < m.reg_date
union all select '03 회원가입 전 댓글', count(*) from comment c join member m on m.member_id=c.member_id where c.reg_date < m.reg_date
union all select '04 회원가입 전 요청서', count(*) from care_request r join member m on m.member_id=r.member_id where r.reg_date < m.reg_date
union all select '05 회원가입 전 대여신청', count(*) from rental r join member m on m.member_id=r.member_id where r.reg_date < m.reg_date
union all select '06 회원가입 전 메시지', count(*) from chat_message c join member m on m.member_id=c.sender_id where c.reg_date < m.reg_date
union all select '07 회원가입 전 신고', count(*) from report c join member m on m.member_id=c.member_id where c.reg_date < m.reg_date
union all select '08 회원가입 전 도움됐어요', count(*) from helpful c join member m on m.member_id=c.member_id where c.reg_date < m.reg_date
union all select '09 돌보미등록 < 회원가입', count(*) from caregiver c join member m on m.member_id=c.member_id where c.reg_date < m.reg_date
union all select '10 기관등록 < 회원가입', count(*) from agency c join member m on m.member_id=c.member_id where c.reg_date < m.reg_date
union all select '11 공고 < 돌보미등록', count(*) from job_post j join caregiver c on c.member_id=j.member_id where j.reg_date < c.reg_date
union all select '12 제품 < 기관등록', count(*) from product p join agency a on a.agency_no=p.agency_no where p.reg_date < a.reg_date
union all select '13 실물 < 제품', count(*) from item i join product p on p.product_no=i.product_no where i.reg_date < p.reg_date
union all select '14 답변 < 질문글', count(*) from answer a join board b on b.board_no=a.board_no where a.reg_date < b.reg_date
union all select '15 글댓글 < 글', count(*) from comment c join board b on c.target_kind='BOARD' and b.board_no=c.target_no where c.reg_date < b.reg_date
union all select '16 답변댓글 < 답변', count(*) from comment c join answer a on c.target_kind='ANSWER' and a.answer_no=c.target_no where c.reg_date < a.reg_date
union all select '17 글도움 < 글', count(*) from helpful h join board b on h.target_kind='BOARD' and b.board_no=h.target_no where h.reg_date < b.reg_date
union all select '18 답변도움 < 답변', count(*) from helpful h join answer a on h.target_kind='ANSWER' and a.answer_no=h.target_no where h.reg_date < a.reg_date
union all select '19 신고 < 대상글', count(*) from report r join board b on r.target_kind='BOARD' and b.board_no=r.target_no where r.reg_date < b.reg_date
union all select '20 신고 < 대상기관', count(*) from report r join agency b on r.target_kind='AGENCY' and b.agency_no=r.target_no where r.reg_date < b.reg_date
union all select '21 신고 < 대상연결', count(*) from report r join care_link b on r.target_kind='LINK' and b.link_no=r.target_no where r.reg_date < b.reg_date
union all select '22 처리 < 신고', count(*) from report where process_date < reg_date
union all select '23 연결 < 요청서', count(*) from care_link l join care_request r on r.request_no=l.request_no where l.reg_date < r.reg_date
union all select '24 제안 < 연결', count(*) from care_link where offer_date < reg_date
union all select '25 응답 < 제안', count(*) from care_link where reply_date < offer_date
union all select '26 메시지 < 연결', count(*) from chat_message c join care_link l on l.link_no=c.link_no where c.reg_date < l.reg_date
union all select '27 메시지 번호순≠시각순', count(*) from chat_message a join chat_message b on a.link_no=b.link_no and b.msg_no>a.msg_no and b.reg_date<a.reg_date
union all select '28 매칭 < 요청서', count(*) from care_request where matched_date < reg_date
union all select '29 완료 < 매칭', count(*) from care_request where done_date < matched_date
union all select '30 후기 < 완료', count(*) from care_request where review_date < done_date
union all select '31 완료 < 종료일', count(*) from care_request where done_date < end_date
union all select '32 시작일 < 요청서등록일', count(*) from care_request where start_date < date(reg_date)
union all select '33 종료일 < 시작일', count(*) from care_request where end_date < start_date
union all select '34 대여신청 < 제품', count(*) from rental r join product p on p.product_no=r.product_no where r.reg_date < p.reg_date
union all select '35 대여시작 < 신청', count(*) from rental where start_date < date(reg_date)
union all select '36 수령 < 신청', count(*) from rental where rent_date < reg_date
union all select '37 반납 < 수령', count(*) from rental where return_date < rent_date
union all select '38 반납예정 < 시작', count(*) from rental where due_date < start_date
union all select '39 방문 < 신청', count(*) from rental where visit_datetime < reg_date
union all select '40 반납알림 < 제품', count(*) from return_alert r join product p on p.product_no=r.product_no where r.reg_date < p.reg_date
union all select '41 첨부 < 글', count(*) from upload_file u join board b on u.use_kind='BOARD' and b.board_no=u.target_no where u.reg_date < b.reg_date
union all select '42 미래 글', count(*) from board where reg_date > now()
union all select '43 미래 답변', count(*) from answer where reg_date > now()
union all select '44 미래 댓글', count(*) from comment where reg_date > now()
union all select '45 미래 메시지', count(*) from chat_message where reg_date > now()
union all select '46 미래 신고', count(*) from report where reg_date > now()
union all select '47 미래 대여신청', count(*) from rental where reg_date > now()
union all select '48 미래 요청서등록', count(*) from care_request where reg_date > now()
union all select '49 미래 회원가입', count(*) from member where reg_date > now()
union all select '50 미래 알림', count(*) from alarm where reg_date > now()
union all select '51 후기글 < 반납', count(*) from board b join rental r on r.rental_no=b.rental_no where b.reg_date < r.return_date
union all select '53 연결 매칭일≠수락일', count(*) from care_link l join care_request r on r.request_no=l.request_no where l.status='ACCEPTED' and abs(timestampdiff(minute,l.reply_date,r.matched_date))>1
union all select '55 첫메시지가 연결 시작 쪽이 아님', count(*) from care_link l join care_request r on r.request_no=l.request_no join chat_message c on c.msg_no=(select min(msg_no) from chat_message where link_no=l.link_no) where c.sender_id != if(l.started_by='USER', r.member_id, l.caregiver_id)
union all select '56 같은 대화 같은 문장 반복', count(*) from (select link_no, content from chat_message group by 1,2 having count(*)>1) x;
