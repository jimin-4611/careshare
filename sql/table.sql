-- ════════════════════════════════════════════════════════════
--  케어쉐어 (CareShare) — 테이블 생성 스크립트
--  플랜B 팀 · JSP + Servlet · MySQL 8.0
--
--  실행 순서 :  1) 아래 두 줄의 DB 이름을 강사님이 열어주신 이름으로 바꾼다
--               2) 이 파일을 통째로 실행한다 (테이블 → 외래키 → 인덱스 순서)
--  주의     :  DDL 실행은 팀장이 맡고, 팀원은 INSERT/SELECT/UPDATE 만 사용한다
-- ════════════════════════════════════════════════════════════

CREATE DATABASE IF NOT EXISTS careshare
  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE careshare;

-- (시연 데이터를 넣을 때 쓰는 cte_max_recursion_depth 설정은 data.sql 로 옮겼다.
--  테이블 생성에는 필요 없고, MariaDB 에서는 그 변수가 없어서 오류가 난다.)
SET FOREIGN_KEY_CHECKS = 0;                     -- 생성 중 순서 문제 방지


-- ════════ 1. 테이블 생성 ════════

-- member : 회원 (공통)
DROP TABLE IF EXISTS `member`;
CREATE TABLE `member` (
  `member_id` VARCHAR(20) NOT NULL  COMMENT '회원 아이디',
  `passwd` CHAR(64) NOT NULL  COMMENT '비밀번호. SHA-256 해시 고정 64자',
  `member_type` VARCHAR(10) NOT NULL  COMMENT '회원 유형 — USER / CAREGIVER / AGENCY / ADMIN',
  `name` VARCHAR(30) NOT NULL  COMMENT '이름',
  `phone` VARCHAR(20) NOT NULL  COMMENT '연락처',
  `email` VARCHAR(50) NULL  COMMENT '이메일',
  `zipcode` CHAR(5) NULL  COMMENT '우편번호',
  `addr1` VARCHAR(100) NULL  COMMENT '기본 주소',
  `addr2` VARCHAR(100) NULL  COMMENT '상세 주소. 매칭 확정 후에만 공개',
  `gu` VARCHAR(20) NULL  COMMENT '활동 지역. 주소에서 추출한 부산 16개 구·군 중 하나',
  `care_grade_yn` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '장기요양등급 보유 여부 Y/N. 동의 시에만 저장 (SCH-04)',
  `rent_grade` VARCHAR(10) NOT NULL DEFAULT 'NORMAL'  COMMENT '대여 신뢰 등급 (TRS-01)',
  `match_grade` VARCHAR(10) NOT NULL DEFAULT 'NORMAL'  COMMENT '매칭 신뢰 등급 (TRS-02)',
  `status` VARCHAR(10) NOT NULL DEFAULT 'ACTIVE'  COMMENT '이용 상태 — ACTIVE / SUSPENDED / WITHDRAWN',
  `profile_img` VARCHAR(255) NULL  COMMENT '프로필 사진 파일명. webapp/img/profile 아래에 둔다',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '가입일시',
  PRIMARY KEY (`member_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='회원';

-- zipcode : 우편번호 (공통)
DROP TABLE IF EXISTS `zipcode`;
CREATE TABLE `zipcode` (
  `zip_no` INT NOT NULL AUTO_INCREMENT  COMMENT '일련번호',
  `zipcode` CHAR(5) NOT NULL  COMMENT '우편번호',
  `area1` VARCHAR(10) NULL  COMMENT '시·도',
  `area2` VARCHAR(20) NULL  COMMENT '구·군',
  `area3` VARCHAR(40) NULL  COMMENT '도로명. 검색 키워드',
  PRIMARY KEY (`zip_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='우편번호';

-- tag : 태그 (공통)
DROP TABLE IF EXISTS `tag`;
CREATE TABLE `tag` (
  `tag_code` VARCHAR(10) NOT NULL  COMMENT '태그 코드',
  `tag_name` VARCHAR(30) NOT NULL  COMMENT '화면에 표시되는 이름',
  `tag_kind` VARCHAR(10) NOT NULL  COMMENT 'ITEM(물품) / SITUATION(상황)',
  `target_type` VARCHAR(10) NULL  COMMENT '상황 태그의 적용 대상 — SENIOR / DISABLED / INFANT',
  `keywords` VARCHAR(500) NULL  COMMENT '자동 제안용 단어 목록. 쉼표로 구분하며 공백을 넣지 않는다 (MAT-02)',
  `use_yn` CHAR(1) NOT NULL DEFAULT 'Y'  COMMENT '사용 여부 Y/N. N 이면 새로 선택할 수 없으나 기존 기록은 유지된다',
  `sort_no` INT NOT NULL DEFAULT 0  COMMENT '표시 순서',
  PRIMARY KEY (`tag_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='태그';

-- member_option : 회원 선택 항목 (공통)
DROP TABLE IF EXISTS `member_option`;
CREATE TABLE `member_option` (
  `option_no` INT NOT NULL AUTO_INCREMENT  COMMENT '일련번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '회원 아이디',
  `kind` VARCHAR(15) NOT NULL  COMMENT 'TARGET(돌봄 대상) / INTEREST_TAG(관심 태그)',
  `code_value` VARCHAR(20) NULL  COMMENT 'TARGET 일 때 SENIOR / DISABLED / INFANT / ETC',
  `tag_code` VARCHAR(10) NULL  COMMENT 'INTEREST_TAG 일 때 태그 코드',
  `etc_text` VARCHAR(50) NULL  COMMENT '기타 직접 입력. 점수 계산에는 쓰지 않는다',
  `alarm_yn` CHAR(1) NULL  COMMENT 'INTEREST_TAG 일 때만 사용. 태그별 알림 수신 여부 (MYP-08)',
  PRIMARY KEY (`option_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='회원 선택 항목';

-- alarm : 알림 (공통)
DROP TABLE IF EXISTS `alarm`;
CREATE TABLE `alarm` (
  `alarm_no` INT NOT NULL AUTO_INCREMENT  COMMENT '알림 번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '받는 회원',
  `alarm_kind` VARCHAR(20) NOT NULL  COMMENT '알림 종류. 기능 설계서 10장 참조',
  `content` VARCHAR(200) NOT NULL  COMMENT '알림 문구',
  `link_url` VARCHAR(200) NULL  COMMENT '눌렀을 때 이동할 주소',
  `read_yn` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '읽음 여부 Y/N. 미확인 개수 집계에 쓴다 (NTF-03)',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '생성 일시',
  PRIMARY KEY (`alarm_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='알림';

-- upload_file : 업로드 파일 (공통)
DROP TABLE IF EXISTS `upload_file`;
CREATE TABLE `upload_file` (
  `file_no` INT NOT NULL AUTO_INCREMENT  COMMENT '파일 번호',
  `use_kind` VARCHAR(10) NOT NULL  COMMENT '용도 — PRODUCT / ITEM / RETURN / PROFILE / CERT / BOARD / CHAT',
  `target_no` INT NULL  COMMENT '번호가 있는 대상 — BOARD / PRODUCT / ITEM / RETURN / CHAT(메시지 번호 chat_message.msg_no)',
  `member_id` VARCHAR(20) NULL  COMMENT '회원에 붙는 파일(PROFILE·CERT)의 주인, 대화 첨부(CHAT)는 보낸 사람',
  `origin_name` VARCHAR(200) NOT NULL  COMMENT '업로드한 원본 파일명',
  `saved_name` VARCHAR(200) NOT NULL  COMMENT '서버에 저장된 파일명. 중복을 피해 앞에 시간값을 붙인다',
  `file_size` INT NULL  COMMENT '바이트 단위 크기',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '등록 일시',
  PRIMARY KEY (`file_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='업로드 파일';

-- caregiver : 돌보미 (케어)
DROP TABLE IF EXISTS `caregiver`;
CREATE TABLE `caregiver` (
  `member_id` VARCHAR(20) NOT NULL  COMMENT '회원 아이디',
  `gender` CHAR(1) NULL  COMMENT '성별 M/F',
  `age_range` VARCHAR(10) NULL  COMMENT '연령대',
  `career_year` INT NULL  COMMENT '돌봄 경력 연수',
  `career_text` VARCHAR(500) NULL  COMMENT '주요 경력',
  `intro` TEXT NULL  COMMENT '자기소개',
  `day_bit` CHAR(7) NULL  COMMENT '가능 요일. 월화수목금토일 순서의 7자리 비트 문자열',
  `start_time` TIME NULL  COMMENT '가능 시작 시각. 30분 단위',
  `end_time` TIME NULL  COMMENT '가능 종료 시각. 시작보다 이르면 익일로 본다',
  `pay` INT NULL  COMMENT '시간당 희망 금액(원)',
  `pay_nego` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '금액 협의 가능 여부 Y/N',
  `approve_status` VARCHAR(10) NOT NULL DEFAULT 'PENDING'  COMMENT '승인 상태 — PENDING / APPROVED / REJECTED',
  `reject_reason` VARCHAR(200) NULL  COMMENT '반려 사유',
  `active_yn` CHAR(1) NOT NULL DEFAULT 'Y'  COMMENT '활동 여부 Y/N. 일시 중지 (CGV-05)',
  `avg_rating` DECIMAL(2,1) NOT NULL DEFAULT 0.0  COMMENT '평균 평점. 후기 등록 시 갱신',
  `review_count` INT NOT NULL DEFAULT 0  COMMENT '후기 수',
  `match_done_count` INT NOT NULL DEFAULT 0  COMMENT '매칭 완료 수',
  `response_rate` INT NOT NULL DEFAULT 0  COMMENT '문의 응답률(%). 대화방 첫 답장 시 갱신',
  `answer_pick_count` INT NOT NULL DEFAULT 0  COMMENT '커뮤니티 답변 채택 수',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '등록 일시',
  PRIMARY KEY (`member_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='돌보미';

-- caregiver_option : 돌보미 선택 항목 (케어)
DROP TABLE IF EXISTS `caregiver_option`;
CREATE TABLE `caregiver_option` (
  `option_no` INT NOT NULL AUTO_INCREMENT  COMMENT '일련번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '돌보미 아이디',
  `kind` VARCHAR(10) NOT NULL  COMMENT 'TARGET / TASK / REGION / CERT / EXP',
  `code_value` VARCHAR(30) NULL  COMMENT 'TARGET·TASK·REGION·CERT 의 값. REGION 은 구 이름',
  `tag_code` VARCHAR(10) NULL  COMMENT 'EXP 일 때 경험 상황 태그',
  `etc_text` VARCHAR(50) NULL  COMMENT '기타 직접 입력',
  `exp_count` INT NOT NULL DEFAULT 0  COMMENT 'EXP 일 때 해당 상황의 돌봄 완료 횟수',
  PRIMARY KEY (`option_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='돌보미 선택 항목';

-- job_post : 구직 공고 (케어)
DROP TABLE IF EXISTS `job_post`;
CREATE TABLE `job_post` (
  `post_no` INT NOT NULL AUTO_INCREMENT  COMMENT '공고 번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '돌보미 아이디',
  `start_date` DATE NOT NULL  COMMENT '가능 시작일',
  `end_date` DATE NOT NULL  COMMENT '가능 종료일',
  `day_bit` CHAR(7) NULL  COMMENT '가능 요일 7자리 비트',
  `start_time` TIME NULL  COMMENT '가능 시작 시각',
  `end_time` TIME NULL  COMMENT '가능 종료 시각',
  `care_type` VARCHAR(10) NULL  COMMENT '돌봄 형태 — ONEDAY / REGULAR / ETC',
  `care_type_etc` VARCHAR(50) NULL  COMMENT '돌봄 형태 기타 입력',
  `pay` INT NULL  COMMENT '시간당 희망 금액(원)',
  `pay_nego` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '금액 협의 가능 여부 Y/N',
  `intro` TEXT NULL  COMMENT '공고 소개',
  `status` VARCHAR(10) NOT NULL DEFAULT 'OPEN'  COMMENT 'OPEN / CLOSED / EXPIRED',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '등록 일시',
  PRIMARY KEY (`post_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='구직 공고';

-- care_request : 돌봄 요청서 (케어)
DROP TABLE IF EXISTS `care_request`;
CREATE TABLE `care_request` (
  `request_no` INT NOT NULL AUTO_INCREMENT  COMMENT '요청서 번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '보호자 아이디',
  `target_type` VARCHAR(10) NOT NULL  COMMENT '돌봄 대상 — SENIOR / DISABLED / INFANT / ETC',
  `target_etc` VARCHAR(50) NULL  COMMENT '돌봄 대상 기타 입력',
  `age_range` VARCHAR(10) NULL  COMMENT '대상 연령대',
  `target_gender` CHAR(1) NULL  COMMENT '대상 성별 M/F',
  `mobility` VARCHAR(10) NULL  COMMENT '거동 상태 — ALONE / HELP / WHEEL / BED / ETC',
  `mobility_etc` VARCHAR(50) NULL  COMMENT '거동 상태 기타 입력',
  `gu` VARCHAR(20) NOT NULL  COMMENT '돌봄 지역 구',
  `dong` VARCHAR(20) NULL  COMMENT '돌봄 지역 동',
  `care_type` VARCHAR(10) NOT NULL  COMMENT '돌봄 형태 — ONEDAY / REGULAR / ETC',
  `care_type_etc` VARCHAR(50) NULL  COMMENT '돌봄 형태 기타 입력',
  `start_date` DATE NOT NULL  COMMENT '돌봄 시작일',
  `end_date` DATE NULL  COMMENT '돌봄 종료일. 하루 형태이면 비워 둔다',
  `day_bit` CHAR(7) NULL  COMMENT '요일 7자리 비트',
  `start_time` TIME NOT NULL  COMMENT '돌봄 시작 시각. 30분 단위',
  `end_time` TIME NOT NULL  COMMENT '돌봄 종료 시각. 시작보다 이르면 익일',
  `pay` INT NULL  COMMENT '시간당 희망 금액(원)',
  `pay_nego` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '금액 협의 가능 여부 Y/N',
  `pref_gender` CHAR(1) NULL  COMMENT '돌보미 선호 성별',
  `pref_cert` VARCHAR(30) NULL  COMMENT '우대 자격',
  `etc_condition` VARCHAR(200) NULL  COMMENT '기타 조건',
  `situation` TEXT NOT NULL  COMMENT '상황 설명. 태그 자동 제안의 입력이 된다',
  `offer_yn` CHAR(1) NOT NULL DEFAULT 'Y'  COMMENT '돌보미의 먼저 제안을 받을지 여부 (MAT-14)',
  `status` VARCHAR(10) NOT NULL DEFAULT 'RECRUIT'  COMMENT 'RECRUIT / MATCHED / DONE / CANCELED / EXPIRED',
  `caregiver_id` VARCHAR(20) NULL  COMMENT '확정된 돌보미',
  `matched_date` DATETIME NULL  COMMENT '매칭 확정 일시',
  `done_date` DATETIME NULL  COMMENT '돌봄 완료 확인 일시',
  `cancel_reason` VARCHAR(200) NULL  COMMENT '취소 사유 (MAT-11)',
  `canceled_by` VARCHAR(20) NULL  COMMENT '확정 뒤 취소한 회원. 옛 취소 건은 NULL (MAT-11, TRS-02)',
  `rating` TINYINT NULL  COMMENT '돌보미 평점 1~5 (MAT-13)',
  `review` TEXT NULL  COMMENT '돌보미 후기 내용',
  `review_date` DATETIME NULL  COMMENT '후기 작성 일시',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '작성 일시',
  PRIMARY KEY (`request_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='돌봄 요청서';

-- request_option : 요청서 선택 항목 (케어)
DROP TABLE IF EXISTS `request_option`;
CREATE TABLE `request_option` (
  `option_no` INT NOT NULL AUTO_INCREMENT  COMMENT '일련번호',
  `request_no` INT NOT NULL  COMMENT '요청서 번호',
  `kind` VARCHAR(10) NOT NULL  COMMENT 'HELP(필요한 도움) / SITUATION(상황 태그)',
  `code_value` VARCHAR(30) NULL  COMMENT 'HELP 일 때 도움 항목 코드',
  `tag_code` VARCHAR(10) NULL  COMMENT 'SITUATION 일 때 태그 코드',
  `etc_text` VARCHAR(50) NULL  COMMENT '기타 직접 입력',
  PRIMARY KEY (`option_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='요청서 선택 항목';

-- recommend : 추천 결과 (케어)
DROP TABLE IF EXISTS `recommend`;
CREATE TABLE `recommend` (
  `rec_no` INT NOT NULL AUTO_INCREMENT  COMMENT '일련번호',
  `direction` VARCHAR(15) NOT NULL  COMMENT 'TO_CAREGIVER(요청서→돌보미) / TO_REQUEST(공고→요청서)',
  `request_no` INT NULL  COMMENT '요청서 번호',
  `post_no` INT NULL  COMMENT '구직 공고 번호',
  `caregiver_id` VARCHAR(20) NULL  COMMENT '추천된 돌보미',
  `score` INT NOT NULL  COMMENT '추천 점수 0~100',
  `reason` VARCHAR(200) NULL  COMMENT '추천 이유 문장',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '계산 일시',
  PRIMARY KEY (`rec_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='추천 결과';

-- care_link : 연결 (케어)
DROP TABLE IF EXISTS `care_link`;
CREATE TABLE `care_link` (
  `link_no` INT NOT NULL AUTO_INCREMENT  COMMENT '연결 번호',
  `request_no` INT NOT NULL  COMMENT '요청서 번호',
  `caregiver_id` VARCHAR(20) NOT NULL  COMMENT '돌보미 아이디',
  `started_by` VARCHAR(10) NOT NULL  COMMENT 'USER(보호자가 시작) / CAREGIVER(돌보미가 시작)',
  `status` VARCHAR(10) NOT NULL DEFAULT 'CHAT'  COMMENT 'CHAT / OFFERED / ACCEPTED / REJECTED / CLOSED',
  `offer_start` DATE NULL  COMMENT '제안한 시작일',
  `offer_end` DATE NULL  COMMENT '제안한 종료일',
  `offer_pay` INT NULL  COMMENT '제안한 시간당 금액(원)',
  `offer_msg` VARCHAR(500) NULL  COMMENT '제안 메시지',
  `offer_date` DATETIME NULL  COMMENT '제안 전송 일시',
  `reply_date` DATETIME NULL  COMMENT '수락·거절 일시',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '연결 생성 일시',
  PRIMARY KEY (`link_no`),
  UNIQUE KEY `uq_care_link_request_no_caregiver_id` (`request_no`, `caregiver_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='연결';

-- chat_message : 대화 메시지 (케어)
DROP TABLE IF EXISTS `chat_message`;
CREATE TABLE `chat_message` (
  `msg_no` INT NOT NULL AUTO_INCREMENT  COMMENT '메시지 번호',
  `link_no` INT NOT NULL  COMMENT '연결 번호',
  `sender_id` VARCHAR(20) NOT NULL  COMMENT '보낸 회원',
  `content` VARCHAR(1000) NOT NULL  COMMENT '메시지 내용',
  `read_yn` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '상대방 읽음 여부 Y/N',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '보낸 일시',
  PRIMARY KEY (`msg_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='대화 메시지';

-- agency : 기관 (쉐어)
DROP TABLE IF EXISTS `agency`;
CREATE TABLE `agency` (
  `agency_no` INT NOT NULL AUTO_INCREMENT  COMMENT '기관 번호',
  `member_id` VARCHAR(20) NULL  COMMENT '연결된 기관 회원. 가입 전에는 비어 있다',
  `agency_name` VARCHAR(100) NOT NULL  COMMENT '기관명',
  `agency_type` VARCHAR(10) NOT NULL  COMMENT 'PUBLIC(공공기관) / BRANCH(공단 지정 사업소) / RENTAL(일반 렌탈 업체)',
  `agency_code` VARCHAR(30) NULL  COMMENT '공단 기관 코드. 가입 검증에 쓴다 (AGN-02)',
  `biz_no` VARCHAR(20) NULL  COMMENT '사업자등록번호',
  `zipcode` CHAR(5) NULL  COMMENT '우편번호',
  `addr1` VARCHAR(100) NULL  COMMENT '기본 주소',
  `addr2` VARCHAR(100) NULL  COMMENT '상세 주소',
  `gu` VARCHAR(20) NOT NULL  COMMENT '소재지 구',
  `phone` VARCHAR(20) NULL  COMMENT '연락처',
  `open_time` VARCHAR(100) NULL  COMMENT '운영 시간',
  `intro` TEXT NULL  COMMENT '기관 소개',
  `approve_status` VARCHAR(10) NOT NULL DEFAULT 'PENDING'  COMMENT 'PENDING / APPROVED / REJECTED',
  `reject_reason` VARCHAR(200) NULL  COMMENT '반려 사유',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '등록 일시',
  PRIMARY KEY (`agency_no`),
  UNIQUE KEY `uq_agency_member_id` (`member_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='기관';

-- product : 제품 (쉐어)
DROP TABLE IF EXISTS `product`;
CREATE TABLE `product` (
  `product_no` INT NOT NULL AUTO_INCREMENT  COMMENT '제품 번호',
  `agency_no` INT NOT NULL  COMMENT '보유 기관',
  `category` VARCHAR(20) NOT NULL  COMMENT '물품 분류. tag 표의 ITEM 태그 이름과 같은 값을 쓴다 (이동 보조 · 보행 보조 · 침대 · 침구 · 목욕 관련 · 배변 관련 · 자세 유지 · 수유 · 이유 · 아기 이동 · 아기 위생 · 의사소통 · 학습 보조)',
  `target_type` VARCHAR(10) NOT NULL DEFAULT 'SENIOR'  COMMENT '취급 대상 — SENIOR(어르신 복지용구) / DISABLED(장애인 보조기기) / INFANT(영유아 용품). 설계서 1.4. 급여 적용 표시는 SENIOR 에만 쓴다',
  `item_name` VARCHAR(50) NOT NULL  COMMENT '품목명. 물품 태그와 이름을 맞춘다',
  `maker` VARCHAR(50) NULL  COMMENT '제조사',
  `model_name` VARCHAR(50) NULL  COMMENT '모델명',
  `spec` VARCHAR(200) NULL  COMMENT '규격',
  `rent_fee` INT NOT NULL  COMMENT '월 대여료(원). 0 이면 무료',
  `max_days` INT NULL  COMMENT '최대 대여 기간(일)',
  `benefit_yn` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '장기요양 급여 적용 여부 Y/N. 공단 지정 사업소(BRANCH)의 어르신 복지용구에만 Y. 공공기관 · 일반 렌탈 업체는 N (설계서 4.2)',
  `avg_satisfaction` DECIMAL(2,1) NOT NULL DEFAULT 0.0  COMMENT '평균 만족도. 이용 후기 등록 시 갱신 (STA-01)',
  `rental_count` INT NOT NULL DEFAULT 0  COMMENT '누적 대여 횟수',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '등록 일시',
  PRIMARY KEY (`product_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='제품';

-- item : 실물 (쉐어)
DROP TABLE IF EXISTS `item`;
CREATE TABLE `item` (
  `item_no` INT NOT NULL AUTO_INCREMENT  COMMENT '실물 번호',
  `product_no` INT NOT NULL  COMMENT '제품 번호',
  `mgmt_no` VARCHAR(30) NOT NULL  COMMENT '관리번호. 등록 시 자동 부여',
  `grade` CHAR(1) NOT NULL  COMMENT '상태 등급 — H(상) / M(중) / L(하)',
  `status` VARCHAR(10) NOT NULL DEFAULT 'AVAILABLE'  COMMENT 'AVAILABLE / RESERVED / RENTED / CHECKING / REPAIR / DISCARDE',
  `last_clean_date` DATE NULL  COMMENT '최근 소독일',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '등록 일시',
  PRIMARY KEY (`item_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='실물';

-- rental : 대여 (쉐어)
DROP TABLE IF EXISTS `rental`;
CREATE TABLE `rental` (
  `rental_no` INT NOT NULL AUTO_INCREMENT  COMMENT '대여 번호',
  `product_no` INT NOT NULL  COMMENT '신청한 제품. 신청은 제품 단위로 한다 (RNT-01)',
  `item_no` INT NULL  COMMENT '배정된 실물. 기관이 승인할 때 정해진다 (RNT-02)',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '신청한 이용자',
  `start_date` DATE NOT NULL  COMMENT '희망 대여 시작일',
  `period_days` INT NOT NULL  COMMENT '대여 기간(일)',
  `due_date` DATE NOT NULL  COMMENT '반납 예정일. 시작일 + 기간으로 계산해 저장한다',
  `ext_days` INT NULL  COMMENT '연장 신청 일수 (RNT-09)',
  `ext_status` VARCHAR(10) NULL  COMMENT '연장 신청 상태 REQUESTED / APPROVED / REJECTED. 신청 안 했으면 NULL',
  `ext_reject_reason` VARCHAR(200) NULL  COMMENT '연장 거절 사유',
  `get_type` VARCHAR(10) NOT NULL DEFAULT 'VISIT'  COMMENT 'VISIT(기관 방문) / DELIVERY(배송). 화면 12 에서 고른다',
  `visit_datetime` DATETIME NULL  COMMENT '방문 희망 일시',
  `recv_name` VARCHAR(30) NULL  COMMENT '배송일 때 받는 분 성명. 신청자와 다를 수 있다',
  `recv_phone` VARCHAR(20) NULL  COMMENT '배송일 때 받는 분 연락처',
  `recv_addr` VARCHAR(200) NULL  COMMENT '배송일 때 받을 주소. 방문이면 비어 있다',
  `user_name` VARCHAR(30) NULL  COMMENT '실제 사용자 성명',
  `user_relation` VARCHAR(20) NULL  COMMENT '신청자와의 관계',
  `user_phone` VARCHAR(20) NULL  COMMENT '실제 사용자 연락처',
  `user_age` INT NULL  COMMENT '실제 사용자 연세. 안 적으면 비어 있다 (10월 6일 추가 — 기관이 물품 크기·하중을 고를 때 본다)',
  `user_weight` INT NULL  COMMENT '실제 사용자 몸무게(kg). 안 적으면 비어 있다 (10월 6일 추가)',
  `grade_agree_yn` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '장기요양등급 정보 전달 동의 Y/N',
  `request_memo` VARCHAR(300) NULL  COMMENT '요청사항',
  `status` VARCHAR(10) NOT NULL DEFAULT 'REQUESTED'  COMMENT 'REQUESTED / APPROVED / REJECTED / CANCELED / RENTED / RETURNED / OVERDUE',
  `reject_reason` VARCHAR(200) NULL  COMMENT '거절 사유 (RNT-03)',
  `rent_date` DATETIME NULL  COMMENT '수령 처리 일시',
  `return_date` DATETIME NULL  COMMENT '반납 처리 일시',
  `check_result` VARCHAR(10) NULL  COMMENT '점검 결과 — NORMAL / REPAIR / DISCARD',
  `check_memo` VARCHAR(200) NULL  COMMENT '점검 비고',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '신청 일시',
  PRIMARY KEY (`rental_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='대여';

-- return_alert : 반납 알림 신청 (쉐어)
DROP TABLE IF EXISTS `return_alert`;
CREATE TABLE `return_alert` (
  `alert_no` INT NOT NULL AUTO_INCREMENT  COMMENT '신청 번호',
  `product_no` INT NOT NULL  COMMENT '대상 제품',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '신청한 이용자',
  `done_yn` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '처리 완료 여부 Y/N. 중복 발송을 막는다',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '신청 일시',
  PRIMARY KEY (`alert_no`),
  UNIQUE KEY `uq_return_alert_product_no_member_id` (`product_no`, `member_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='반납 알림 신청';

-- board_category : 게시글 분류 (마스터 데이터)
--  ★ 화면에 글자를 박아 두지 않는다. 분류를 바꾸거나 이름을 고칠 때
--    표 한 줄만 고치면 모든 화면이 따라 바뀐다.
--  ★ 이 표가 비면 커뮤니티가 통째로 안 돌아가므로 기본 네 줄을 여기서 같이 넣는다.
DROP TABLE IF EXISTS `board_category`;
CREATE TABLE `board_category` (
  `category` VARCHAR(10) NOT NULL  COMMENT '분류 코드',
  `cat_name` VARCHAR(20) NOT NULL  COMMENT '화면에 보일 이름',
  `cat_desc` VARCHAR(100) NULL  COMMENT '커뮤니티 홈 카드에 적을 설명',
  `use_yn` CHAR(1) NOT NULL DEFAULT 'Y'  COMMENT '사용 여부 Y/N. N 이면 화면에서 감춘다',
  `sort_no` INT NOT NULL  COMMENT '화면에 보일 순서',
  PRIMARY KEY (`category`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='게시글 분류';

INSERT INTO `board_category` (`category`, `cat_name`, `cat_desc`, `use_yn`, `sort_no`) VALUES
('QNA',    '질문',        '돌봄이나 복지용구에 대해<br>궁금한 것을 물어보세요', 'Y', 1),
('STORY',  '겪은 이야기', '돌봄을 하면서 알게 된 것을<br>나눠 주세요',          'Y', 2),
('INFO',   '정보',        '제도, 지원금, 기관 정보를<br>모아 둡니다',           'Y', 3),
('REVIEW', '물품 후기',   '복지용구를 실제로 써 보신<br>이야기입니다',          'Y', 4);

-- board : 게시글 (커뮤니티)
DROP TABLE IF EXISTS `board`;
CREATE TABLE `board` (
  `board_no` INT NOT NULL AUTO_INCREMENT  COMMENT '게시글 번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '작성자. 이용자만 작성할 수 있다',
  `category` VARCHAR(10) NOT NULL  COMMENT '분류 코드. 목록은 board_category 표를 본다 (fk_board_category)',
  `title` VARCHAR(100) NOT NULL  COMMENT '제목',
  `content` TEXT NOT NULL  COMMENT '내용',
  `gu` VARCHAR(20) NULL  COMMENT '작성 시점의 작성자 구. 우리 동네 필터에 쓴다',
  `rental_no` INT NULL  COMMENT '인증 후기일 때 연결된 대여 건 (CMU-13)',
  `satisfaction` TINYINT NULL  COMMENT '인증 후기의 만족도 1~5',
  `agency_no` INT NULL  COMMENT '기관에 한 질문일 때 그 기관 (CMU-14). 일반 글이면 NULL',
  `status` VARCHAR(10) NOT NULL DEFAULT 'NORMAL'  COMMENT 'NORMAL / OPEN / SOLVED / PINNED / HIDDEN(신고로 숨김) / DELETED(작성자가 지움)',
  `hit` INT NOT NULL DEFAULT 0  COMMENT '조회수',
  `pick_answer_no` INT NULL  COMMENT '채택된 답변 번호 (CMU-08)',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '작성 일시',
  PRIMARY KEY (`board_no`),
  UNIQUE KEY `uq_board_rental_no` (`rental_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='게시글';

-- answer : 답변 (커뮤니티)
DROP TABLE IF EXISTS `answer`;
CREATE TABLE `answer` (
  `answer_no` INT NOT NULL AUTO_INCREMENT  COMMENT '답변 번호',
  `board_no` INT NOT NULL  COMMENT '질문 게시글 번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '작성자. 이용자·돌보미·기관 모두 가능',
  `content` TEXT NOT NULL  COMMENT '답변 내용',
  `ref_board_no` INT NULL  COMMENT '첨부한 본인 인증 후기 글 번호 (CMU-16)',
  `pick_yn` CHAR(1) NOT NULL DEFAULT 'N'  COMMENT '채택 여부 Y/N',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '작성 일시',
  PRIMARY KEY (`answer_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='답변';

-- comment : 댓글 (커뮤니티)
DROP TABLE IF EXISTS `comment`;
CREATE TABLE `comment` (
  `comment_no` INT NOT NULL AUTO_INCREMENT  COMMENT '댓글 번호',
  `target_kind` VARCHAR(10) NOT NULL  COMMENT 'BOARD(게시글) / ANSWER(답변)',
  `target_no` INT NOT NULL  COMMENT '대상 번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '작성자',
  `content` VARCHAR(500) NOT NULL  COMMENT '댓글 내용',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '작성 일시',
  PRIMARY KEY (`comment_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='댓글';

-- board_tag : 게시글 태그 (커뮤니티)
DROP TABLE IF EXISTS `board_tag`;
CREATE TABLE `board_tag` (
  `board_no` INT NOT NULL  COMMENT '게시글 번호',
  `tag_code` VARCHAR(10) NOT NULL  COMMENT '태그 코드',
  PRIMARY KEY (`board_no`, `tag_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='게시글 태그';

-- helpful : 도움됐어요 (커뮤니티)
DROP TABLE IF EXISTS `helpful`;
CREATE TABLE `helpful` (
  `target_kind` VARCHAR(10) NOT NULL  COMMENT 'BOARD / ANSWER',
  `target_no` INT NOT NULL  COMMENT '대상 번호',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '누른 회원',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '등록 일시',
  PRIMARY KEY (`target_kind`, `target_no`, `member_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='도움됐어요';

-- report : 신고 (커뮤니티)
DROP TABLE IF EXISTS `report`;
CREATE TABLE `report` (
  `report_no` INT NOT NULL AUTO_INCREMENT  COMMENT '신고 번호',
  `target_kind` VARCHAR(10) NOT NULL DEFAULT 'BOARD'  COMMENT 'BOARD(게시글) / AGENCY(기관) / LINK(매칭 상대)',
  `target_no` INT NOT NULL  COMMENT '신고 대상 번호. target_kind 에 따라 board_no · agency_no · link_no 를 가리킨다',
  `member_id` VARCHAR(20) NOT NULL  COMMENT '신고한 회원',
  `reason` VARCHAR(200) NULL  COMMENT '신고 사유',
  `process_result` VARCHAR(10) NOT NULL DEFAULT 'WAIT'  COMMENT 'WAIT(미처리) / HIDE(숨김) / WARN(경고) / PASS(문제없음)',
  `process_date` DATETIME NULL  COMMENT '관리자가 처리한 일시. 미처리면 비어 있다',
  `reg_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP  COMMENT '신고 일시',
  PRIMARY KEY (`report_no`),
  UNIQUE KEY `uq_report_target` (`target_kind`, `target_no`, `member_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='신고';


-- site_text : 화면 안내 문구 (마스터 데이터, 10월 6일 추가)
--  ★ 강사님 지시 : 바뀔 수 있는 글자는 JSP 에 박아 두지 않는다. 관리자가 화면에서 직접 고친다.
--    JSP 에는 문구 이름(text_key)만 적고, 관리자로 들어가면 문구 옆의 연필로 고친다.
--  ★ 이 표가 비면 화면의 안내 문구가 비어 보이므로 처음 문구를 여기서 같이 넣는다
--    (board_category 와 같은 방식). 처음 문구는 원래 화면에 박혀 있던 글자 그대로다.
--  ★ 문구가 늘어도 줄(INSERT)만 늘어난다. 표 구조는 바꿀 일이 없다.
DROP TABLE IF EXISTS `site_text`;
CREATE TABLE `site_text` (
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

INSERT INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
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

-- 메인 · 커뮤니티 홈 · 통합 검색 (10월 6일 추가)
INSERT INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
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

-- 요청서 작성 · 추천 목록 · 마이페이지 · 주소 찾기 (10월 7일 추가)
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('care.requestform.head.title', 'care/requestform', '맨 위 제목 (새로 쓸 때)', '돌봄 요청서 작성', 'N', 1),
('care.requestform.head.title.edit', 'care/requestform', '맨 위 제목 (고칠 때)', '돌봄 요청서 고치기', 'N', 2),
('care.requestform.head.desc', 'care/requestform', '맨 위 설명 (새로 쓸 때)', '돌봄 대상과 필요한 도움, 일정을 입력하면 조건에 맞는 돌보미를 추천해드려요. 기타 입력은 돌보미에게 그대로 전달됩니다.', 'N', 3),
('care.requestform.head.desc.edit', 'care/requestform', '맨 위 설명 (고칠 때)', '고친 내용으로 추천을 다시 계산합니다. 매칭이 확정되기 전까지만 고치실 수 있어요.', 'N', 4),
('care.requestform.target.title', 'care/requestform', '1. 돌봄 대상 — 제목', '돌봄 대상', 'N', 5),
('care.requestform.help.title', 'care/requestform', '2. 필요한 도움 — 제목', '필요한 도움', 'N', 6),
('care.requestform.schedule.title', 'care/requestform', '3. 지역과 일정 — 제목', '지역과 일정', 'N', 7),
('care.requestform.cond.title', 'care/requestform', '4. 희망 조건 — 제목', '희망 조건', 'N', 8),
('care.requestform.situation.title', 'care/requestform', '5. 상황 설명 — 제목', '상황 설명', 'N', 9),
('care.requestform.offer.title', 'care/requestform', '6. 제안 받기 설정 — 제목', '제안 받기 설정', 'N', 10),
('care.requestform.help.sub', 'care/requestform', '2. 필요한 도움 — 제목 옆 안내', '복수 선택 · 대상에 따라 항목이 달라져요', 'N', 11),
('care.requestform.help.hint', 'care/requestform', '2. 필요한 도움 — 아래 안내', '먼저 대상 구분을 선택하면 관련 항목이 표시됩니다.', 'N', 12),
('care.requestform.situation.sub', 'care/requestform', '5. 상황 설명 — 제목 옆 안내', '돌보미에게 그대로 전달돼요', 'N', 13),
('care.requestform.suggest.title', 'care/requestform', '자동 제안 태그 — 제목', '자동 제안 상황 태그', 'N', 14),
('care.requestform.suggest.desc', 'care/requestform', '자동 제안 태그 — 제목 옆 안내', '— 클릭하면 확정 태그에 추가돼요', 'N', 15),
('care.requestform.manual.title', 'care/requestform', '태그 목록에서 고르기 — 제목', '목록에서 고르기', 'N', 16),
('care.requestform.manual.hint', 'care/requestform', '태그 목록에서 고르기 — 안내', '고르신 대상에 맞는 태그만 보여드립니다. 눌러서 넣고 빼실 수 있어요. 넣은 태그에는 [[✓]] 가 붙습니다.', 'N', 17),
('care.requestform.offer.label', 'care/requestform', '6. 제안 받기 — 켜고 끄는 항목', '돌보미의 먼저 제안 받기', 'N', 18),
('care.requestform.offer.desc', 'care/requestform', '6. 제안 받기 — 설명', '꺼두면 추천·검색에는 노출되지만 제안은 받지 않고, 내가 먼저 연락한 돌보미와만 대화할 수 있어요.', 'N', 19),
('care.requestform.flow.title', 'care/requestform', '오른쪽 — 매칭 진행 순서 제목', '매칭 진행 순서', 'N', 20),
('care.requestform.flow.1', 'care/requestform', '오른쪽 — 진행 순서 1 이름', '요청서 작성', 'N', 21),
('care.requestform.flow.1.desc', 'care/requestform', '오른쪽 — 진행 순서 1 설명', '지금 이 단계예요', 'N', 22),
('care.requestform.flow.2', 'care/requestform', '오른쪽 — 진행 순서 2 이름', '상황 태그 확인', 'N', 23),
('care.requestform.flow.2.desc', 'care/requestform', '오른쪽 — 진행 순서 2 설명', '자동 제안 태그를 확정해요', 'N', 24),
('care.requestform.flow.3', 'care/requestform', '오른쪽 — 진행 순서 3 이름', '돌보미 추천', 'N', 25),
('care.requestform.flow.3.desc', 'care/requestform', '오른쪽 — 진행 순서 3 설명', '점수순 상위 10건 추천', 'N', 26),
('care.requestform.flow.4', 'care/requestform', '오른쪽 — 진행 순서 4 이름', '문의·돌봄 요청', 'N', 27),
('care.requestform.flow.4.desc', 'care/requestform', '오른쪽 — 진행 순서 4 설명', '대화방에서 조율해요', 'N', 28),
('care.requestform.flow.5', 'care/requestform', '오른쪽 — 진행 순서 5 이름', '매칭 확정', 'N', 29),
('care.requestform.flow.5.desc', 'care/requestform', '오른쪽 — 진행 순서 5 설명', '수락 시 연락처가 공개돼요', 'N', 30),
('care.requestform.summary.title', 'care/requestform', '오른쪽 — 입력 요약 제목', '입력 요약', 'N', 31),
('care.requestform.notice', 'care/requestform', '오른쪽 — 아래 안내', '요청서를 등록하면 승인·활동 중이며 조건에 맞는 돌보미를 대상으로 추천이 계산돼요. 이후 프로필 수정이나 돌보미 승인 상태 변경 시 추천 결과는 자동으로 갱신됩니다.', 'N', 32),
('care.recommend.crumb', 'care/recommend', '맨 위 길 표시', '추천 돌보미', 'N', 1),
('care.recommend.head.title', 'care/recommend', '맨 위 제목', '이 요청에 맞는 돌보미', 'N', 2),
('care.recommend.head.desc', 'care/recommend', '맨 위 설명', '요청서에 적으신 조건과 얼마나 맞는지 100점으로 계산했습니다. 점수 아래에 이유를 함께 적었습니다.', 'N', 3),
('care.recommend.limit.max', 'care/recommend', '문의 한도 — 최대 인원 ({n} 은 인원)', '한 요청서에서 동시에 문의할 수 있는 돌보미는 [[최대 {n}명]]입니다.', 'N', 4),
('care.recommend.limit.now', 'care/recommend', '문의 한도 — 지금 대화 중 ({n} 은 인원)', '지금 [[{n}명]]과 대화 중입니다.', 'N', 5),
('care.recommend.limit.full', 'care/recommend', '문의 한도 — 꽉 찼을 때', '더 문의하시려면 기존 대화를 하나 끝내 주세요.', 'N', 6),
('care.recommend.none.title', 'care/recommend', '추천 0명 — 제목', '조건에 맞는 돌보미를 아직 찾지 못했습니다', 'N', 7),
('care.recommend.none.desc', 'care/recommend', '추천 0명 — 설명', '요청하신 요일과 시각에 맞출 수 있는 분이 지금은 없습니다.\n아래를 조금 넓히시면 찾을 수 있습니다.', 'Y', 8),
('care.recommend.none.tips', 'care/recommend', '추천 0명 — 넓혀 볼 조건 (한 줄에 하나)', '· [[요일]]을 줄여 보세요 — 요청 요일의 절반 이상 가능한 분만 추천합니다\n· [[시각]]을 넓혀 보세요 — 요청 시간의 절반 이상 겹치는 분만 추천합니다\n· [[지역]]을 옆 구까지 넓혀 보세요\n· [[필요한 도움]]에서 꼭 필요하지 않은 항목을 빼 보세요', 'Y', 9),
('care.recommend.req.title', 'care/recommend', '오른쪽 — 요청서 내용 제목', '요청서 내용', 'N', 10),
('care.recommend.sit.title', 'care/recommend', '오른쪽 — 많이 빌리는 용품 제목', '이 상황에서 많이 빌리는 용품', 'N', 11),
('care.recommend.sit.none', 'care/recommend', '오른쪽 — 많이 빌리는 용품 없을 때', '아직 모을 만한 대여 기록이 없습니다.', 'N', 12),
('care.recommend.sit.none.tag', 'care/recommend', '오른쪽 — 용품 없을 때 덧붙임 (상황 태그가 없을 때)', '요청서에 상황 태그를 적으시면 보여 드립니다.', 'N', 13),
('care.recommend.sit.desc', 'care/recommend', '오른쪽 — 많이 빌리는 용품 설명', '같은 상황 태그를 적으신 분들이 실제로 빌린 용품입니다. 부산 전체 기준입니다.', 'N', 14),
('care.recommend.bars.title', 'care/recommend', '오른쪽 — 점수 설명 제목', '점수는 이렇게 매깁니다', 'N', 15),
('care.recommend.bars.desc', 'care/recommend', '오른쪽 — 점수 설명 위 안내', '요청서를 고치시면 점수가 다시 계산됩니다.', 'N', 16),
('care.recommend.bars.note', 'care/recommend', '오른쪽 — 점수 설명 아래 안내', '일정은 요청 시간 중 돌보미가 가능한 시간이 차지하는 비율로 계산합니다. 자정을 넘는 야간 돌봄도 맞게 계산됩니다.', 'N', 17),
('mypage.head.title', 'mypage', '맨 위 제목', '마이페이지', 'N', 1),
('mypage.head.desc', 'mypage', '맨 위 설명', '내 요청서와 매칭, 대여 내역, 돌봄 프로필과 회원 정보를 관리합니다.', 'N', 2),
('mypage.info.title', 'mypage', '회원 정보 — 제목', '회원 정보', 'N', 3),
('mypage.info.desc', 'mypage', '회원 정보 — 설명', '아이디와 회원 유형은 바꿀 수 없습니다.', 'N', 4),
('mypage.info.zip.note', 'mypage', '회원 정보 — 새 주소를 고른 뒤 안내', '새 주소를 골랐습니다. 상세 주소를 확인하신 뒤 저장을 눌러 주세요.', 'N', 5),
('mypage.info.grade.note', 'mypage', '회원 정보 — 장기요양등급 안내', '표시해 두시면 용품을 찾으실 때 급여가 적용되는 기관을 먼저 보여 드립니다. 이 항목은 동의하신 경우에만 저장됩니다.', 'N', 6),
('mypage.pw.title', 'mypage', '비밀번호 바꾸기 — 제목', '비밀번호 바꾸기', 'N', 7),
('mypage.leave.title', 'mypage', '회원 탈퇴 — 제목', '회원 탈퇴', 'N', 8),
('mypage.leave.desc', 'mypage', '회원 탈퇴 — 설명', '진행 중인 매칭이나 대여(승인 대기·수령 대기·대여 중·연체)가 있으면 탈퇴하실 수 없습니다. 쓰신 글과 후기는 남고, 작성자는 "탈퇴한 회원" 으로 보입니다.', 'N', 9),
('mypage.profile.target.title', 'mypage', '돌봄 프로필 — 돌봄이 필요한 분 제목', '돌봄이 필요한 분', 'N', 10),
('mypage.profile.target.desc', 'mypage', '돌봄 프로필 — 돌봄이 필요한 분 설명', '여러 분을 고를 수 있습니다. 커뮤니티 홈의 맞춤 글과 돌보미 추천에 쓰입니다.', 'N', 11),
('mypage.profile.gu.title', 'mypage', '돌봄 프로필 — 활동 지역 제목', '활동 지역', 'N', 12),
('mypage.profile.gu.desc', 'mypage', '돌봄 프로필 — 활동 지역 설명', '돌보미 추천과 용품 찾기의 기본 지역입니다. 부산광역시 안에서 고릅니다.', 'N', 13),
('mypage.profile.tag.title', 'mypage', '돌봄 프로필 — 관심 태그 제목', '관심 태그', 'N', 14),
('mypage.profile.tag.desc', 'mypage', '돌봄 프로필 — 관심 태그 설명', '고른 태그의 글이 커뮤니티 홈에 먼저 나옵니다. 알림을 끈 태그도 커뮤니티 홈에는 그대로 반영됩니다.', 'N', 15),
('mypage.profile.alarm.label', 'mypage', '돌봄 프로필 — 알림 받기 안내', '알림 받기 — 이 태그의 새 글이 올라오면 알려 드립니다', 'N', 16),
('mypage.trust.rent.title', 'mypage', '신뢰 등급 — 대여 등급 제목', '대여 신뢰 등급 — 산정 근거', 'N', 17),
('mypage.trust.match.title', 'mypage', '신뢰 등급 — 매칭 등급 제목', '매칭 신뢰 등급 — 산정 근거', 'N', 18),
('mypage.trust.note', 'mypage', '신뢰 등급 — 아래 안내', '등급은 반납 처리, 연체 발생, 매칭 취소·완료 때마다 다시 매겨집니다. 주의 등급은 동시 대여 1건·동시 문의 3명으로 제한되고, 제한 등급은 일정 기간 새 신청을 하실 수 없습니다.', 'N', 19),
('mypage.rental.none', 'mypage', '대여 내역 — 없을 때', '아직 대여하신 물품이 없습니다.', 'N', 20),
('mypage.review.none', 'mypage', '후기 쓸 것 — 없을 때', '후기를 기다리는 건이 없습니다.', 'N', 21),
('mypage.alert.none', 'mypage', '반납 알림 신청 — 없을 때', '알림을 신청한 물품이 없습니다.', 'N', 22),
('mypage.alert.none.desc', 'mypage', '반납 알림 신청 — 없을 때 안내', '빌릴 수 있는 실물이 없을 때 물품 화면에서 반납 알림을 신청하실 수 있습니다.', 'N', 23),
('mypage.answer.none', 'mypage', '내 활동 — 쓴 답변 없을 때', '아직 쓰신 답변이 없습니다.', 'N', 24),
('mypage.comment.none', 'mypage', '내 활동 — 쓴 댓글 없을 때', '아직 쓰신 댓글이 없습니다.', 'N', 25),
('mypage.reply.recent', 'mypage', '내 활동 — 일부만 보일 때 ({n} 은 개수)', '최근 {n}개만 보여 드립니다.', 'N', 26),
('mypage.post.none', 'mypage', '내 활동 — 쓴 글 없을 때', '아직 쓰신 글이 없습니다.', 'N', 27),
('mypage.match.none', 'mypage', '문의·매칭 내역 — 없을 때', '아직 문의하거나 제안받은 돌보미가 없습니다.', 'N', 28),
('mypage.match.none.desc', 'mypage', '문의·매칭 내역 — 없을 때 안내', '요청서의 추천 목록에서 돌보미에게 문의하실 수 있습니다.', 'N', 29),
('mypage.request.none', 'mypage', '내 요청서 — 없을 때', '아직 쓰신 요청서가 없습니다.\n요청서를 쓰시면 조건에 맞는 돌보미를 점수 순으로 찾아 드립니다.', 'Y', 30),
('member.zipcode.title', 'member/zipcode', '맨 위 제목', '주소 찾기', 'N', 1),
('member.zipcode.desc', 'member/zipcode', '맨 위 설명', '동 이름을 적고 찾기를 누르신 뒤, 목록에서 고르시면 됩니다.\n케어쉐어는 부산광역시 안에서만 이용하실 수 있습니다.', 'Y', 2),
('member.zipcode.before', 'member/zipcode', '찾기 전 안내', '동 이름을 적어 주세요.\n예를 들어 "좌동" 처럼 적으시면 됩니다.', 'Y', 3),
('member.zipcode.none', 'member/zipcode', '찾은 주소가 없을 때', '찾으시는 주소가 없습니다.\n동 이름만 적어 보세요. 예 : 좌동\n케어쉐어는 부산 안에서만 이용하실 수 있습니다.', 'Y', 4);

-- 로그인 · 회원가입 (10월 7일 추가, 관리자 "문구 수정" 탭에서 고친다)
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('member.login.title', 'member/login', '제목', '로그인', 'N', 1),
('member.login.desc', 'member/login', '제목 아래 인사', '케어쉐어에 오신 것을 환영합니다.', 'N', 2),
('member.login.joined', 'member/login', '가입을 마치고 왔을 때 안내', '가입이 끝났습니다. 로그인해 주세요.', 'N', 3),
('member.login.join.ask', 'member/login', '회원가입 링크 앞 문구', '아직 회원이 아니신가요?', 'N', 4),
('member.join.head.title', 'member/join', '맨 위 제목', '회원가입', 'N', 1),
('member.join.head.desc', 'member/join', '맨 위 설명', '가입 유형에 따라 쓰실 수 있는 기능이 달라집니다.', 'N', 2),
('member.join.type.title', 'member/join', '가입 유형 — 제목', '어떤 분이신가요?', 'N', 3),
('member.join.type.desc', 'member/join', '가입 유형 — 설명', '가입 후에는 바꿀 수 없습니다. 기관은 관리자 승인 뒤에 쓰실 수 있습니다.', 'N', 4),
('member.join.type.user', 'member/join', '가입 유형 — 보호자 설명', '돌봄이 필요한\n가족이 있어요', 'Y', 5),
('member.join.type.caregiver', 'member/join', '가입 유형 — 돌보미 설명', '돌봄 일을\n하고 싶어요', 'Y', 6),
('member.join.type.agency', 'member/join', '가입 유형 — 기관 설명', '복지용구를\n빌려드려요', 'Y', 7),
('member.join.account.title', 'member/join', '계정 정보 — 제목', '계정 정보', 'N', 8),
('member.join.contact.title', 'member/join', '연락처와 주소 — 제목', '연락처와 주소', 'N', 9),
('member.join.addr.note', 'member/join', '연락처와 주소 — 주소 아래 안내', '부산광역시 안의 주소만 가입할 수 있습니다.', 'N', 10),
('member.join.target.title', 'member/join', '보호자 — 돌봄이 필요한 분 제목', '돌봄이 필요한 분', 'N', 11),
('member.join.target.desc', 'member/join', '보호자 — 돌봄이 필요한 분 설명', '여러 분을 고를 수 있습니다. 지금 고르지 않으셔도 마이페이지에서 정하실 수 있습니다.', 'N', 12),
('member.join.cg.title', 'member/join', '돌보미 — 제목', '돌보미 프로필', 'N', 13),
('member.join.cg.desc', 'member/join', '돌보미 — 설명', '가입을 마치면 바로 돌보미 등록 화면으로 넘어갑니다.', 'N', 14),
('member.join.cg.note', 'member/join', '돌보미 — 다음 화면 안내', '가능한 요일과 시각, 할 수 있는 일, 활동 지역, 자격증을 그 화면에서 받습니다. 등록을 마치셔야 보호자에게 추천됩니다.', 'N', 15),
('member.join.agency.title', 'member/join', '기관 — 제목', '기관 정보', 'N', 16),
('member.join.agency.desc', 'member/join', '기관 — 설명', '가입을 마치면 기관 등록 화면으로 넘어갑니다. 관리자 승인 뒤에 물품을 올리실 수 있습니다.', 'N', 17),
('member.join.agency.note', 'member/join', '기관 — 다음 화면 안내', '사업자등록번호, 기관 주소, 운영 시간, 사업자등록증 사본을 그 화면에서 받습니다.', 'N', 18),
('member.join.agree', 'member/join', '약관 동의 문구', '이용약관과 개인정보 처리방침에 동의합니다. 매칭이 확정되기 전에는 실명과 연락처가 상대방에게 보이지 않습니다.', 'N', 19);


-- ════════ 2. 외래키 ════════
-- ON DELETE 를 지정하지 않는다(기본 RESTRICT). 삭제는 상태 컬럼으로 처리한다.
ALTER TABLE `member_option` ADD CONSTRAINT `fk_member_option_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `member_option` ADD CONSTRAINT `fk_member_option_tag_code` FOREIGN KEY (`tag_code`) REFERENCES `tag`(`tag_code`);
ALTER TABLE `alarm` ADD CONSTRAINT `fk_alarm_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `caregiver` ADD CONSTRAINT `fk_caregiver_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `caregiver_option` ADD CONSTRAINT `fk_caregiver_option_member_id` FOREIGN KEY (`member_id`) REFERENCES `caregiver`(`member_id`);
ALTER TABLE `caregiver_option` ADD CONSTRAINT `fk_caregiver_option_tag_code` FOREIGN KEY (`tag_code`) REFERENCES `tag`(`tag_code`);
ALTER TABLE `job_post` ADD CONSTRAINT `fk_job_post_member_id` FOREIGN KEY (`member_id`) REFERENCES `caregiver`(`member_id`);
ALTER TABLE `care_request` ADD CONSTRAINT `fk_care_request_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `care_request` ADD CONSTRAINT `fk_care_request_caregiver_id` FOREIGN KEY (`caregiver_id`) REFERENCES `caregiver`(`member_id`);
ALTER TABLE `request_option` ADD CONSTRAINT `fk_request_option_request_no` FOREIGN KEY (`request_no`) REFERENCES `care_request`(`request_no`);
ALTER TABLE `request_option` ADD CONSTRAINT `fk_request_option_tag_code` FOREIGN KEY (`tag_code`) REFERENCES `tag`(`tag_code`);
ALTER TABLE `recommend` ADD CONSTRAINT `fk_recommend_request_no` FOREIGN KEY (`request_no`) REFERENCES `care_request`(`request_no`);
ALTER TABLE `recommend` ADD CONSTRAINT `fk_recommend_post_no` FOREIGN KEY (`post_no`) REFERENCES `job_post`(`post_no`);
ALTER TABLE `recommend` ADD CONSTRAINT `fk_recommend_caregiver_id` FOREIGN KEY (`caregiver_id`) REFERENCES `caregiver`(`member_id`);
ALTER TABLE `care_link` ADD CONSTRAINT `fk_care_link_request_no` FOREIGN KEY (`request_no`) REFERENCES `care_request`(`request_no`);
ALTER TABLE `care_link` ADD CONSTRAINT `fk_care_link_caregiver_id` FOREIGN KEY (`caregiver_id`) REFERENCES `caregiver`(`member_id`);
ALTER TABLE `chat_message` ADD CONSTRAINT `fk_chat_message_link_no` FOREIGN KEY (`link_no`) REFERENCES `care_link`(`link_no`);
ALTER TABLE `chat_message` ADD CONSTRAINT `fk_chat_message_sender_id` FOREIGN KEY (`sender_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `agency` ADD CONSTRAINT `fk_agency_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `product` ADD CONSTRAINT `fk_product_agency_no` FOREIGN KEY (`agency_no`) REFERENCES `agency`(`agency_no`);
ALTER TABLE `item` ADD CONSTRAINT `fk_item_product_no` FOREIGN KEY (`product_no`) REFERENCES `product`(`product_no`);
ALTER TABLE `rental` ADD CONSTRAINT `fk_rental_item_no` FOREIGN KEY (`item_no`) REFERENCES `item`(`item_no`);
ALTER TABLE `rental` ADD CONSTRAINT `fk_rental_product_no` FOREIGN KEY (`product_no`) REFERENCES `product`(`product_no`);
ALTER TABLE `rental` ADD CONSTRAINT `fk_rental_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `return_alert` ADD CONSTRAINT `fk_return_alert_product_no` FOREIGN KEY (`product_no`) REFERENCES `product`(`product_no`);
ALTER TABLE `return_alert` ADD CONSTRAINT `fk_return_alert_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `board` ADD CONSTRAINT `fk_board_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `upload_file` ADD CONSTRAINT `fk_upload_file_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `board` ADD CONSTRAINT `fk_board_category` FOREIGN KEY (`category`) REFERENCES `board_category`(`category`);
ALTER TABLE `board` ADD CONSTRAINT `fk_board_rental_no` FOREIGN KEY (`rental_no`) REFERENCES `rental`(`rental_no`);
ALTER TABLE `board` ADD CONSTRAINT `fk_board_agency_no` FOREIGN KEY (`agency_no`) REFERENCES `agency`(`agency_no`);
ALTER TABLE `answer` ADD CONSTRAINT `fk_answer_board_no` FOREIGN KEY (`board_no`) REFERENCES `board`(`board_no`);
ALTER TABLE `answer` ADD CONSTRAINT `fk_answer_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `comment` ADD CONSTRAINT `fk_comment_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
ALTER TABLE `board_tag` ADD CONSTRAINT `fk_board_tag_board_no` FOREIGN KEY (`board_no`) REFERENCES `board`(`board_no`);
ALTER TABLE `board_tag` ADD CONSTRAINT `fk_board_tag_tag_code` FOREIGN KEY (`tag_code`) REFERENCES `tag`(`tag_code`);
ALTER TABLE `helpful` ADD CONSTRAINT `fk_helpful_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);
-- report 는 대상이 board · agency · care_link 세 표로 갈려서 한 칸에 외래키를 걸 수 없다.
--   comment · helpful 도 같은 이유로 외래키 없이 target_kind + target_no 로 간다.
--   대상이 실제로 있는지는 신고 폼(community/report.jsp)이 확인한다.
ALTER TABLE `report` ADD CONSTRAINT `fk_report_member_id` FOREIGN KEY (`member_id`) REFERENCES `member`(`member_id`);


-- ════════ 3. 인덱스 ════════
-- 데이터를 넣은 뒤 만드는 편이 빠르므로 스크립트 맨 뒤에 둔다.
CREATE INDEX `idx_cgv_active` ON `caregiver` (`approve_status`, `active_yn`);  -- 후보 필터링 1단계 (MAT-04)
CREATE INDEX `idx_cgvopt` ON `caregiver_option` (`member_id`, `kind`);  -- 대상·업무·지역·경험 비교
CREATE INDEX `idx_cgvopt_tag` ON `caregiver_option` (`tag_code`, `kind`);  -- 상황 경험이 있는 돌보미 집계 (6.5)
CREATE INDEX `idx_req_status` ON `care_request` (`status`, `gu`);  -- 모집 중 요청서 검색 (CGV-08)
CREATE INDEX `idx_req_member` ON `care_request` (`member_id`, `status`);  -- 나의 돌봄 요청 (MYP-09)
CREATE INDEX `idx_req_cgv` ON `care_request` (`caregiver_id`, `status`);  -- 돌보미 매칭 이력과 평점 집계
CREATE INDEX `idx_reqopt` ON `request_option` (`request_no`, `kind`);  -- 업무 일치·상황 경험 점수
CREATE INDEX `idx_post_status` ON `job_post` (`status`, `start_date`);  -- 구직 중 공고 검색
CREATE INDEX `idx_rec_req` ON `recommend` (`request_no`, `score`);  -- 추천 돌보미 점수순 조회 (MAT-05)
CREATE INDEX `idx_rec_post` ON `recommend` (`post_no`, `score`);  -- 추천 요청서 점수순 조회 (CGV-04)
CREATE INDEX `idx_link_cgv` ON `care_link` (`caregiver_id`, `status`);  -- 돌보미 매칭 관리 (MYP-10)
CREATE INDEX `idx_msg_link` ON `chat_message` (`link_no`, `reg_date`);  -- 대화방 메시지 조회
CREATE INDEX `idx_alarm` ON `alarm` (`member_id`, `read_yn`);  -- 미확인 알림 개수 (NTF-03)
CREATE INDEX `idx_prod_search` ON `product` (`category`, `item_name`);  -- 물품 검색 (SCH-01)
CREATE INDEX `idx_item` ON `item` (`product_no`, `status`);  -- 대여 가능 수량 계산
CREATE INDEX `idx_rental_member` ON `rental` (`member_id`, `status`);  -- 대여 내역 (MYP-01)
CREATE INDEX `idx_rental_due` ON `rental` (`status`, `due_date`);  -- 연체 일괄 갱신 (ADM-08)
CREATE INDEX `idx_board_list` ON `board` (`category`, `status`, `reg_date`);  -- 게시글 목록 (CMU-02)
CREATE INDEX `idx_board_gu` ON `board` (`gu`, `reg_date`);  -- 우리 동네 필터 (6.7)
CREATE INDEX `idx_btag` ON `board_tag` (`tag_code`);  -- 태그 탐색 (CMU-11)
CREATE INDEX `idx_answer` ON `answer` (`board_no`, `pick_yn`);  -- 답변 목록과 채택 표시
CREATE INDEX `idx_comment` ON `comment` (`target_kind`, `target_no`);  -- 댓글 조회
CREATE INDEX `idx_file` ON `upload_file` (`use_kind`, `target_no`);  -- 사진 조회
CREATE INDEX `idx_zip_area3` ON `zipcode` (`area3`);  -- 도로명 검색 (MEM-03)

SET FOREIGN_KEY_CHECKS = 1;

-- 끝. 시연 데이터는 data.sql 을 이어서 실행한다.
