-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 지금까지 돌린 SQL 파일 점검 (10월 8일, 10월 12일 고침)   담당 : 케어 ① (팀장)
--
--  읽기만 한다. 표를 만들거나 고치거나 지우지 않는다. 몇 번 돌려도 괜찮다.
--
--  하는 일 : 서버 DB 가 지금 table.sql 과 같은 모양인지, 그리고 sql 폴더의 파일들이
--           해 놓았어야 할 일이 DB 에 남아 있는지 하나씩 본다. 결과는 표 하나로 나온다.
--    · 결과 칸이 'OK' 면 된 것이다.
--    · '확인 필요' 줄은 '실제' 칸에 빠진 것이 적혀 있다. '관련 파일' 을 돌리면 대부분 해결된다.
--    · '참고' 줄은 화면에서 생긴 자료 때문에 다를 수 있는 것이라 바로 문제는 아니다.
--
--  기준 : table.sql (표 27개 · 칸 281개 · 유일 키 5개 · 외래키 38개 · 화면 문구 500줄),
--         10월 12일 : add_canceled_by.sql 의 칸(care_request.canceled_by)과 fix_answer_wording.sql 의 문구 확인을 더했다.
--         tag.sql (태그 29개), zipcode.sql (14758줄), 그 밖의 add_ · change_ · fix_ 파일
--  fix_demo_data.sql 의 시간 순서는 check_demo_time.sql 이 더 자세히 본다 (여기서는 대표 항목만).
--
--  HeidiSQL 에서 돌리는 법 : 서버 DB 에 접속 → 파일 → SQL 파일 불러오기 → F9
--  MySQL 8.0 이상에서 돌아간다 (WITH 문을 쓴다).
-- ════════════════════════════════════════════════════════════
USE careshare;
SET SESSION group_concat_max_len = 20000;

WITH
-- table.sql 의 표와 칸
exp_col (tbl, col, dtype, len, src) AS (
  SELECT 'agency', 'agency_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'agency', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'agency', 'agency_name', 'varchar', 100, 'table.sql'
  UNION ALL SELECT 'agency', 'agency_type', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'agency', 'agency_code', 'varchar', 30, 'table.sql'
  UNION ALL SELECT 'agency', 'biz_no', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'agency', 'zipcode', 'char', 5, 'table.sql'
  UNION ALL SELECT 'agency', 'addr1', 'varchar', 100, 'table.sql'
  UNION ALL SELECT 'agency', 'addr2', 'varchar', 100, 'table.sql'
  UNION ALL SELECT 'agency', 'gu', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'agency', 'phone', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'agency', 'open_time', 'varchar', 100, 'table.sql'
  UNION ALL SELECT 'agency', 'intro', 'text', 65535, 'table.sql'
  UNION ALL SELECT 'agency', 'approve_status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'agency', 'reject_reason', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'agency', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'alarm', 'alarm_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'alarm', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'alarm', 'alarm_kind', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'alarm', 'content', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'alarm', 'link_url', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'alarm', 'read_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'alarm', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'answer', 'answer_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'answer', 'board_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'answer', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'answer', 'content', 'text', 65535, 'table.sql'
  UNION ALL SELECT 'answer', 'ref_board_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'answer', 'pick_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'answer', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'board', 'board_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'board', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'board', 'category', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'board', 'title', 'varchar', 100, 'table.sql'
  UNION ALL SELECT 'board', 'content', 'text', 65535, 'table.sql'
  UNION ALL SELECT 'board', 'gu', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'board', 'rental_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'board', 'satisfaction', 'tinyint', 0, 'table.sql'
  UNION ALL SELECT 'board', 'agency_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'board', 'status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'board', 'hit', 'int', 0, 'table.sql'
  UNION ALL SELECT 'board', 'pick_answer_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'board', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'board_category', 'category', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'board_category', 'cat_name', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'board_category', 'cat_desc', 'varchar', 100, 'table.sql'
  UNION ALL SELECT 'board_category', 'use_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'board_category', 'sort_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'board_tag', 'board_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'board_tag', 'tag_code', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'care_link', 'link_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'care_link', 'request_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'care_link', 'caregiver_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'care_link', 'started_by', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'care_link', 'status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'care_link', 'offer_start', 'date', 0, 'table.sql'
  UNION ALL SELECT 'care_link', 'offer_end', 'date', 0, 'table.sql'
  UNION ALL SELECT 'care_link', 'offer_pay', 'int', 0, 'table.sql'
  UNION ALL SELECT 'care_link', 'offer_msg', 'varchar', 500, 'table.sql'
  UNION ALL SELECT 'care_link', 'offer_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'care_link', 'reply_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'care_link', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'request_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'care_request', 'target_type', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'care_request', 'target_etc', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'care_request', 'age_range', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'care_request', 'target_gender', 'char', 1, 'table.sql'
  UNION ALL SELECT 'care_request', 'mobility', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'care_request', 'mobility_etc', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'care_request', 'gu', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'care_request', 'dong', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'care_request', 'care_type', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'care_request', 'care_type_etc', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'care_request', 'start_date', 'date', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'end_date', 'date', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'day_bit', 'char', 7, 'table.sql'
  UNION ALL SELECT 'care_request', 'start_time', 'time', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'end_time', 'time', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'pay', 'int', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'pay_nego', 'char', 1, 'table.sql'
  UNION ALL SELECT 'care_request', 'pref_gender', 'char', 1, 'table.sql'
  UNION ALL SELECT 'care_request', 'pref_cert', 'varchar', 30, 'table.sql'
  UNION ALL SELECT 'care_request', 'etc_condition', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'care_request', 'situation', 'text', 65535, 'table.sql'
  UNION ALL SELECT 'care_request', 'offer_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'care_request', 'status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'care_request', 'caregiver_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'care_request', 'matched_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'done_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'cancel_reason', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'care_request', 'canceled_by', 'varchar', 20, 'add_canceled_by.sql'
  UNION ALL SELECT 'care_request', 'rating', 'tinyint', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'review', 'text', 65535, 'table.sql'
  UNION ALL SELECT 'care_request', 'review_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'care_request', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'caregiver', 'gender', 'char', 1, 'table.sql'
  UNION ALL SELECT 'caregiver', 'age_range', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'caregiver', 'career_year', 'int', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'career_text', 'varchar', 500, 'table.sql'
  UNION ALL SELECT 'caregiver', 'intro', 'text', 65535, 'table.sql'
  UNION ALL SELECT 'caregiver', 'day_bit', 'char', 7, 'table.sql'
  UNION ALL SELECT 'caregiver', 'start_time', 'time', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'end_time', 'time', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'pay', 'int', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'pay_nego', 'char', 1, 'table.sql'
  UNION ALL SELECT 'caregiver', 'approve_status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'caregiver', 'reject_reason', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'caregiver', 'active_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'caregiver', 'avg_rating', 'decimal', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'review_count', 'int', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'match_done_count', 'int', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'response_rate', 'int', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'answer_pick_count', 'int', 0, 'table.sql'
  UNION ALL SELECT 'caregiver', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'caregiver_option', 'option_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'caregiver_option', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'caregiver_option', 'kind', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'caregiver_option', 'code_value', 'varchar', 30, 'table.sql'
  UNION ALL SELECT 'caregiver_option', 'tag_code', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'caregiver_option', 'etc_text', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'caregiver_option', 'exp_count', 'int', 0, 'table.sql'
  UNION ALL SELECT 'chat_message', 'msg_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'chat_message', 'link_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'chat_message', 'sender_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'chat_message', 'content', 'varchar', 1000, 'table.sql'
  UNION ALL SELECT 'chat_message', 'read_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'chat_message', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'comment', 'comment_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'comment', 'target_kind', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'comment', 'target_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'comment', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'comment', 'content', 'varchar', 500, 'table.sql'
  UNION ALL SELECT 'comment', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'helpful', 'target_kind', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'helpful', 'target_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'helpful', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'helpful', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'item', 'item_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'item', 'product_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'item', 'mgmt_no', 'varchar', 30, 'table.sql'
  UNION ALL SELECT 'item', 'grade', 'char', 1, 'table.sql'
  UNION ALL SELECT 'item', 'status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'item', 'last_clean_date', 'date', 0, 'table.sql'
  UNION ALL SELECT 'item', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'job_post', 'post_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'job_post', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'job_post', 'start_date', 'date', 0, 'table.sql'
  UNION ALL SELECT 'job_post', 'end_date', 'date', 0, 'table.sql'
  UNION ALL SELECT 'job_post', 'day_bit', 'char', 7, 'table.sql'
  UNION ALL SELECT 'job_post', 'start_time', 'time', 0, 'table.sql'
  UNION ALL SELECT 'job_post', 'end_time', 'time', 0, 'table.sql'
  UNION ALL SELECT 'job_post', 'care_type', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'job_post', 'care_type_etc', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'job_post', 'pay', 'int', 0, 'table.sql'
  UNION ALL SELECT 'job_post', 'pay_nego', 'char', 1, 'table.sql'
  UNION ALL SELECT 'job_post', 'intro', 'text', 65535, 'table.sql'
  UNION ALL SELECT 'job_post', 'status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'job_post', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'member', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'member', 'passwd', 'char', 64, 'table.sql'
  UNION ALL SELECT 'member', 'member_type', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'member', 'name', 'varchar', 30, 'table.sql'
  UNION ALL SELECT 'member', 'phone', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'member', 'email', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'member', 'zipcode', 'char', 5, 'table.sql'
  UNION ALL SELECT 'member', 'addr1', 'varchar', 100, 'table.sql'
  UNION ALL SELECT 'member', 'addr2', 'varchar', 100, 'table.sql'
  UNION ALL SELECT 'member', 'gu', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'member', 'care_grade_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'member', 'rent_grade', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'member', 'match_grade', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'member', 'status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'member', 'profile_img', 'varchar', 255, 'table.sql'
  UNION ALL SELECT 'member', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'member_option', 'option_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'member_option', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'member_option', 'kind', 'varchar', 15, 'table.sql'
  UNION ALL SELECT 'member_option', 'code_value', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'member_option', 'tag_code', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'member_option', 'etc_text', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'member_option', 'alarm_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'product', 'product_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'product', 'agency_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'product', 'category', 'varchar', 20, 'add_target_product.sql'
  UNION ALL SELECT 'product', 'target_type', 'varchar', 10, 'add_target_product.sql'
  UNION ALL SELECT 'product', 'item_name', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'product', 'maker', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'product', 'model_name', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'product', 'spec', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'product', 'rent_fee', 'int', 0, 'table.sql'
  UNION ALL SELECT 'product', 'max_days', 'int', 0, 'table.sql'
  UNION ALL SELECT 'product', 'benefit_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'product', 'avg_satisfaction', 'decimal', 0, 'table.sql'
  UNION ALL SELECT 'product', 'rental_count', 'int', 0, 'table.sql'
  UNION ALL SELECT 'product', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'recommend', 'rec_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'recommend', 'direction', 'varchar', 15, 'table.sql'
  UNION ALL SELECT 'recommend', 'request_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'recommend', 'post_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'recommend', 'caregiver_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'recommend', 'score', 'int', 0, 'table.sql'
  UNION ALL SELECT 'recommend', 'reason', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'recommend', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'rental_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'product_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'item_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'rental', 'start_date', 'date', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'period_days', 'int', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'due_date', 'date', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'ext_days', 'int', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'ext_status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'rental', 'ext_reject_reason', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'rental', 'get_type', 'varchar', 10, 'add_rental_recv.sql'
  UNION ALL SELECT 'rental', 'visit_datetime', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'recv_name', 'varchar', 30, 'add_rental_recv.sql'
  UNION ALL SELECT 'rental', 'recv_phone', 'varchar', 20, 'add_rental_recv.sql'
  UNION ALL SELECT 'rental', 'recv_addr', 'varchar', 200, 'add_rental_recv.sql'
  UNION ALL SELECT 'rental', 'user_name', 'varchar', 30, 'table.sql'
  UNION ALL SELECT 'rental', 'user_relation', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'rental', 'user_phone', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'rental', 'user_age', 'int', 0, 'add_rental_user_info.sql'
  UNION ALL SELECT 'rental', 'user_weight', 'int', 0, 'add_rental_user_info.sql'
  UNION ALL SELECT 'rental', 'grade_agree_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'rental', 'request_memo', 'varchar', 300, 'table.sql'
  UNION ALL SELECT 'rental', 'status', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'rental', 'reject_reason', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'rental', 'rent_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'return_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'rental', 'check_result', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'rental', 'check_memo', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'rental', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'report', 'report_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'report', 'target_kind', 'varchar', 10, 'change_report_target.sql'
  UNION ALL SELECT 'report', 'target_no', 'int', 0, 'change_report_target.sql'
  UNION ALL SELECT 'report', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'report', 'reason', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'report', 'process_result', 'varchar', 10, 'change_report_process.sql'
  UNION ALL SELECT 'report', 'process_date', 'datetime', 0, 'change_report_process.sql'
  UNION ALL SELECT 'report', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'request_option', 'option_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'request_option', 'request_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'request_option', 'kind', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'request_option', 'code_value', 'varchar', 30, 'table.sql'
  UNION ALL SELECT 'request_option', 'tag_code', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'request_option', 'etc_text', 'varchar', 50, 'table.sql'
  UNION ALL SELECT 'return_alert', 'alert_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'return_alert', 'product_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'return_alert', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'return_alert', 'done_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'return_alert', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'site_text', 'text_key', 'varchar', 50, 'add_site_text.sql'
  UNION ALL SELECT 'site_text', 'page_key', 'varchar', 30, 'add_site_text.sql'
  UNION ALL SELECT 'site_text', 'label', 'varchar', 50, 'add_site_text.sql'
  UNION ALL SELECT 'site_text', 'content', 'varchar', 500, 'add_site_text.sql'
  UNION ALL SELECT 'site_text', 'multi_yn', 'char', 1, 'add_site_text.sql'
  UNION ALL SELECT 'site_text', 'sort_no', 'int', 0, 'add_site_text.sql'
  UNION ALL SELECT 'site_text', 'upd_id', 'varchar', 20, 'add_site_text.sql'
  UNION ALL SELECT 'site_text', 'upd_date', 'datetime', 0, 'add_site_text.sql'
  UNION ALL SELECT 'tag', 'tag_code', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'tag', 'tag_name', 'varchar', 30, 'table.sql'
  UNION ALL SELECT 'tag', 'tag_kind', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'tag', 'target_type', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'tag', 'keywords', 'varchar', 500, 'table.sql'
  UNION ALL SELECT 'tag', 'use_yn', 'char', 1, 'table.sql'
  UNION ALL SELECT 'tag', 'sort_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'upload_file', 'file_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'upload_file', 'use_kind', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'upload_file', 'target_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'upload_file', 'member_id', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'upload_file', 'origin_name', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'upload_file', 'saved_name', 'varchar', 200, 'table.sql'
  UNION ALL SELECT 'upload_file', 'file_size', 'int', 0, 'table.sql'
  UNION ALL SELECT 'upload_file', 'reg_date', 'datetime', 0, 'table.sql'
  UNION ALL SELECT 'zipcode', 'zip_no', 'int', 0, 'table.sql'
  UNION ALL SELECT 'zipcode', 'zipcode', 'char', 5, 'table.sql'
  UNION ALL SELECT 'zipcode', 'area1', 'varchar', 10, 'table.sql'
  UNION ALL SELECT 'zipcode', 'area2', 'varchar', 20, 'table.sql'
  UNION ALL SELECT 'zipcode', 'area3', 'varchar', 40, 'table.sql'
),
db_col AS (
  SELECT CONVERT(table_name USING utf8mb4) COLLATE utf8mb4_general_ci  tbl,
         CONVERT(column_name USING utf8mb4) COLLATE utf8mb4_general_ci tbl_col,
         CONVERT(data_type USING utf8mb4) COLLATE utf8mb4_general_ci   dtype,
         ifnull(character_maximum_length, 0) len,
         CONVERT(column_type USING utf8mb4) COLLATE utf8mb4_general_ci ctype
    FROM information_schema.columns WHERE table_schema = DATABASE()
),
-- table.sql 의 유일 키 (칸 묶음)
exp_uk (tbl, cols) AS (
  SELECT 'agency', 'member_id'
  UNION ALL SELECT 'board', 'rental_no'
  UNION ALL SELECT 'care_link', 'request_no,caregiver_id'
  UNION ALL SELECT 'report', 'target_kind,target_no,member_id'
  UNION ALL SELECT 'return_alert', 'product_no,member_id'
),
db_uk AS (
  SELECT CONVERT(table_name USING utf8mb4) COLLATE utf8mb4_general_ci tbl,
         CONVERT(group_concat(column_name ORDER BY seq_in_index) USING utf8mb4) COLLATE utf8mb4_general_ci cols
    FROM information_schema.statistics
   WHERE table_schema = DATABASE() AND non_unique = 0 AND index_name <> 'PRIMARY'
   GROUP BY table_name, index_name
),
-- table.sql 의 외래키 (표 · 칸 → 가리키는 표)
exp_fk (tbl, col, ref) AS (
  SELECT 'agency', 'member_id', 'member'
  UNION ALL SELECT 'alarm', 'member_id', 'member'
  UNION ALL SELECT 'answer', 'board_no', 'board'
  UNION ALL SELECT 'answer', 'member_id', 'member'
  UNION ALL SELECT 'board', 'agency_no', 'agency'
  UNION ALL SELECT 'board', 'category', 'board_category'
  UNION ALL SELECT 'board', 'member_id', 'member'
  UNION ALL SELECT 'board', 'rental_no', 'rental'
  UNION ALL SELECT 'board_tag', 'board_no', 'board'
  UNION ALL SELECT 'board_tag', 'tag_code', 'tag'
  UNION ALL SELECT 'care_link', 'caregiver_id', 'caregiver'
  UNION ALL SELECT 'care_link', 'request_no', 'care_request'
  UNION ALL SELECT 'care_request', 'caregiver_id', 'caregiver'
  UNION ALL SELECT 'care_request', 'member_id', 'member'
  UNION ALL SELECT 'caregiver', 'member_id', 'member'
  UNION ALL SELECT 'caregiver_option', 'member_id', 'caregiver'
  UNION ALL SELECT 'caregiver_option', 'tag_code', 'tag'
  UNION ALL SELECT 'chat_message', 'link_no', 'care_link'
  UNION ALL SELECT 'chat_message', 'sender_id', 'member'
  UNION ALL SELECT 'comment', 'member_id', 'member'
  UNION ALL SELECT 'helpful', 'member_id', 'member'
  UNION ALL SELECT 'item', 'product_no', 'product'
  UNION ALL SELECT 'job_post', 'member_id', 'caregiver'
  UNION ALL SELECT 'member_option', 'member_id', 'member'
  UNION ALL SELECT 'member_option', 'tag_code', 'tag'
  UNION ALL SELECT 'product', 'agency_no', 'agency'
  UNION ALL SELECT 'recommend', 'caregiver_id', 'caregiver'
  UNION ALL SELECT 'recommend', 'post_no', 'job_post'
  UNION ALL SELECT 'recommend', 'request_no', 'care_request'
  UNION ALL SELECT 'rental', 'item_no', 'item'
  UNION ALL SELECT 'rental', 'member_id', 'member'
  UNION ALL SELECT 'rental', 'product_no', 'product'
  UNION ALL SELECT 'report', 'member_id', 'member'
  UNION ALL SELECT 'request_option', 'request_no', 'care_request'
  UNION ALL SELECT 'request_option', 'tag_code', 'tag'
  UNION ALL SELECT 'return_alert', 'member_id', 'member'
  UNION ALL SELECT 'return_alert', 'product_no', 'product'
  UNION ALL SELECT 'upload_file', 'member_id', 'member'
),
db_fk AS (
  SELECT CONVERT(table_name USING utf8mb4) COLLATE utf8mb4_general_ci tbl,
         CONVERT(column_name USING utf8mb4) COLLATE utf8mb4_general_ci col,
         CONVERT(referenced_table_name USING utf8mb4) COLLATE utf8mb4_general_ci ref
    FROM information_schema.key_column_usage
   WHERE table_schema = DATABASE() AND referenced_table_name IS NOT NULL
),
-- 화면 문구 500줄과 그 줄을 넣는 파일
exp_text (text_key, src) AS (
  SELECT 'care.home.head.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.head.desc', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.need.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.need.desc', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.need.steps', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.job.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.job.desc', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.job.steps', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.job.open', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.job.onlycgv', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.mine.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.mine.guest.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.mine.guest.desc', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.mine.cgv.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.mine.cgv.desc', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.mine.empty.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.mine.empty.desc', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.cg.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.cg.none', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.fit.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.fit.none.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.fit.none.desc', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.tag.title', 'add_site_text.sql'
  UNION ALL SELECT 'care.home.tag.none', 'add_site_text.sql'
  UNION ALL SELECT 'main.hero.eyebrow', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.hero.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.hero.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.go.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.go.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.go.care.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.go.care.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.go.share.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.go.share.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.tag.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.tag.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.tag.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.now.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.now.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.care.req.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.care.fit.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.care.fit.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.care.top.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.care.top.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.share.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.share.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.qna.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.qna.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.cmu.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.cmu.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.cmu.info.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.cmu.info.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.cmu.review.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.cmu.review.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.cmu.qna.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'main.cmu.qna.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.head.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.head.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.mine.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.mine.note', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.recent.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.recent.note', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.hot.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.noans.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.empty', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.write.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.write.note', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.tag.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.tag.note', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.rank.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'community.home.rank.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.head.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.head.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.guide', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.nothing', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.tag.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.tag.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.item.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.item.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.board.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.board.none', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.cg.title', 'add_site_text_2.sql'
  UNION ALL SELECT 'search.cg.desc', 'add_site_text_2.sql'
  UNION ALL SELECT 'care.requestform.head.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.head.title.edit', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.head.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.head.desc.edit', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.target.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.help.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.schedule.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.cond.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.situation.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.offer.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.help.sub', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.help.hint', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.situation.sub', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.suggest.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.suggest.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.manual.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.manual.hint', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.offer.label', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.offer.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.1', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.1.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.2', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.2.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.3', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.3.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.4', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.4.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.5', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.flow.5.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.summary.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.requestform.notice', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.crumb', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.head.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.head.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.limit.max', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.limit.now', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.limit.full', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.none.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.none.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.none.tips', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.req.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.sit.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.sit.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.sit.none.tag', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.sit.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.bars.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.bars.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'care.recommend.bars.note', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.head.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.head.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.info.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.info.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.info.zip.note', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.info.grade.note', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.pw.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.leave.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.leave.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.profile.target.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.profile.target.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.profile.gu.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.profile.gu.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.profile.tag.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.profile.tag.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.profile.alarm.label', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.trust.rent.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.trust.match.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.trust.note', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.rental.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.review.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.alert.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.alert.none.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.answer.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.comment.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.reply.recent', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.post.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.match.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.match.none.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'mypage.request.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'member.zipcode.title', 'add_site_text_3.sql'
  UNION ALL SELECT 'member.zipcode.desc', 'add_site_text_3.sql'
  UNION ALL SELECT 'member.zipcode.before', 'add_site_text_3.sql'
  UNION ALL SELECT 'member.zipcode.none', 'add_site_text_3.sql'
  UNION ALL SELECT 'member.login.title', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.login.desc', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.login.joined', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.login.join.ask', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.head.title', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.head.desc', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.type.title', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.type.desc', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.type.user', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.type.caregiver', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.type.agency', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.account.title', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.contact.title', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.addr.note', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.target.title', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.target.desc', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.cg.title', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.cg.desc', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.cg.note', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.agency.title', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.agency.desc', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.agency.note', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.agree', 'add_site_text_4.sql'
  UNION ALL SELECT 'member.join.grade.title', 'add_site_text_5.sql'
  UNION ALL SELECT 'member.join.grade.check', 'add_site_text_5.sql'
  UNION ALL SELECT 'member.join.grade.note', 'add_site_text_5.sql'
  UNION ALL SELECT 'care.requestlist.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestlist.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestlist.count', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestlist.empty.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestlist.empty.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverlist.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverlist.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverlist.filter.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverlist.count', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverlist.empty.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverlist.empty.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.cond.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.exp.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.exp.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.exp.none', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.cert.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.cert.none', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.career.none', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.cert.note', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.intro.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.intro.none', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.review.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.review.none', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.why.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.act.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.act.noreq', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.act.self', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.act.closed', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.act.note', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregiverprofile.job.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.record.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.state.pending', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.state.rejected', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.state.rejectfix', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.state.active', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.state.rest', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.askclose', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.post.empty.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.post.empty.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.review.empty.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.review.empty.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.link.empty.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.link.empty.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.wait.empty.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.wait.empty.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.done.empty.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.caregivermypage.done.empty.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.head.title.edit', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.mine.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.mine.none', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.open.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.open.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.term.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.term.hint', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.time.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.time.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.time.hint', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.pay.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.pay.hint', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.profile.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.profile.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.intro.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.jobpost.foot', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.head.title.edit', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.head.desc.edit', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.reapply.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.reapply.fix', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.basic.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.basic.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.target.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.target.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.task.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.task.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.time.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.time.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.time.dayhint', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.time.hint', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.region.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.region.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.exp.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.exp.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.cert.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.cert.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.pay.hint', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.cert.filehint', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.cert.fileold', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.intro.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.intro.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.photo.hint', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.agree.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.foot', 'site_text_jimin.sql'
  UNION ALL SELECT 'member.caregiverjoin.foot.edit', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chatlist.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chatlist.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chatlist.empty.ended', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chatlist.empty.unread', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chatlist.empty.active', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chatlist.empty.desc.care', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chatlist.empty.desc.guard', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.sub.open', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.sub.closed', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.pin.recv.offer', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.pin.recv.request', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.pin.send.offer', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.pin.send.request', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.pin.waiting', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.tools.offer', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.why.closed', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.why.done', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.why.limit', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.why.status', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.why.full', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.warn.ended', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.chat.warn.contact', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.head.desc.open', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.head.desc.closed', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.askclose', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.canceled.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.canceled.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.rejected.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.rejected.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.stopped.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.stopped.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.offer.title.offer', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.offer.title.request', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.offer.recv.offer', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.offer.recv.request', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.offer.send.offer', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.offer.send.request', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.partner.title.care', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.partner.title.guard', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.partner.open', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.partner.closed', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.terms.acc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.terms.canceled', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.terms.offer', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.terms.offered', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.terms.request', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.review.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.review.done', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.review.canceled', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.review.wait', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.review.careonly', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.act.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.act.over.head', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.act.over.guard', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.act.over.care', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.act.over.tail', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.act.ing', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.report.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.report.note', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.modal.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.matchdetail.modal.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.head.title.edit', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.head.desc.edit', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.sum.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.sum.addr', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.block.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.block.closed', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.block.done', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.block.limit', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.block.status', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.block.full', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.term.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.term.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.pay.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.msg.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.foot', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.offer.foot.edit', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.nojob.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.nojob.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.job.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.noreq.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.noreq.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.pick.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.pick.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.pay.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.msg.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'care.requestsend.foot', 'site_text_jimin.sql'
  UNION ALL SELECT 'community.list.head.title.tag', 'site_text_jimin.sql'
  UNION ALL SELECT 'community.list.head.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'community.list.head.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'community.list.sum.noreview', 'site_text_jimin.sql'
  UNION ALL SELECT 'community.list.notice.count', 'site_text_jimin.sql'
  UNION ALL SELECT 'community.write.notice.title', 'site_text_jimin.sql'
  UNION ALL SELECT 'community.write.notice.label', 'site_text_jimin.sql'
  UNION ALL SELECT 'community.write.notice.desc', 'site_text_jimin.sql'
  UNION ALL SELECT 'share.agencyjoin.head.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.head.desc', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.notice.default', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.info.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.select.hint', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.branch.hint', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.contact.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.address.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.address.desc', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.hours.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.hours.desc', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.cert.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.cert.desc', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.intro.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.foot', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.agencyjoin.cert.file.hint', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.head.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.board.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.hidden.notice', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.comment.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.comment.login.before', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.comment.login.after', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.answer.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.answer.login', 'add_site_text_6.sql'
  UNION ALL SELECT 'community.read.info.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.rentalmanage.cancel.title', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.rentalmanage.cancel.confirm', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.rentalmanage.cancel.desc', 'add_site_text_6.sql'
  UNION ALL SELECT 'share.rentalform.head.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.head.desc', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.stock.note', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.period.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.period.desc', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.receive.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.visit.recipient.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.visit.recipient.desc', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.delivery.recipient.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.delivery.recipient.desc', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.user.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.user.desc', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.payment.note', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.rentalform.foot', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.head.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.head.desc', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.guide.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.guide.method', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.guide.period', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.guide.deposit', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.guide.delivery', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.guide.overdue', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.intro.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.products.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.products.empty', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.qna.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.qna.empty', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.review.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.agencydetail.review.empty', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.head.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.head.desc.available', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.head.desc.all', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.head.region.note', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.filter.title', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.notice.grade', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.notice.benefit', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.notice.available', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.notice.all', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.empty', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.search.empty.desc', 'site_text_hyeyeong.sql'
  UNION ALL SELECT 'share.dashboard.head.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.kpi.requested', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.kpi.return', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.kpi.overdue', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.kpi.unanswered', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.recent.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.recent.empty', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.return.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.return.empty', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.dashboard.item.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.head.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.head.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.product.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.product.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.item.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.item.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.item.empty.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.item.empty.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.repair.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.itemlist.repair.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.head.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.head.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.reject.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.reject.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.check.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.check.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.return.notice', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.delivery.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.delivery.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.extend.reject.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.extend.reject.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.applicant.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.rentalmanage.applicant.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'alarm.list.head.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'alarm.list.head.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'alarm.list.empty', 'site_text_juhui.sql'
  UNION ALL SELECT 'alarm.list.return.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.qnamanage.head.title', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.qnamanage.head.desc', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.qnamanage.review.empty', 'site_text_juhui.sql'
  UNION ALL SELECT 'share.qnamanage.question.empty', 'site_text_juhui.sql'
),
-- tag.sql 의 태그
exp_tag (tag_code) AS (
  SELECT 'S01'
  UNION ALL SELECT 'S02'
  UNION ALL SELECT 'S03'
  UNION ALL SELECT 'S04'
  UNION ALL SELECT 'S05'
  UNION ALL SELECT 'S06'
  UNION ALL SELECT 'S07'
  UNION ALL SELECT 'S08'
  UNION ALL SELECT 'S11'
  UNION ALL SELECT 'S12'
  UNION ALL SELECT 'S13'
  UNION ALL SELECT 'S14'
  UNION ALL SELECT 'S21'
  UNION ALL SELECT 'S22'
  UNION ALL SELECT 'S23'
  UNION ALL SELECT 'S24'
  UNION ALL SELECT 'S91'
  UNION ALL SELECT 'S92'
  UNION ALL SELECT 'S93'
  UNION ALL SELECT 'I01'
  UNION ALL SELECT 'I02'
  UNION ALL SELECT 'I03'
  UNION ALL SELECT 'I04'
  UNION ALL SELECT 'I05'
  UNION ALL SELECT 'I06'
  UNION ALL SELECT 'I07'
  UNION ALL SELECT 'I08'
  UNION ALL SELECT 'I09'
  UNION ALL SELECT 'I10'
),
-- 표마다 : 없는 칸 · 종류나 길이가 다른 칸 · table.sql 에 없는 옛 칸
tbl_sum AS (
  SELECT e.tbl,
         count(*) n_exp,
         sum(d.tbl_col IS NOT NULL) n_have,
         group_concat(CASE WHEN d.tbl_col IS NULL THEN e.col END ORDER BY e.col SEPARATOR ', ') missing,
         group_concat(CASE WHEN d.tbl_col IS NOT NULL AND (d.dtype <> e.dtype OR d.len <> e.len)
                           THEN concat(e.col, ' 지금 ', d.ctype, ' → ', e.dtype, if(e.len > 0, concat('(', e.len, ')'), ''))
                      END ORDER BY e.col SEPARATOR ', ') diff,
         group_concat(DISTINCT CASE WHEN d.tbl_col IS NULL OR d.dtype <> e.dtype OR d.len <> e.len THEN e.src END SEPARATOR ', ') src
    FROM exp_col e
    LEFT JOIN db_col d ON d.tbl = e.tbl AND d.tbl_col = e.col
   GROUP BY e.tbl
),
tbl_extra AS (
  SELECT d.tbl, group_concat(d.tbl_col ORDER BY d.tbl_col SEPARATOR ', ') extra
    FROM db_col d
   WHERE d.tbl IN (SELECT tbl FROM exp_col)
     AND NOT EXISTS (SELECT 1 FROM exp_col e WHERE e.tbl = d.tbl AND e.col = d.tbl_col)
   GROUP BY d.tbl
),
-- 문구 파일마다 : 들어 있어야 할 줄 · 있는 줄 · 없는 이름
text_sum AS (
  SELECT e.src,
         count(*) n_exp,
         sum(t.text_key IS NOT NULL) n_have,
         group_concat(CASE WHEN t.text_key IS NULL THEN e.text_key END ORDER BY e.text_key SEPARATOR ', ') missing
    FROM exp_text e
    LEFT JOIN site_text t ON t.text_key = e.text_key
   GROUP BY e.src
)

SELECT 순서, 확인할_것, 관련_파일, 기대, 실제, 결과 FROM (
SELECT '번호' 순서, '확인' 확인할_것, '파일' 관련_파일, '기대' 기대, '실제' 실제, '결과' 결과 FROM DUAL WHERE 1 = 0
UNION ALL
SELECT 'A00', '표가 모두 있는가', 'table.sql', '27개', concat((SELECT count(DISTINCT d.tbl) FROM db_col d WHERE d.tbl IN (SELECT tbl FROM exp_col)), '개', ifnull(concat(' · 없는 표 : ', (SELECT group_concat(DISTINCT e.tbl SEPARATOR ', ') FROM exp_col e WHERE NOT EXISTS (SELECT 1 FROM db_col d WHERE d.tbl = e.tbl))), '')), CASE WHEN (SELECT count(DISTINCT d.tbl) FROM db_col d WHERE d.tbl IN (SELECT tbl FROM exp_col)) = 27 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'A01', concat('표 agency 의 칸'), ifnull(ts.src, 'table.sql'), '16칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 16 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'agency'
UNION ALL
SELECT 'A02', concat('표 alarm 의 칸'), ifnull(ts.src, 'table.sql'), '7칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 7 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'alarm'
UNION ALL
SELECT 'A03', concat('표 answer 의 칸'), ifnull(ts.src, 'table.sql'), '7칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 7 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'answer'
UNION ALL
SELECT 'A04', concat('표 board 의 칸'), ifnull(ts.src, 'table.sql'), '13칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 13 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'board'
UNION ALL
SELECT 'A05', concat('표 board_category 의 칸'), ifnull(ts.src, 'table.sql'), '5칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 5 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'board_category'
UNION ALL
SELECT 'A06', concat('표 board_tag 의 칸'), ifnull(ts.src, 'table.sql'), '2칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 2 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'board_tag'
UNION ALL
SELECT 'A07', concat('표 care_link 의 칸'), ifnull(ts.src, 'table.sql'), '12칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 12 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'care_link'
UNION ALL
SELECT 'A08', concat('표 care_request 의 칸'), ifnull(ts.src, 'table.sql'), '34칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 34 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'care_request'
UNION ALL
SELECT 'A09', concat('표 caregiver 의 칸'), ifnull(ts.src, 'table.sql'), '20칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 20 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'caregiver'
UNION ALL
SELECT 'A10', concat('표 caregiver_option 의 칸'), ifnull(ts.src, 'table.sql'), '7칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 7 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'caregiver_option'
UNION ALL
SELECT 'A11', concat('표 chat_message 의 칸'), ifnull(ts.src, 'table.sql'), '6칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 6 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'chat_message'
UNION ALL
SELECT 'A12', concat('표 comment 의 칸'), ifnull(ts.src, 'table.sql'), '6칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 6 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'comment'
UNION ALL
SELECT 'A13', concat('표 helpful 의 칸'), ifnull(ts.src, 'table.sql'), '4칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 4 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'helpful'
UNION ALL
SELECT 'A14', concat('표 item 의 칸'), ifnull(ts.src, 'table.sql'), '7칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 7 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'item'
UNION ALL
SELECT 'A15', concat('표 job_post 의 칸'), ifnull(ts.src, 'table.sql'), '14칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 14 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'job_post'
UNION ALL
SELECT 'A16', concat('표 member 의 칸'), ifnull(ts.src, 'table.sql'), '16칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 16 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'member'
UNION ALL
SELECT 'A17', concat('표 member_option 의 칸'), ifnull(ts.src, 'table.sql'), '7칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 7 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'member_option'
UNION ALL
SELECT 'A18', concat('표 product 의 칸'), ifnull(ts.src, 'table.sql'), '14칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 14 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'product'
UNION ALL
SELECT 'A19', concat('표 recommend 의 칸'), ifnull(ts.src, 'table.sql'), '8칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 8 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'recommend'
UNION ALL
SELECT 'A20', concat('표 rental 의 칸'), ifnull(ts.src, 'table.sql'), '29칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 29 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'rental'
UNION ALL
SELECT 'A21', concat('표 report 의 칸'), ifnull(ts.src, 'table.sql'), '8칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 8 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'report'
UNION ALL
SELECT 'A22', concat('표 request_option 의 칸'), ifnull(ts.src, 'table.sql'), '6칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 6 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'request_option'
UNION ALL
SELECT 'A23', concat('표 return_alert 의 칸'), ifnull(ts.src, 'table.sql'), '5칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 5 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'return_alert'
UNION ALL
SELECT 'A24', concat('표 site_text 의 칸'), ifnull(ts.src, 'table.sql'), '8칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 8 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'site_text'
UNION ALL
SELECT 'A25', concat('표 tag 의 칸'), ifnull(ts.src, 'table.sql'), '7칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 7 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'tag'
UNION ALL
SELECT 'A26', concat('표 upload_file 의 칸'), ifnull(ts.src, 'table.sql'), '8칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 8 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'upload_file'
UNION ALL
SELECT 'A27', concat('표 zipcode 의 칸'), ifnull(ts.src, 'table.sql'), '5칸',
       concat(ts.n_have, '칸', ifnull(concat(' · 없는 칸 : ', ts.missing), ''), ifnull(concat(' · 다른 칸 : ', ts.diff), ''),
              ifnull(concat(' · table.sql 에 없는 칸 : ', (SELECT extra FROM tbl_extra x WHERE x.tbl = ts.tbl)), '')),
       CASE WHEN ts.n_have = 5 AND ts.diff IS NULL AND NOT EXISTS (SELECT 1 FROM tbl_extra x WHERE x.tbl = ts.tbl) THEN 'OK' ELSE '확인 필요' END
  FROM tbl_sum ts WHERE ts.tbl = 'zipcode'
UNION ALL
SELECT 'A90', '유일 키 (같은 값 두 번 못 넣게 막는 키)', 'table.sql · change_report_target.sql', '5개', concat((SELECT count(*) FROM exp_uk e WHERE EXISTS (SELECT 1 FROM db_uk d WHERE d.tbl = e.tbl AND d.cols = e.cols)), '개', ifnull(concat(' · 없는 키 : ', (SELECT group_concat(concat(e.tbl, '(', e.cols, ')') SEPARATOR ', ') FROM exp_uk e WHERE NOT EXISTS (SELECT 1 FROM db_uk d WHERE d.tbl = e.tbl AND d.cols = e.cols))), ''), ifnull(concat(' · 옛 키 : ', (SELECT group_concat(concat(d.tbl, '(', d.cols, ')') SEPARATOR ', ') FROM db_uk d WHERE d.tbl IN (SELECT tbl FROM exp_col) AND NOT EXISTS (SELECT 1 FROM exp_uk e WHERE e.tbl = d.tbl AND e.cols = d.cols))), '')), CASE WHEN NOT EXISTS (SELECT 1 FROM exp_uk e WHERE NOT EXISTS (SELECT 1 FROM db_uk d WHERE d.tbl = e.tbl AND d.cols = e.cols)) AND NOT EXISTS (SELECT 1 FROM db_uk d WHERE d.tbl IN (SELECT tbl FROM exp_col) AND NOT EXISTS (SELECT 1 FROM exp_uk e WHERE e.tbl = d.tbl AND e.cols = d.cols)) THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'A91', '외래키 (다른 표를 가리키는 칸)', 'table.sql · change_report_target.sql', '38개', concat((SELECT count(*) FROM exp_fk e WHERE EXISTS (SELECT 1 FROM db_fk d WHERE d.tbl = e.tbl AND d.col = e.col AND d.ref = e.ref)), '개', ifnull(concat(' · 없는 외래키 : ', (SELECT group_concat(concat(e.tbl, '.', e.col, '→', e.ref) SEPARATOR ', ') FROM exp_fk e WHERE NOT EXISTS (SELECT 1 FROM db_fk d WHERE d.tbl = e.tbl AND d.col = e.col AND d.ref = e.ref))), ''), ifnull(concat(' · 옛 외래키 : ', (SELECT group_concat(concat(d.tbl, '.', d.col, '→', d.ref) SEPARATOR ', ') FROM db_fk d WHERE NOT EXISTS (SELECT 1 FROM exp_fk e WHERE e.tbl = d.tbl AND e.col = d.col AND e.ref = d.ref))), '')), CASE WHEN NOT EXISTS (SELECT 1 FROM exp_fk e WHERE NOT EXISTS (SELECT 1 FROM db_fk d WHERE d.tbl = e.tbl AND d.col = e.col AND d.ref = e.ref)) AND NOT EXISTS (SELECT 1 FROM db_fk d WHERE NOT EXISTS (SELECT 1 FROM exp_fk e WHERE e.tbl = d.tbl AND e.col = d.col AND e.ref = d.ref)) THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'B01', '게시판 분류 4개 (QNA · STORY · INFO · REVIEW)', 'table.sql', '4개', concat((SELECT count(*) FROM board_category WHERE category IN ('QNA','STORY','INFO','REVIEW')), '개'), CASE WHEN (SELECT count(*) FROM board_category WHERE category IN ('QNA','STORY','INFO','REVIEW')) = 4 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'B02', '태그', 'tag.sql', '29개 (관리자가 더한 태그는 상관없음)', concat((SELECT count(*) FROM tag WHERE tag_code IN (SELECT tag_code FROM exp_tag)), '개', ifnull(concat(' · 없는 태그 : ', (SELECT group_concat(e.tag_code SEPARATOR ', ') FROM exp_tag e WHERE NOT EXISTS (SELECT 1 FROM tag t WHERE t.tag_code = e.tag_code))), '')), CASE WHEN (SELECT count(*) FROM tag WHERE tag_code IN (SELECT tag_code FROM exp_tag)) = 29 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'B03', '주소 찾기 자료', 'zipcode.sql', '14758줄', concat((SELECT count(*) FROM zipcode), '줄'), CASE WHEN (SELECT count(*) FROM zipcode) = 14758 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C01', '시연 회원 (admin · aaa · bbb · agn01~30 · usr001~300 · cgv001~500)', 'data.sql', '833명', concat((SELECT count(*) FROM member WHERE member_id IN ('admin','aaa','bbb') OR member_id REGEXP '^(agn[0-9]{2}|usr[0-9]{3}|cgv[0-9]{3})$'), '명'), CASE WHEN (SELECT count(*) FROM member WHERE member_id IN ('admin','aaa','bbb') OR member_id REGEXP '^(agn[0-9]{2}|usr[0-9]{3}|cgv[0-9]{3})$') >= 833 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C02', '관리자 공지 2개', 'add_notice_sample.sql', '2개', concat((SELECT count(*) FROM board WHERE member_id = 'admin' AND status = 'PINNED' AND title IN ('커뮤니티 이용 안내 및 운영 원칙', '개인정보 보호를 위한 글쓰기 안내')), '개'), CASE WHEN (SELECT count(*) FROM board WHERE member_id = 'admin' AND status = 'PINNED' AND title IN ('커뮤니티 이용 안내 및 운영 원칙', '개인정보 보호를 위한 글쓰기 안내')) = 2 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C03', '이름이 겹치던 기관 5곳의 새 이름', 'fix_agency_name.sql', '5곳 · 겹치는 이름 0', concat((SELECT count(*) FROM agency WHERE (member_id, agency_name) IN (('agn21','금정 늘봄 복지용구사업소'),('agn29','금정 메디렌탈'),('agn28','부산진 의료기 렌탈'),('agn12','사상구 보조기기 대여센터'),('agn11','서구 한빛 복지용구사업소'))), '곳 · 겹치는 이름 ', (SELECT count(*) FROM (SELECT agency_name FROM agency GROUP BY agency_name HAVING count(*) > 1) x)), CASE WHEN (SELECT count(*) FROM agency WHERE (member_id, agency_name) IN (('agn21','금정 늘봄 복지용구사업소'),('agn29','금정 메디렌탈'),('agn28','부산진 의료기 렌탈'),('agn12','사상구 보조기기 대여센터'),('agn11','서구 한빛 복지용구사업소'))) = 5 AND (SELECT count(*) FROM (SELECT agency_name FROM agency GROUP BY agency_name HAVING count(*) > 1) x) = 0 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C04', '영유아 · 장애인 용품 (대상 칸과 새 제품 8종)', 'add_target_product.sql', '8종 · 대상 값 이상 0', concat((SELECT count(DISTINCT item_name) FROM product WHERE item_name IN ('유축기','젖병 소독기','카시트','아기 욕조','아기 체중계','이동식 경사로','의사소통 보조기기','확대독서기')), '종 · 대상 값 이상 ', (SELECT count(*) FROM product WHERE target_type NOT IN ('SENIOR','DISABLED','INFANT'))), CASE WHEN (SELECT count(DISTINCT item_name) FROM product WHERE item_name IN ('유축기','젖병 소독기','카시트','아기 욕조','아기 체중계','이동식 경사로','의사소통 보조기기','확대독서기')) = 8 AND (SELECT count(*) FROM product WHERE target_type NOT IN ('SENIOR','DISABLED','INFANT')) = 0 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C05', '급여 적용은 공단 지정 사업소의 어르신 물품에만', 'fix_benefit_by_agency.sql', '어긋난 제품 0', concat('어긋난 제품 ', (SELECT count(*) FROM product p JOIN agency a ON a.agency_no = p.agency_no WHERE p.benefit_yn <> if(p.target_type = 'SENIOR' AND a.agency_type = 'BRANCH', 'Y', 'N'))), CASE WHEN (SELECT count(*) FROM product p JOIN agency a ON a.agency_no = p.agency_no WHERE p.benefit_yn <> if(p.target_type = 'SENIOR' AND a.agency_type = 'BRANCH', 'Y', 'N')) = 0 THEN 'OK' ELSE '참고 (기관이 화면에서 등록한 제품이면 다를 수 있음)' END
UNION ALL
SELECT 'C06', '신고 대상 세 가지 (게시글 · 기관 · 매칭 상대)', 'change_report_target.sql', '기관 · 매칭 신고가 있음', concat('게시글 ', (SELECT count(*) FROM report WHERE target_kind = 'BOARD'), ' · 기관 ', (SELECT count(*) FROM report WHERE target_kind = 'AGENCY'), ' · 매칭 ', (SELECT count(*) FROM report WHERE target_kind = 'LINK')), CASE WHEN (SELECT count(*) FROM report WHERE target_kind = 'AGENCY') > 0 AND (SELECT count(*) FROM report WHERE target_kind = 'LINK') > 0 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C07', '신고 처리 결과 (숨김 · 경고 · 문제없음)', 'change_report_process.sql', '처리된 신고가 있음', concat('미처리 ', (SELECT count(*) FROM report WHERE process_result = 'WAIT'), ' · 처리 ', (SELECT count(*) FROM report WHERE process_result IN ('HIDE','WARN','PASS'))), CASE WHEN (SELECT count(*) FROM report WHERE process_result IN ('HIDE','WARN','PASS')) > 0 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C08', '배송 수령 시연 건', 'add_rental_recv.sql', '배송 건이 있음', concat('배송 ', (SELECT count(*) FROM rental WHERE get_type = 'DELIVERY'), '건 · 방문 ', (SELECT count(*) FROM rental WHERE get_type = 'VISIT'), '건'), CASE WHEN (SELECT count(*) FROM rental WHERE get_type = 'DELIVERY') > 0 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C09', '시연 데이터 시간 순서 (대표 항목 넷)', 'fix_demo_data.sql (자세히는 check_demo_time.sql)', '0건', concat((SELECT count(*) FROM board b JOIN member m ON m.member_id = b.member_id WHERE b.reg_date < m.reg_date) + (SELECT count(*) FROM answer a JOIN board b ON b.board_no = a.board_no WHERE a.reg_date < b.reg_date) + (SELECT count(*) FROM care_request WHERE end_date < start_date) + (SELECT count(*) FROM care_link l JOIN care_request r ON r.request_no = l.request_no WHERE l.reg_date < r.reg_date), '건'), CASE WHEN (SELECT count(*) FROM board b JOIN member m ON m.member_id = b.member_id WHERE b.reg_date < m.reg_date) + (SELECT count(*) FROM answer a JOIN board b ON b.board_no = a.board_no WHERE a.reg_date < b.reg_date) + (SELECT count(*) FROM care_request WHERE end_date < start_date) + (SELECT count(*) FROM care_link l JOIN care_request r ON r.request_no = l.request_no WHERE l.reg_date < r.reg_date) = 0 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C10', '발표용 bbb 후기 글귀', 'update_demo_text.sql', '새 글귀가 있음', concat((SELECT count(*) FROM care_request WHERE caregiver_id = 'bbb' AND status = 'DONE' AND review = '어머니를 친정 딸처럼 살펴 주셨습니다. 늘 웃으면서 대해 주셔서 감사했어요.'), '건'), CASE WHEN (SELECT count(*) FROM care_request WHERE caregiver_id = 'bbb' AND status = 'DONE' AND review = '어머니를 친정 딸처럼 살펴 주셨습니다. 늘 웃으면서 대해 주셔서 감사했어요.') > 0 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'C11', '제품 누적 대여 횟수 (수령까지 간 대여 건수와 같은가)', 'fix_rental_count.sql', '어긋난 제품 0', concat('어긋난 제품 ', (SELECT count(*) FROM product p WHERE p.rental_count <> (SELECT count(*) FROM rental r WHERE r.product_no = p.product_no AND r.status IN ('RENTED','RETURNED','OVERDUE')))), CASE WHEN (SELECT count(*) FROM product p WHERE p.rental_count <> (SELECT count(*) FROM rental r WHERE r.product_no = p.product_no AND r.status IN ('RENTED','RETURNED','OVERDUE'))) = 0 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'D01', '화면 문구', 'add_site_text.sql', '24줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 24 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'add_site_text.sql'
UNION ALL
SELECT 'D02', '화면 문구', 'add_site_text_2.sql', '58줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 58 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'add_site_text_2.sql'
UNION ALL
SELECT 'D03', '화면 문구', 'add_site_text_3.sql', '83줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 83 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'add_site_text_3.sql'
UNION ALL
SELECT 'D04', '화면 문구', 'add_site_text_4.sql', '23줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 23 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'add_site_text_4.sql'
UNION ALL
SELECT 'D05', '화면 문구', 'add_site_text_5.sql', '3줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 3 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'add_site_text_5.sql'
UNION ALL
SELECT 'D06', '화면 문구', 'site_text_jimin.sql', '200줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 200 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'site_text_jimin.sql'
UNION ALL
SELECT 'D07', '화면 문구', 'add_site_text_6.sql', '28줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 28 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'add_site_text_6.sql'
UNION ALL
SELECT 'D08', '화면 문구 (게시글 보기 · 기관 가입 신청 줄은 add_site_text_6.sql 에서 셈)', 'site_text_hyeyeong.sql', '40줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 40 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'site_text_hyeyeong.sql'
UNION ALL
SELECT 'D09', '화면 문구 (대여 승인 취소 3줄은 add_site_text_6.sql 에서 셈)', 'site_text_juhui.sql', '41줄',
       concat(ifnull(x.n_have, 0), '줄', ifnull(concat(' · 없는 문구 : ', x.missing), '')),
       CASE WHEN ifnull(x.n_have, 0) = 41 THEN 'OK' ELSE '확인 필요' END
  FROM (SELECT 1) one LEFT JOIN text_sum x ON x.src = 'site_text_juhui.sql'
UNION ALL
SELECT 'D10', '회원가입 "돌봄이 필요한 분" 설명을 바꿨는가', 'add_site_text_5.sql', '새 설명이거나 관리자가 고침', ifnull((SELECT concat(if(upd_id IS NULL, '', concat('관리자 ', upd_id, ' 가 고침 · ')), content) FROM site_text WHERE text_key = 'member.join.target.desc'), '문구 없음'), CASE WHEN EXISTS (SELECT 1 FROM site_text WHERE text_key = 'member.join.target.desc' AND (upd_id IS NOT NULL OR content LIKE '한 분 이상 골라 주세요.%')) THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'D11', '화면 문구 전체', 'table.sql', '500줄 (관리자가 화면에서 채운 문구는 더 있을 수 있음)', concat((SELECT count(*) FROM site_text t WHERE t.text_key IN (SELECT text_key FROM exp_text)), '줄 · 그 밖의 문구 ', (SELECT count(*) FROM site_text t WHERE t.text_key NOT IN (SELECT text_key FROM exp_text)), '줄'), CASE WHEN (SELECT count(*) FROM site_text t WHERE t.text_key IN (SELECT text_key FROM exp_text)) = 500 THEN 'OK' ELSE '확인 필요' END
UNION ALL
SELECT 'D12', '커뮤니티 문구의 "답변" 을 "댓글" 로 바꿨는가', 'fix_answer_wording.sql', '6줄 (관리자가 고친 줄도 됨)',
       concat((SELECT count(*) FROM site_text WHERE text_key IN ('main.qna.none','main.cmu.qna.desc','community.home.noans.title','community.home.rank.title','community.home.rank.none','mypage.answer.none') AND (content NOT LIKE '%답변%' OR upd_id IS NOT NULL)), '줄'),
       CASE WHEN (SELECT count(*) FROM site_text WHERE text_key IN ('main.qna.none','main.cmu.qna.desc','community.home.noans.title','community.home.rank.title','community.home.rank.none','mypage.answer.none') AND (content NOT LIKE '%답변%' OR upd_id IS NOT NULL)) = 6 THEN 'OK' ELSE '확인 필요' END
) z ORDER BY 순서;
