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
('main.qna.none',           'index', 'COMMUNITY 칸 — 질문 없을 때',   '댓글을 기다리는 질문이 없습니다.', 'N', 23),
('main.cmu.title',          'index', '커뮤니티 안내 — 제목',          '커뮤니티에서 함께 나눠요', 'N', 24),
('main.cmu.desc',           'index', '커뮤니티 안내 — 설명',          '돌봄 경험과 정보를 나누고 필요한 서비스로 바로 이어질 수 있어요.', 'N', 25),
('main.cmu.info.title',     'index', '커뮤니티 안내 — 돌봄 정보 제목', '돌봄 정보', 'N', 26),
('main.cmu.info.desc',      'index', '커뮤니티 안내 — 돌봄 정보 설명', '돌봄을 시작하면서 궁금했던 이야기와 실제 경험을 확인해보세요.', 'N', 27),
('main.cmu.review.title',   'index', '커뮤니티 안내 — 용품 후기 제목', '용품 후기', 'N', 28),
('main.cmu.review.desc',    'index', '커뮤니티 안내 — 용품 후기 설명', '실제로 대여하고 사용한 용품에 대한 인증 후기를 확인해보세요.', 'N', 29),
('main.cmu.qna.title',      'index', '커뮤니티 안내 — 질문과 답변 제목', '질문과 답변', 'N', 30),
('main.cmu.qna.desc',       'index', '커뮤니티 안내 — 질문과 답변 설명', '궁금한 내용을 질문하고 다른 이용자의 댓글로 도움을 받아보세요.', 'N', 31),
('community.home.head.title',   'community/home', '맨 위 제목',              '커뮤니티', 'N', 1),
('community.home.head.desc',    'community/home', '맨 위 설명',              '돌봄을 겪은 분들의 이야기가 모입니다. 궁금한 것을 물어보시고, 겪어 보신 것을 나눠 주세요.', 'N', 2),
('community.home.mine.title',   'community/home', '맞춤 글 — 제목',          '내 돌봄 상황에 맞춘 글', 'N', 3),
('community.home.mine.note',    'community/home', '맞춤 글 — 설명',          '마이페이지의 돌봄 프로필에서 고른 대상과 관심 태그로 골랐습니다.', 'N', 4),
('community.home.recent.title', 'community/home', '최근 글 — 제목',          '최근 글', 'N', 5),
('community.home.recent.note',  'community/home', '최근 글 — 프로필 없을 때 안내', '마이페이지에서 돌봄 대상과 관심 태그를 정하시면 상황에 맞는 글을 먼저 보여 드립니다.', 'N', 6),
('community.home.hot.title',    'community/home', '도움이 됐던 글 — 제목',   '도움이 됐던 글', 'N', 7),
('community.home.noans.title',  'community/home', '답변 기다리는 질문 — 제목', '댓글을 기다리는 질문', 'N', 8),
('community.home.empty',        'community/home', '목록에 글이 없을 때',     '아직 글이 없습니다.', 'N', 9),
('community.home.write.title',  'community/home', '글쓰기 — 제목',           '글쓰기', 'N', 10),
('community.home.write.note',   'community/home', '글쓰기 — 안내',           '질문에 답해서 채택되면 신뢰 점수가 올라가고, 돌보미 추천 점수에도 반영됩니다.', 'N', 11),
('community.home.tag.title',    'community/home', '상황으로 찾기 — 제목',    '상황으로 찾기', 'N', 12),
('community.home.tag.note',     'community/home', '상황으로 찾기 — 안내',    '태그를 누르시면 같은 상황의 [[열린 요청서]]와 [[관련 복지용구]]도 함께 보실 수 있습니다.', 'N', 13),
('community.home.rank.title',   'community/home', '답변 많이 하신 분 — 제목', '이번 주 질문에 댓글을 많이 다신 분', 'N', 14),
('community.home.rank.none',    'community/home', '답변 많이 하신 분 — 없을 때', '이번 주에는 아직 질문에 달린 댓글이 없습니다.', 'N', 15),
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
('mypage.answer.none', 'mypage', '내 활동 — 쓴 답변 없을 때', '아직 질문에 쓰신 댓글이 없습니다.', 'N', 24),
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
('member.join.target.desc', 'member/join', '보호자 — 돌봄이 필요한 분 설명', '한 분 이상 골라 주세요. 여러 분을 고를 수 있고, 가입 뒤 마이페이지에서 바꾸실 수 있습니다.', 'N', 12),
('member.join.cg.title', 'member/join', '돌보미 — 제목', '돌보미 프로필', 'N', 13),
('member.join.cg.desc', 'member/join', '돌보미 — 설명', '가입을 마치면 바로 돌보미 등록 화면으로 넘어갑니다.', 'N', 14),
('member.join.cg.note', 'member/join', '돌보미 — 다음 화면 안내', '가능한 요일과 시각, 할 수 있는 일, 활동 지역, 자격증을 그 화면에서 받습니다. 등록을 마치셔야 보호자에게 추천됩니다.', 'N', 15),
('member.join.agency.title', 'member/join', '기관 — 제목', '기관 정보', 'N', 16),
('member.join.agency.desc', 'member/join', '기관 — 설명', '가입을 마치면 기관 등록 화면으로 넘어갑니다. 관리자 승인 뒤에 물품을 올리실 수 있습니다.', 'N', 17),
('member.join.agency.note', 'member/join', '기관 — 다음 화면 안내', '사업자등록번호, 기관 주소, 운영 시간, 사업자등록증 사본을 그 화면에서 받습니다.', 'N', 18),
('member.join.agree', 'member/join', '약관 동의 문구', '이용약관과 개인정보 처리방침에 동의합니다. 매칭이 확정되기 전에는 실명과 연락처가 상대방에게 보이지 않습니다.', 'N', 19),
('member.join.grade.title', 'member/join', '보호자 — 장기요양등급 제목', '장기요양등급 (선택)', 'N', 20),
('member.join.grade.check', 'member/join', '보호자 — 장기요양등급 고르는 칸 문구', '장기요양등급을 받았고, 이 정보를 저장하는 데 동의합니다.', 'N', 21),
('member.join.grade.note', 'member/join', '보호자 — 장기요양등급 안내', '고르시면 용품을 찾으실 때 급여가 적용되는 기관을 먼저 보여 드립니다. 고르지 않으면 저장하지 않으며, 가입 뒤 마이페이지에서 바꾸실 수 있습니다.', 'N', 22);

-- ── 팀원 화면 문구 (10월 7일 합침) ─────────────────────────────
--  각자 따로 돌리던 sql/site_text_jimin.sql · site_text_hyeyeong.sql · site_text_juhui.sql 의 줄을 여기로 옮겼다.
--  DB 를 table.sql 로 새로 만들면 그 파일들은 따로 돌리지 않아도 된다 (돌려도 INSERT IGNORE 라 겹치지 않는다).
-- 케어 ② (지민) 화면 — sql/site_text_jimin.sql 에서 옮김 (alarm/list 4, member/caregiverjoin 31, care/caregiverlist 6, care/caregiverprofile 21, care/requestlist 5, care/offer 18, care/requestsend 12, care/jobpost 18, care/caregivermypage 19, care/chatlist 7, care/chat 15, care/matchdetail 40, community/list 5, community/write 3)
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('alarm.list.head.title', 'alarm/list', '알림 화면 제목', '알림', 'N', 1),
('alarm.list.head.desc', 'alarm/list', '알림 화면 설명', '매칭, 대여, 커뮤니티에서 온 소식을 한 곳에서 봅니다.', 'N', 2),
('alarm.list.empty', 'alarm/list', '알림 없음 안내', '알림이 없습니다.', 'N', 3),
('alarm.list.return.desc', 'alarm/list', '반납 알림 안내', '반납 알림은 반납일 3일 전, 당일, 그리고 연체된 날에 자동으로 옵니다.\n같은 건에 대해 하루에 두 번 오지 않습니다.', 'Y', 4),
('member.caregiverjoin.head.title', 'member/caregiverjoin', '맨 위 제목 (등록할 때)', '돌보미로 등록하기', 'N', 1),
('member.caregiverjoin.head.title.edit', 'member/caregiverjoin', '맨 위 제목 (고칠 때)', '프로필 고치기', 'N', 2),
('member.caregiverjoin.head.desc', 'member/caregiverjoin', '맨 위 설명 (등록할 때)', '등록하시면 보호자가 조건에 맞는 분을 찾을 때 프로필이 추천됩니다.', 'N', 3),
('member.caregiverjoin.head.desc.edit', 'member/caregiverjoin', '맨 위 설명 (고칠 때)', '가능한 조건과 활동 지역, 희망 금액, 소개를 고칠 수 있습니다. 고치면 추천 결과가 다시 계산됩니다.', 'N', 4),
('member.caregiverjoin.reapply.title', 'member/caregiverjoin', '반려 안내 — 앞부분', '이전 신청이 반려되었습니다.', 'N', 5),
('member.caregiverjoin.reapply.fix', 'member/caregiverjoin', '반려 안내 — 뒷부분', '내용을 고쳐 다시 내 주세요.', 'N', 6),
('member.caregiverjoin.basic.title', 'member/caregiverjoin', '기본 정보 — 제목', '기본 정보', 'N', 7),
('member.caregiverjoin.basic.desc', 'member/caregiverjoin', '기본 정보 — 설명', '회원 정보에서 가져온 값입니다. 여기서 고칠 수 없습니다.', 'N', 8),
('member.caregiverjoin.target.title', 'member/caregiverjoin', '돌볼 대상 — 제목', '돌볼 수 있는 대상', 'N', 9),
('member.caregiverjoin.target.desc', 'member/caregiverjoin', '돌볼 대상 — 설명', '여러 개를 고를 수 있습니다.', 'N', 10),
('member.caregiverjoin.task.title', 'member/caregiverjoin', '할 수 있는 일 — 제목', '할 수 있는 일', 'N', 11),
('member.caregiverjoin.task.desc', 'member/caregiverjoin', '할 수 있는 일 — 설명', '보호자가 필요하다고 적은 항목과 비교해서 추천 점수가 매겨집니다.', 'N', 12),
('member.caregiverjoin.time.title', 'member/caregiverjoin', '요일과 시각 — 제목', '가능한 요일과 시각', 'N', 13),
('member.caregiverjoin.time.desc', 'member/caregiverjoin', '요일과 시각 — 설명', '보호자 요청과 겹치는 만큼 점수가 올라갑니다. 30분 단위로 고릅니다.', 'N', 14),
('member.caregiverjoin.time.dayhint', 'member/caregiverjoin', '요일과 시각 — 요일 힌트', '체크한 요일이 월화수목금토일 순서의 비트 문자열로 저장됩니다. 예 : 월·수·금 → 1010100', 'N', 15),
('member.caregiverjoin.time.hint', 'member/caregiverjoin', '요일과 시각 — 시각 힌트', '끝나는 시각이 시작보다 이르면 자정을 넘은 것으로 봅니다. 예 : 22:00 부터 06:00 까지 = 야간 돌봄. 근무는 최대 23시간 30분까지라 시작과 끝 시각을 같게 할 수 없습니다.', 'N', 16),
('member.caregiverjoin.region.title', 'member/caregiverjoin', '활동 지역 — 제목', '활동 지역', 'N', 17),
('member.caregiverjoin.region.desc', 'member/caregiverjoin', '활동 지역 — 설명', '부산광역시 안에서만 고를 수 있습니다. 최대 3개 구·군까지 고를 수 있습니다.', 'N', 18),
('member.caregiverjoin.exp.title', 'member/caregiverjoin', '돌봄 경험 — 제목', '돌봄 경험', 'N', 19),
('member.caregiverjoin.exp.desc', 'member/caregiverjoin', '돌봄 경험 — 설명', '겪어 보신 상황을 고르시면 같은 상황의 요청에서 15점까지 더 받습니다. 매칭이 끝날 때마다 자동으로도 쌓입니다.', 'N', 20),
('member.caregiverjoin.cert.title', 'member/caregiverjoin', '자격과 경력 — 제목', '자격과 경력', 'N', 21),
('member.caregiverjoin.cert.desc', 'member/caregiverjoin', '자격과 경력 — 설명', '자격증 사본은 관리자만 확인합니다. 다른 회원에게는 보이지 않습니다.', 'N', 22),
('member.caregiverjoin.pay.hint', 'member/caregiverjoin', '희망 금액 — 힌트', '10원 단위로, 최대 1,000,000원까지 적을 수 있습니다.', 'N', 23),
('member.caregiverjoin.cert.filehint', 'member/caregiverjoin', '자격증 사본 — 파일 안내', '이미지 또는 PDF · 한 개당 5MB 까지', 'N', 24),
('member.caregiverjoin.cert.fileold', 'member/caregiverjoin', '자격증 사본 — 지난번 사본 있을 때', '지난번에 올린 사본이 있어 새로 올리지 않아도 됩니다', 'N', 25),
('member.caregiverjoin.intro.title', 'member/caregiverjoin', '자기소개 — 제목', '자기소개', 'N', 26),
('member.caregiverjoin.intro.desc', 'member/caregiverjoin', '자기소개 — 설명', '보호자가 프로필에서 가장 먼저 읽는 부분입니다.', 'N', 27),
('member.caregiverjoin.photo.hint', 'member/caregiverjoin', '프로필 사진 — 안내', '넣지 않으시면 이름 첫 글자가 대신 표시됩니다 · 5MB 까지', 'N', 28),
('member.caregiverjoin.agree.title', 'member/caregiverjoin', '동의 — 제목', '동의', 'N', 29),
('member.caregiverjoin.foot', 'member/caregiverjoin', '아래쪽 안내 (등록할 때)', '등록 후 관리자 승인이 완료되면 추천 대상이 됩니다. 언제든 쉬어가기로 바꿀 수 있습니다.', 'N', 30),
('member.caregiverjoin.foot.edit', 'member/caregiverjoin', '아래쪽 안내 (고칠 때)', '고친 내용은 바로 반영되고, 이 돌보미가 들어 있던 추천 결과가 다시 계산됩니다.', 'N', 31),
('care.caregiverlist.head.title', 'care/caregiverlist', '맨 위 제목', '돌보미 찾기', 'N', 1),
('care.caregiverlist.head.desc', 'care/caregiverlist', '맨 위 설명', '요청서를 쓰시면 조건에 맞는 분을 점수 순으로 찾아 드립니다. 여기서는 그냥 둘러보실 수 있습니다.', 'N', 2),
('care.caregiverlist.filter.title', 'care/caregiverlist', '조건 좁히기 — 제목', '조건으로 좁히기', 'N', 3),
('care.caregiverlist.count', 'care/caregiverlist', '돌보미 수 ({n} 자리)', '모두 {n}명', 'N', 4),
('care.caregiverlist.empty.title', 'care/caregiverlist', '돌보미 없을 때 — 제목', '조건에 맞는 돌보미가 없습니다', 'N', 5),
('care.caregiverlist.empty.desc', 'care/caregiverlist', '돌보미 없을 때 — 설명', '조건을 줄여 보시거나, 요청서를 써서 돌보미의 제안을 기다려 보세요.', 'N', 6),
('care.caregiverprofile.head.title', 'care/caregiverprofile', '맨 위 제목', '돌보미 프로필', 'N', 1),
('care.caregiverprofile.head.desc', 'care/caregiverprofile', '맨 위 설명', '매칭이 확정되기 전에는 실명과 연락처가 공개되지 않습니다.', 'N', 2),
('care.caregiverprofile.cond.title', 'care/caregiverprofile', '가능 조건 — 제목', '모집 공고서', 'N', 3),
('care.caregiverprofile.exp.title', 'care/caregiverprofile', '돌봄 경험 — 제목', '돌봄 경험', 'N', 4),
('care.caregiverprofile.exp.desc', 'care/caregiverprofile', '돌봄 경험 — 설명', '본인이 등록한 것과 매칭이 완료될 때마다 자동으로 쌓인 것이 함께 표시됩니다.', 'N', 5),
('care.caregiverprofile.exp.none', 'care/caregiverprofile', '돌봄 경험 — 없을 때', '등록된 경험 태그가 없습니다.', 'N', 6),
('care.caregiverprofile.cert.title', 'care/caregiverprofile', '자격과 경력 — 제목', '자격과 경력', 'N', 7),
('care.caregiverprofile.cert.none', 'care/caregiverprofile', '자격과 경력 — 자격 없을 때', '보유 자격 없음', 'N', 8),
('care.caregiverprofile.career.none', 'care/caregiverprofile', '자격과 경력 — 경력 없을 때', '기재된 경력 사항이 없습니다.', 'N', 9),
('care.caregiverprofile.cert.note', 'care/caregiverprofile', '자격과 경력 — 안내', '자격증 사본은 관리자만 확인할 수 있습니다.', 'N', 10),
('care.caregiverprofile.intro.title', 'care/caregiverprofile', '자기소개 — 제목', '자기소개', 'N', 11),
('care.caregiverprofile.intro.none', 'care/caregiverprofile', '자기소개 — 없을 때', '등록된 자기소개가 없습니다.', 'N', 12),
('care.caregiverprofile.review.title', 'care/caregiverprofile', '후기 — 제목', '돌보미 후기', 'N', 13),
('care.caregiverprofile.review.none', 'care/caregiverprofile', '후기 — 없을 때', '아직 등록된 돌봄 후기가 없습니다.', 'N', 14),
('care.caregiverprofile.why.title', 'care/caregiverprofile', '추천 이유 — 제목', '이 돌보미를 추천한 이유', 'N', 15),
('care.caregiverprofile.act.title', 'care/caregiverprofile', '연락하기 — 제목', '연락하기', 'N', 16),
('care.caregiverprofile.act.noreq', 'care/caregiverprofile', '연락하기 — 요청서 없을 때 안내', '문의는 모집 중인 요청서가 있어야 시작할 수 있습니다.', 'N', 17),
('care.caregiverprofile.act.self', 'care/caregiverprofile', '연락하기 — 내 프로필일 때', '내 공개 프로필입니다. 보호자에게는 이렇게 보입니다.', 'N', 18),
('care.caregiverprofile.act.closed', 'care/caregiverprofile', '연락하기 — 문의 못 받을 때', '지금은 문의를 받을 수 없는 돌보미입니다.', 'N', 19),
('care.caregiverprofile.act.note', 'care/caregiverprofile', '연락하기 — 아래 안내', '매칭이 확정되면 실명, 연락처, 상세 주소가 서로에게 공개됩니다.\n같은 요청서에서 동시에 문의할 수 있는 돌보미는 최대 5명입니다.', 'Y', 20),
('care.caregiverprofile.job.title', 'care/caregiverprofile', '구직 공고 — 제목', '현재 구직 공고', 'N', 21),
('care.requestlist.head.title', 'care/requestlist', '맨 위 제목', '지금 돌보미를 찾는 요청', 'N', 1),
('care.requestlist.head.desc', 'care/requestlist', '맨 위 설명', '마음에 드는 요청에 먼저 제안하실 수 있습니다. 보호자의 실명과 상세 주소는 매칭 확정 뒤에 공개됩니다.', 'N', 2),
('care.requestlist.count', 'care/requestlist', '열린 요청 수 ({n} 자리)', '열린 요청 {n}건', 'N', 3),
('care.requestlist.empty.title', 'care/requestlist', '요청서 없을 때 — 제목', '지금 열린 요청서가 없습니다', 'N', 4),
('care.requestlist.empty.desc', 'care/requestlist', '요청서 없을 때 — 설명', '조건을 줄여 보시거나, 구직 공고를 올려 두시면 보호자가 먼저 찾아옵니다.', 'N', 5),
('care.offer.head.title', 'care/offer', '맨 위 제목 (보낼 때)', '제안 보내기', 'N', 1),
('care.offer.head.title.edit', 'care/offer', '맨 위 제목 (고칠 때)', '제안 수정', 'N', 2),
('care.offer.head.desc', 'care/offer', '맨 위 설명 (보낼 때)', '보호자에게 가능한 기간과 금액을 제안합니다. 보호자가 수락하면 매칭이 확정되고, 그때부터 실명과 연락처가 공개됩니다.', 'N', 3),
('care.offer.head.desc.edit', 'care/offer', '맨 위 설명 (고칠 때)', '수락되기 전까지 보낸 제안을 고칠 수 있습니다. 고치면 보호자에게 알림이 가고, 보호자는 바뀐 내용을 확인한 뒤에 수락합니다.', 'N', 4),
('care.offer.sum.title', 'care/offer', '요청서 요약 — 제목', '이런 요청서입니다', 'N', 5),
('care.offer.sum.addr', 'care/offer', '요청서 요약 — 주소 안내', '상세 주소는 매칭 확정 뒤에 공개됩니다', 'N', 6),
('care.offer.block.title', 'care/offer', '못 보낼 때 — 제목', '제안을 보낼 수 없습니다', 'N', 7),
('care.offer.block.closed', 'care/offer', '못 보낼 때 — 모집 끝남', '이 요청서에는 제안을 보낼 수 없습니다. 모집이 끝났거나 제안 받기를 끈 요청서입니다.', 'N', 8),
('care.offer.block.done', 'care/offer', '못 보낼 때 — 이미 제안', '이미 제안했거나 연결이 끝난 요청서입니다. 요청서 하나에 제안은 한 번만 보낼 수 있습니다.', 'N', 9),
('care.offer.block.limit', 'care/offer', '못 보낼 때 — 하루 한도', '오늘 보낼 수 있는 제안 10건을 모두 보냈습니다. 내일 다시 보내 주세요.', 'N', 10),
('care.offer.block.status', 'care/offer', '못 보낼 때 — 활동 상태', '지금은 제안을 보낼 수 없는 상태입니다. 활동 중이 아니거나 신뢰 등급이 제한입니다.', 'N', 11),
('care.offer.block.full', 'care/offer', '못 보낼 때 — 문의 가득', '이 요청서는 진행 중인 문의가 가득 찼습니다. 보호자가 정리하면 다시 보낼 수 있습니다.', 'N', 12),
('care.offer.term.title', 'care/offer', '가능한 기간 — 제목', '가능한 기간', 'N', 13),
('care.offer.term.desc', 'care/offer', '가능한 기간 — 설명', '돌봄을 시작하고 끝낼 날을 적어 주세요. 요청서의 기간과 달라도 됩니다. 종료일이 지나야 보호자가 돌봄 완료를 확인하고 후기를 남길 수 있습니다.', 'N', 14),
('care.offer.pay.title', 'care/offer', '시간당 금액 — 제목', '시간당 금액', 'N', 15),
('care.offer.msg.title', 'care/offer', '전할 말 — 제목', '보호자에게 전할 말', 'N', 16),
('care.offer.foot', 'care/offer', '아래쪽 안내 (보낼 때)', '요청서 하나에 제안은 한 번만, 하루에 10건까지 보낼 수 있습니다. 보내면 보호자에게 알림이 갑니다.', 'N', 17),
('care.offer.foot.edit', 'care/offer', '아래쪽 안내 (고칠 때)', '고치면 대화방에 수정 안내가 남고 보호자에게 알림이 갑니다.', 'N', 18),
('care.requestsend.head.title', 'care/requestsend', '맨 위 제목', '돌봄 요청 보내기', 'N', 1),
('care.requestsend.head.desc', 'care/requestsend', '맨 위 설명 ({name} 자리)', '구직 중인 {name} 돌보미에게 내 요청서로 돌봄을 직접 요청합니다. 돌보미가 수락하면 매칭이 확정됩니다.', 'N', 2),
('care.requestsend.nojob.title', 'care/requestsend', '구직 중 아닐 때 — 제목', '지금은 구직 중이 아닌 돌보미입니다', 'N', 3),
('care.requestsend.nojob.desc', 'care/requestsend', '구직 중 아닐 때 — 설명', '돌봄 요청은 모집 중인 구직 공고가 있는 돌보미에게만 보낼 수 있습니다. 대신 문의하기로 먼저 이야기를 나눠 보세요.', 'N', 4),
('care.requestsend.job.title', 'care/requestsend', '구직 공고 — 제목', '돌보미의 구직 공고', 'N', 5),
('care.requestsend.noreq.title', 'care/requestsend', '내 요청서 없을 때 — 제목', '모집 중인 내 요청서가 없습니다', 'N', 6),
('care.requestsend.noreq.desc', 'care/requestsend', '내 요청서 없을 때 — 설명', '돌봄 요청은 요청서로 보냅니다. 요청서를 먼저 쓰시면 조건에 맞는 돌보미를 추천해 드립니다.', 'N', 7),
('care.requestsend.pick.title', 'care/requestsend', '요청서 고르기 — 제목', '어느 요청서로 보낼까요', 'N', 8),
('care.requestsend.pick.desc', 'care/requestsend', '요청서 고르기 — 설명', '모집 중인 내 요청서만 고를 수 있습니다. 요청서의 기간과 일정이 그대로 전달됩니다.', 'N', 9),
('care.requestsend.pay.title', 'care/requestsend', '시간당 금액 — 제목', '시간당 금액', 'N', 10),
('care.requestsend.msg.title', 'care/requestsend', '전할 말 — 제목', '돌보미에게 전할 말', 'N', 11),
('care.requestsend.foot', 'care/requestsend', '아래쪽 안내', '보내면 돌보미에게 알림이 가고, 돌보미가 수락하면 매칭이 확정됩니다. 이름과 연락처는 그때 공개됩니다.', 'N', 12),
('care.jobpost.head.title', 'care/jobpost', '맨 위 제목 (새로 올릴 때)', '구직 공고 올리기', 'N', 1),
('care.jobpost.head.title.edit', 'care/jobpost', '맨 위 제목 (고칠 때)', '구직 공고 고치기', 'N', 2),
('care.jobpost.head.desc', 'care/jobpost', '맨 위 설명', '지금 구하고 계신 조건을 올리시면 보호자 검색에 나옵니다.', 'N', 3),
('care.jobpost.mine.title', 'care/jobpost', '내 공고 — 제목', '내 공고', 'N', 4),
('care.jobpost.mine.none', 'care/jobpost', '내 공고 — 없을 때', '아직 올린 공고가 없습니다.', 'N', 5),
('care.jobpost.open.title', 'care/jobpost', '모집 중 공고 있을 때 — 제목', '모집 중인 공고가 있습니다', 'N', 6),
('care.jobpost.open.desc', 'care/jobpost', '모집 중 공고 있을 때 — 설명', '공고는 동시에 1개만 올릴 수 있습니다. 위 공고를 고치거나 마감한 뒤에 새로 올려 주세요.', 'N', 7),
('care.jobpost.term.title', 'care/jobpost', '기간과 형태 — 제목', '기간과 형태', 'N', 8),
('care.jobpost.term.hint', 'care/jobpost', '기간과 형태 — 힌트', '기간이 지나면 공고는 자동으로 마감(기간 지남)됩니다. 하루 돌봄은 종료일이 시작일과 같습니다.', 'N', 9),
('care.jobpost.time.title', 'care/jobpost', '요일과 시각 — 제목', '가능한 요일과 시각', 'N', 10),
('care.jobpost.time.desc', 'care/jobpost', '요일과 시각 — 설명', '돌보미 등록에 적으신 값이 기본으로 들어갑니다. 이 공고에서만 다르게 하실 수 있습니다.', 'N', 11),
('care.jobpost.time.hint', 'care/jobpost', '요일과 시각 — 힌트', '끝나는 시각이 시작보다 이르면 자정을 넘은 것으로 봅니다(야간 돌봄). 근무는 최대 23시간 30분까지라 시작과 끝 시각을 같게 할 수 없습니다.', 'N', 12),
('care.jobpost.pay.title', 'care/jobpost', '희망 금액 — 제목', '희망 금액', 'N', 13),
('care.jobpost.pay.hint', 'care/jobpost', '희망 금액 — 힌트', '10원 단위로, 최대 1,000,000원까지 적을 수 있습니다.', 'N', 14),
('care.jobpost.profile.title', 'care/jobpost', '프로필 값 — 제목', '프로필에서 가져오는 값', 'N', 15),
('care.jobpost.profile.desc', 'care/jobpost', '프로필 값 — 설명', '돌볼 수 있는 대상·할 수 있는 일·활동 지역은 돌보미 프로필의 값을 그대로 씁니다. 바꾸려면 마이페이지에서 프로필을 고쳐 주세요.', 'N', 16),
('care.jobpost.intro.title', 'care/jobpost', '하고 싶은 말 — 제목', '하고 싶은 말', 'N', 17),
('care.jobpost.foot', 'care/jobpost', '아래쪽 안내', '올리시면 바로 검색에 나옵니다. 동시에 올릴 수 있는 공고는 1개입니다.', 'N', 18),
('care.caregivermypage.head.title', 'care/caregivermypage', '맨 위 제목', '돌보미 마이페이지', 'N', 1),
('care.caregivermypage.head.desc', 'care/caregivermypage', '맨 위 설명', '내 프로필과 매칭 현황을 한 곳에서 봅니다.', 'N', 2),
('care.caregivermypage.record.title', 'care/caregivermypage', '내 기록 — 제목', '내 기록', 'N', 3),
('care.caregivermypage.state.pending', 'care/caregivermypage', '상태 안내 — 승인 대기', '관리자가 등록 내용을 확인하고 있습니다. 승인되면 알림으로 알려 드리며, 그 전에는 추천과 검색에 나오지 않습니다.', 'N', 4),
('care.caregivermypage.state.rejected', 'care/caregivermypage', '상태 안내 — 반려 (앞부분)', '등록이 반려되었습니다.', 'N', 5),
('care.caregivermypage.state.rejectfix', 'care/caregivermypage', '상태 안내 — 반려 (뒷부분)', '내용을 고쳐 다시 내 주세요.', 'N', 6),
('care.caregivermypage.state.active', 'care/caregivermypage', '상태 안내 — 활동 중', '활동 상태 입니다. 조건에 맞는 요청서의 추천에 공고가 노출됩니다.', 'N', 7),
('care.caregivermypage.state.rest', 'care/caregivermypage', '상태 안내 — 쉬어가기', '쉬어가기 상태입니다. 다시 활동하기 전까지 추천과 검색에 공고가 나오지 않습니다.', 'N', 8),
('care.caregivermypage.askclose', 'care/caregivermypage', '공고 마감 묻기', '매칭이 확정된 건이 있습니다. 모집 중인 구직 공고도 마감할까요?', 'N', 9),
('care.caregivermypage.post.empty.title', 'care/caregivermypage', '내 공고 없을 때 — 제목', '올린 공고가 없습니다', 'N', 10),
('care.caregivermypage.post.empty.desc', 'care/caregivermypage', '내 공고 없을 때 — 설명', '공고를 올리시면 보호자가 조건을 보고 먼저 요청을 보낼 수 있습니다.', 'N', 11),
('care.caregivermypage.review.empty.title', 'care/caregivermypage', '받은 후기 없을 때 — 제목', '아직 받은 후기가 없습니다', 'N', 12),
('care.caregivermypage.review.empty.desc', 'care/caregivermypage', '받은 후기 없을 때 — 설명', '돌봄이 끝나고 보호자가 후기를 남기면 여기에 나옵니다.', 'N', 13),
('care.caregivermypage.link.empty.title', 'care/caregivermypage', '진행 중 매칭 없을 때 — 제목', '진행 중인 매칭이 없습니다', 'N', 14),
('care.caregivermypage.link.empty.desc', 'care/caregivermypage', '진행 중 매칭 없을 때 — 설명', '보호자가 제안을 수락하면 여기에 나옵니다.', 'N', 15),
('care.caregivermypage.wait.empty.title', 'care/caregivermypage', '문의·제안 없을 때 — 제목', '주고받은 문의·제안이 없습니다', 'N', 16),
('care.caregivermypage.wait.empty.desc', 'care/caregivermypage', '문의·제안 없을 때 — 설명', '열린 요청서에서 먼저 제안해 보세요.', 'N', 17),
('care.caregivermypage.done.empty.title', 'care/caregivermypage', '완료 없을 때 — 제목', '완료된 돌봄이 없습니다', 'N', 18),
('care.caregivermypage.done.empty.desc', 'care/caregivermypage', '완료 없을 때 — 설명', '돌봄이 끝나면 여기에 기록됩니다.', 'N', 19),
('care.chatlist.head.title', 'care/chatlist', '맨 위 제목', '매칭 대화방', 'N', 1),
('care.chatlist.head.desc', 'care/chatlist', '맨 위 설명', '문의와 제안이 오가는 대화를 모아 봅니다. 매칭이 확정되기 전에는 상대의 이름이 가려져 보입니다.', 'N', 2),
('care.chatlist.empty.ended', 'care/chatlist', '대화 없을 때 — 종료된 채팅', '종료된 채팅이 없습니다', 'N', 3),
('care.chatlist.empty.unread', 'care/chatlist', '대화 없을 때 — 안 읽은 채팅', '안 읽은 채팅이 없습니다', 'N', 4),
('care.chatlist.empty.active', 'care/chatlist', '대화 없을 때 — 진행 중', '진행 중인 대화가 없습니다', 'N', 5),
('care.chatlist.empty.desc.care', 'care/chatlist', '대화 없을 때 — 설명 (돌보미)', '열린 요청서에서 제안을 보내거나 보호자의 문의를 기다려 보세요.', 'N', 6),
('care.chatlist.empty.desc.guard', 'care/chatlist', '대화 없을 때 — 설명 (보호자)', '돌보미 프로필에서 문의하거나 요청서의 추천 목록을 확인해 보세요.', 'N', 7),
('care.chat.sub.open', 'care/chat', '위쪽 안내 — 확정된 뒤', '매칭이 확정되어 실명과 연락처가 공개되었습니다', 'N', 1),
('care.chat.sub.closed', 'care/chat', '위쪽 안내 — 확정 전', '매칭 확정 전에는 실명과 연락처가 공개되지 않습니다', 'N', 2),
('care.chat.pin.recv.offer', 'care/chat', '제안 박스 — 돌보미 제안 받았을 때', '돌보미가 제안을 보냈습니다', 'N', 3),
('care.chat.pin.recv.request', 'care/chat', '제안 박스 — 돌봄 요청 받았을 때', '보호자가 돌봄 요청을 보냈습니다', 'N', 4),
('care.chat.pin.send.offer', 'care/chat', '제안 박스 — 제안 보냈을 때', '보호자에게 제안을 전송했습니다', 'N', 5),
('care.chat.pin.send.request', 'care/chat', '제안 박스 — 돌봄 요청 보냈을 때', '돌보미에게 돌봄 요청을 전송했습니다', 'N', 6),
('care.chat.pin.waiting', 'care/chat', '제안 박스 — 기다리는 중', '상대방의 수락을 기다리고 있습니다', 'N', 7),
('care.chat.tools.offer', 'care/chat', '제안 보내기 버튼 옆 안내', '기간과 시간당 금액을 정해 보호자에게 제안합니다.', 'N', 8),
('care.chat.why.closed', 'care/chat', '제안 못 보낼 때 — 모집 끝남', '제안을 받을 수 없는 요청서입니다.', 'N', 9),
('care.chat.why.done', 'care/chat', '제안 못 보낼 때 — 이미 제안', '이미 제안했거나 연결이 끝난 요청서입니다.', 'N', 10),
('care.chat.why.limit', 'care/chat', '제안 못 보낼 때 — 하루 한도', '오늘 보낼 수 있는 제안 10건을 모두 보냈습니다.', 'N', 11),
('care.chat.why.status', 'care/chat', '제안 못 보낼 때 — 활동 상태', '지금은 제안을 보낼 수 없는 상태입니다.', 'N', 12),
('care.chat.why.full', 'care/chat', '제안 못 보낼 때 — 문의 가득', '이 요청서는 진행 중인 문의가 가득 찼습니다.', 'N', 13),
('care.chat.warn.ended', 'care/chat', '입력창 위 안내 — 종료된 대화', '종료된 대화입니다. 더 이상 메시지를 보낼 수 없습니다.', 'N', 14),
('care.chat.warn.contact', 'care/chat', '입력창 위 안내 — 연락처 금지', '매칭 확정 전에는 전화번호 같은 연락처를 보낼 수 없습니다.', 'N', 15),
('care.matchdetail.head.title', 'care/matchdetail', '맨 위 제목', '매칭 상세', 'N', 1),
('care.matchdetail.head.desc.open', 'care/matchdetail', '맨 위 설명 — 확정된 뒤', '매칭이 확정되어 서로의 실명과 연락처가 공개되었습니다.', 'N', 2),
('care.matchdetail.head.desc.closed', 'care/matchdetail', '맨 위 설명 — 확정 전', '매칭이 확정되기 전에는 실명과 연락처, 상세 주소가 공개되지 않습니다.', 'N', 3),
('care.matchdetail.askclose', 'care/matchdetail', '공고 마감 묻기', '매칭이 확정되었습니다. 모집 중인 구직 공고도 마감할까요?', 'N', 4),
('care.matchdetail.canceled.title', 'care/matchdetail', '취소됨 — 제목', '매칭 취소됨', 'N', 5),
('care.matchdetail.canceled.desc', 'care/matchdetail', '취소됨 — 설명', '확정된 매칭이 취소되면 신뢰 등급에 반영되며, 재모집은 새 요청서를 작성하셔야 합니다. 상대 정보는 다시 가려집니다.', 'N', 6),
('care.matchdetail.rejected.title', 'care/matchdetail', '거절됨 — 제목', '거절된 제안', 'N', 7),
('care.matchdetail.rejected.desc', 'care/matchdetail', '거절됨 — 설명', '제안이 거절되어 대화가 종료되었습니다.', 'N', 8),
('care.matchdetail.stopped.title', 'care/matchdetail', '종료됨 — 제목', '종료된 대화', 'N', 9),
('care.matchdetail.stopped.desc', 'care/matchdetail', '종료됨 — 설명', '다른 돌보미와 매칭이 확정되었거나 요청서가 마감되어 대화가 종료되었습니다.', 'N', 10),
('care.matchdetail.offer.title.offer', 'care/matchdetail', '제안 상태 — 제목 (제안)', '제안 상태 · 보호자의 수락을 기다리는 중', 'N', 11),
('care.matchdetail.offer.title.request', 'care/matchdetail', '제안 상태 — 제목 (돌봄 요청)', '요청 상태 · 돌보미의 수락을 기다리는 중', 'N', 12),
('care.matchdetail.offer.recv.offer', 'care/matchdetail', '제안 상태 — 받은 제안', '상대가 보낸 제안입니다. 아래 조건을 확인한 뒤 대화방에서 수락하거나 거절해 주세요.', 'N', 13),
('care.matchdetail.offer.recv.request', 'care/matchdetail', '제안 상태 — 받은 돌봄 요청', '상대가 보낸 돌봄 요청입니다. 아래 조건을 확인한 뒤 대화방에서 수락하거나 거절해 주세요.', 'N', 14),
('care.matchdetail.offer.send.offer', 'care/matchdetail', '제안 상태 — 보낸 제안', '내가 보낸 제안입니다. 상대가 수락하면 매칭이 확정됩니다.', 'N', 15),
('care.matchdetail.offer.send.request', 'care/matchdetail', '제안 상태 — 보낸 돌봄 요청', '내가 보낸 돌봄 요청입니다. 상대가 수락하면 매칭이 확정됩니다.', 'N', 16),
('care.matchdetail.partner.title.care', 'care/matchdetail', '상대 정보 — 제목 (돌보미를 볼 때)', '돌보미 정보', 'N', 17),
('care.matchdetail.partner.title.guard', 'care/matchdetail', '상대 정보 — 제목 (보호자를 볼 때)', '보호자 정보', 'N', 18),
('care.matchdetail.partner.open', 'care/matchdetail', '상대 정보 — 확정된 뒤 안내', '매칭이 확정되어 실명과 연락처가 공개되었습니다. 이 정보는 이 매칭에만 쓰시고 다른 곳에 옮기지 말아 주세요.', 'N', 19),
('care.matchdetail.partner.closed', 'care/matchdetail', '상대 정보 — 확정 전 안내', '매칭이 확정되기 전에는 실명과 연락처, 상세 주소가 공개되지 않습니다. 확정되면 이 화면에서 확인할 수 있습니다.', 'N', 20),
('care.matchdetail.terms.acc', 'care/matchdetail', '조건 — 제목 (확정)', '확정된 조건', 'N', 21),
('care.matchdetail.terms.canceled', 'care/matchdetail', '조건 — 제목 (취소)', '취소된 매칭의 조건', 'N', 22),
('care.matchdetail.terms.offer', 'care/matchdetail', '조건 — 제목 (제안 중)', '제안된 조건', 'N', 23),
('care.matchdetail.terms.offered', 'care/matchdetail', '조건 — 제목 (제안했던)', '제안했던 조건', 'N', 24),
('care.matchdetail.terms.request', 'care/matchdetail', '조건 — 제목 (요청서)', '요청서 조건', 'N', 25),
('care.matchdetail.review.title', 'care/matchdetail', '후기 — 제목', '후기 남기기', 'N', 26),
('care.matchdetail.review.done', 'care/matchdetail', '후기 — 쓰기 전 안내', '돌봄이 완료되었습니다. 상대방의 평점에 반영되는 솔직한 후기를 남겨주세요.', 'N', 27),
('care.matchdetail.review.canceled', 'care/matchdetail', '후기 — 취소된 매칭', '취소된 매칭에는 후기를 남길 수 없습니다.', 'N', 28),
('care.matchdetail.review.wait', 'care/matchdetail', '후기 — 보호자, 아직 못 쓸 때', '돌봄 기간이 끝나고 돌봄 완료를 확인한 뒤에 쓰실 수 있습니다. 후기는 상대방의 평점에 반영됩니다.', 'N', 29),
('care.matchdetail.review.careonly', 'care/matchdetail', '후기 — 돌보미에게 보이는 안내', '후기는 돌봄을 요청한 보호자만 작성할 수 있습니다. 보호자가 쓴 후기는 내 평점에 반영됩니다.', 'N', 30),
('care.matchdetail.act.title', 'care/matchdetail', '매칭 관리 — 제목', '이 매칭 관리', 'N', 31),
('care.matchdetail.act.over.head', 'care/matchdetail', '매칭 관리 — 돌봄 기간 끝남 ({d} 자리)', '돌봄 기간({d})이 끝났습니다.', 'N', 32),
('care.matchdetail.act.over.guard', 'care/matchdetail', '매칭 관리 — 끝남 (보호자)', '돌봄 완료로 바꾸면 후기를 쓸 수 있고, 돌보미의 상황 경험 횟수가 1 올라갑니다.', 'N', 33),
('care.matchdetail.act.over.care', 'care/matchdetail', '매칭 관리 — 끝남 (돌보미)', '보호자가 돌봄 완료를 확인하면 후기가 남겨집니다.', 'N', 34),
('care.matchdetail.act.over.tail', 'care/matchdetail', '매칭 관리 — 끝남 (마지막 문장)', '이제 매칭은 취소할 수 없습니다.', 'N', 35),
('care.matchdetail.act.ing', 'care/matchdetail', '매칭 관리 — 진행 중 안내 ({d} 자리)', '돌봄 완료는 돌봄 기간({d})이 끝난 뒤에 보호자가 확인합니다. 그 전에는 매칭 취소만 할 수 있고, 취소하면 신뢰 등급에 반영됩니다.', 'N', 36),
('care.matchdetail.report.title', 'care/matchdetail', '신고 — 제목', '문제가 있나요', 'N', 37),
('care.matchdetail.report.note', 'care/matchdetail', '신고 — 안내', '신고는 관리자만 확인하며, 상대방에게 알려지지 않습니다.', 'N', 38),
('care.matchdetail.modal.title', 'care/matchdetail', '취소 창 — 제목', '매칭 취소', 'N', 39),
('care.matchdetail.modal.desc', 'care/matchdetail', '취소 창 — 안내', '확정 후 취소 시 매칭 신뢰 등급이 하향 조정될 수 있습니다. 취소 사유를 반드시 입력해 주세요.', 'N', 40),
('community.list.head.title.tag', 'community/list', '맨 위 제목 (태그 글 모음, {tag} 자리)', '#{tag} 글 모음', 'N', 1),
('community.list.head.title', 'community/list', '맨 위 제목', '게시글 목록', 'N', 2),
('community.list.head.desc', 'community/list', '맨 위 설명', '같은 상황을 겪은 분들의 글을 찾아보세요.', 'N', 3),
('community.list.sum.noreview', 'community/list', '태그 요약 — 인증 후기 없을 때', '아직 인증 후기가 없습니다', 'N', 4),
('community.list.notice.count', 'community/list', '공지 모아 보기 — 공지 수 ({n} 자리)', '공지 {n}건', 'N', 5),
('community.write.notice.title', 'community/write', '공지 — 제목', '공지', 'N', 1),
('community.write.notice.label', 'community/write', '공지 — 체크 칸 글자', '공지로 등록', 'N', 2),
('community.write.notice.desc', 'community/write', '공지 — 체크 칸 설명', '체크하면 게시글 목록 맨 위에 고정되고, 공지 모아보기에도 나옵니다. 분류는 정보로 정해집니다.', 'N', 3);

-- 쉐어 ① (혜영) 화면 — sql/site_text_hyeyeong.sql 에서 옮김 (share/search 11, share/agencydetail 15, share/rentalform 14)
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('share.search.head.title', 'share/search', '화면 제목', '물품 검색 결과', 'N', 1),
('share.search.head.desc.available', 'share/search', '대여 가능 검색 설명', '대여 가능한 실물을 보유한 기관만 표시됩니다.', 'N', 2),
('share.search.head.desc.all', 'share/search', '전체 물품 검색 설명', '물품을 보유한 기관을 표시합니다.', 'N', 3),
('share.search.head.region.note', 'share/search', '활동 지역 안내', '활동 지역이 기본 조건으로 적용돼요.', 'N', 4),
('share.search.filter.title', 'share/search', '검색 조건 제목', '검색 조건', 'N', 5),
('share.search.notice.grade', 'share/search', '등급 보유 안내', '장기요양등급 보유로 등록되어 있어 [[급여 적용 기관]]을 먼저 보여드리고 있어요.', 'N', 6),
('share.search.notice.benefit', 'share/search', '급여 적용 안내', '장기요양 급여 적용 물품을 보유한 기관만 보여드리고 있어요.', 'N', 7),
('share.search.notice.available', 'share/search', '대여 가능 안내', '지금 대여 가능한 실물을 보유한 기관을 보여드리고 있어요.', 'N', 8),
('share.search.notice.all', 'share/search', '전체 기관 안내', '현재 선택한 조건에 맞는 전체 기관을 보여드리고 있어요.', 'N', 9),
('share.search.empty', 'share/search', '검색 결과 없음 제목', '조건에 맞는 기관이 없어요.', 'N', 10),
('share.search.empty.desc', 'share/search', '검색 결과 없음 안내', '지역을 부산 전체로 넓히거나 대여 조건을 풀어보세요.', 'N', 11),
('share.agencydetail.head.title', 'share/agencydetail', '화면 제목', '기관 상세', 'N', 1),
('share.agencydetail.head.desc', 'share/agencydetail', '화면 설명', '이 기관이 빌려드리는 물품과 이용 방법을 확인하세요.', 'N', 2),
('share.agencydetail.guide.title', 'share/agencydetail', '이용 안내 제목', '이용 안내', 'N', 3),
('share.agencydetail.guide.method', 'share/agencydetail', '대여 방법 안내', '신청 후 기관에서 승인하면 기관을 방문해 받아갑니다', 'N', 4),
('share.agencydetail.guide.period', 'share/agencydetail', '대여 기간 안내', '기본 1개월, 최대 6개월까지 연장할 수 있습니다', 'N', 5),
('share.agencydetail.guide.deposit', 'share/agencydetail', '보증금 안내', '품목에 따라 다릅니다. 반납하시면 돌려드립니다', 'N', 6),
('share.agencydetail.guide.delivery', 'share/agencydetail', '배송 안내', '해운대구, 수영구 안에서는 배송해 드립니다 (실비)', 'N', 7),
('share.agencydetail.guide.overdue', 'share/agencydetail', '연체 안내', '반납일이 지나면 알림이 가고, 계속 늦어지면 이용이 제한됩니다', 'N', 8),
('share.agencydetail.intro.title', 'share/agencydetail', '기관 소개 제목', '기관 소개', 'N', 9),
('share.agencydetail.products.title', 'share/agencydetail', '물품 목록 제목', '빌릴 수 있는 물품', 'N', 10),
('share.agencydetail.products.empty', 'share/agencydetail', '물품 없음 안내', '등록된 물품이 없습니다.', 'N', 11),
('share.agencydetail.qna.title', 'share/agencydetail', '질문과 답변 제목', '질문과 답변', 'N', 12),
('share.agencydetail.qna.empty', 'share/agencydetail', '질문 없음 안내', '아직 등록된 질문이 없습니다.', 'N', 13),
('share.agencydetail.review.title', 'share/agencydetail', '이용 후기 제목', '이용 후기', 'N', 14),
('share.agencydetail.review.empty', 'share/agencydetail', '후기 없음 안내', '아직 등록된 후기가 없습니다.', 'N', 15),
('share.rentalform.head.title', 'share/rentalform', '맨 위 제목', '대여 신청', 'N', 1),
('share.rentalform.head.desc', 'share/rentalform', '맨 위 설명', '신청하시면 기관이 확인한 뒤 승인합니다. 승인되면 알림으로 알려 드립니다.', 'N', 2),
('share.rentalform.stock.note', 'share/rentalform', '대여 가능 수량 안내', '신청하신다고 바로 빌려지는 것은 아닙니다. 기관이 승인하면서 실물 1대를 배정합니다. 지금 빌릴 수 있는 것은 {n}개입니다.', 'N', 3),
('share.rentalform.period.title', 'share/rentalform', '대여 기간 — 제목', '대여 기간', 'N', 4),
('share.rentalform.period.desc', 'share/rentalform', '대여 기간 — 설명', '기본 1개월입니다. 반납일 전에 연장하실 수 있습니다.', 'N', 5),
('share.rentalform.receive.title', 'share/rentalform', '받는 방법 — 제목', '받는 방법', 'N', 6),
('share.rentalform.visit.recipient.title', 'share/rentalform', '기관 방문 — 받는 분 제목', '받는 분', 'N', 7),
('share.rentalform.visit.recipient.desc', 'share/rentalform', '기관 방문 — 받는 분 설명', '기관 방문 시 사용할 정보를 입력해 주세요.', 'N', 8),
('share.rentalform.delivery.recipient.title', 'share/rentalform', '배송 — 받는 분 제목', '받는 분', 'N', 9),
('share.rentalform.delivery.recipient.desc', 'share/rentalform', '배송 — 받는 분 설명', '회원 정보에서 가져왔습니다. 다르면 고쳐 주세요.', 'N', 10),
('share.rentalform.user.title', 'share/rentalform', '쓰실 분과 상황 — 제목', '쓰실 분과 상황', 'N', 11),
('share.rentalform.user.desc', 'share/rentalform', '쓰실 분과 상황 — 설명', '기관에 전달할 내용이 있다면 입력해주세요.', 'N', 12),
('share.rentalform.payment.note', 'share/rentalform', '보증금·결제 안내', '보증금은 물품 반환 시 돌려드립니다. 결제는 기관에서 직접 합니다.', 'N', 13),
('share.rentalform.foot', 'share/rentalform', '하단 안내', '신청하시면 기관에 알림이 갑니다. 승인 전에는 취소하실 수 있습니다.', 'N', 14);

-- 쉐어 ② (주희) 화면 — sql/site_text_juhui.sql 에서 옮김 (share/dashboard 10, share/itemlist 10, share/rentalmanage 13, share/qnamanage 4)
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('share.dashboard.head.desc', 'share/dashboard', '맨 위 설명', '오늘 처리하실 일과 물품 현황입니다.', 'N', 1),
('share.dashboard.kpi.requested', 'share/dashboard', '승인 대기 신청 항목', '승인 기다리는 신청', 'N', 2),
('share.dashboard.kpi.return', 'share/dashboard', '오늘 반납 예정 항목', '오늘 반납 예정', 'N', 3),
('share.dashboard.kpi.overdue', 'share/dashboard', '연체 항목', '연체', 'N', 4),
('share.dashboard.kpi.unanswered', 'share/dashboard', '미답변 질문 항목', '답 없는 질문', 'N', 5),
('share.dashboard.recent.title', 'share/dashboard', '최근 신청 제목', '최근 신청', 'N', 6),
('share.dashboard.recent.empty', 'share/dashboard', '최근 신청 없음 안내', '최근 대여 신청이 없습니다.', 'N', 7),
('share.dashboard.return.title', 'share/dashboard', '반납 예정 제목', '반납 예정', 'N', 8),
('share.dashboard.return.empty', 'share/dashboard', '반납 예정 없음 안내', '반납 예정인 대여가 없습니다.', 'N', 9),
('share.dashboard.item.title', 'share/dashboard', '물품 현황 제목', '물품 현황', 'N', 10),
('share.itemlist.head.title', 'share/itemlist', '맨 위 제목', '보유 물품 관리', 'N', 1),
('share.itemlist.head.desc', 'share/itemlist', '맨 위 설명', '제품은 모델 단위, 실물은 개별 1대입니다. 대여 가능 수량은 실물 상태로 계산됩니다.', 'N', 2),
('share.itemlist.product.title', 'share/itemlist', '제품 목록 제목', '제품 목록', 'N', 3),
('share.itemlist.product.desc', 'share/itemlist', '제품 목록 설명', '행을 선택하면 아래에 그 제품의 실물 목록이 표시됩니다.', 'N', 4),
('share.itemlist.item.title', 'share/itemlist', '실물 목록 제목', '실물 목록', 'N', 5),
('share.itemlist.item.desc', 'share/itemlist', '실물 목록 설명', '대여 가능 수량은 이 목록의 상태로 자동 계산됩니다. 사진은 필수입니다.', 'N', 6),
('share.itemlist.item.empty.title', 'share/itemlist', '실물 없음 제목', '등록된 실물이 없습니다.', 'N', 7),
('share.itemlist.item.empty.desc', 'share/itemlist', '실물 없음 안내', '이 제품의 실물을 등록해 주세요.', 'N', 8),
('share.itemlist.repair.title', 'share/itemlist', '수리 완료 팝업 제목', '수리·소독 완료 처리', 'N', 9),
('share.itemlist.repair.desc', 'share/itemlist', '수리 완료 팝업 설명', '해당 실물의 수리와 소독이 모두 완료되었습니까?\n완료 처리 시 대여 가능 상태로 변경됩니다.', 'Y', 10),
('share.rentalmanage.head.title', 'share/rentalmanage', '맨 위 제목', '신청과 반납 처리', 'N', 1),
('share.rentalmanage.head.desc', 'share/rentalmanage', '맨 위 설명', '승인하실 때 빌려드릴 실물 1대를 고르십니다. 고르신 물품은 바로 대여 중으로 바뀝니다.', 'N', 2),
('share.rentalmanage.reject.title', 'share/rentalmanage', '대여 거절 팝업 제목', '대여 신청 거절', 'N', 3),
('share.rentalmanage.reject.desc', 'share/rentalmanage', '대여 거절 팝업 설명', '거절 사유를 입력해주세요.', 'N', 4),
('share.rentalmanage.check.title', 'share/rentalmanage', '반납 점검 팝업 제목', '반납 실물 점검', 'N', 5),
('share.rentalmanage.check.desc', 'share/rentalmanage', '반납 점검 팝업 설명', '반납된 실물의 상태를 확인하고 점검 결과를 입력해주세요.', 'N', 6),
('share.rentalmanage.return.notice', 'share/rentalmanage', '자동 반납 알림 안내', '반납일 3일 전과 당일, 그리고 연체된 날에 이용자에게 자동으로 알림이 갑니다(return_alert).\n자동 알림은 하루에 한 번, 같은 건에 대해 중복해서 보내지 않습니다.', 'Y', 7),
('share.rentalmanage.delivery.title', 'share/rentalmanage', '배송 정보 팝업 제목', '배송 정보', 'N', 8),
('share.rentalmanage.delivery.desc', 'share/rentalmanage', '배송 정보 팝업 설명', '배송 수령인과 배송지를 확인해주세요.', 'N', 9),
('share.rentalmanage.extend.reject.title', 'share/rentalmanage', '연장 거절 팝업 제목', '대여 연장 거절', 'N', 10),
('share.rentalmanage.extend.reject.desc', 'share/rentalmanage', '연장 거절 팝업 설명', '연장 신청을 거절하는 사유를 입력해주세요.', 'N', 11),
('share.rentalmanage.applicant.title', 'share/rentalmanage', '신청 정보 팝업 제목', '신청 정보', 'N', 12),
('share.rentalmanage.applicant.desc', 'share/rentalmanage', '신청 정보 팝업 설명', '실제 사용자의 정보와 요청사항을 확인해주세요.', 'N', 13),
('share.qnamanage.head.title', 'share/qnamanage', '후기 질문 관리 제목', '후기와 질문 관리', 'N', 1),
('share.qnamanage.head.desc', 'share/qnamanage', '후기 질문 관리 설명', '답변이 빠를수록 기관 평점이 올라갑니다.', 'N', 2),
('share.qnamanage.review.empty', 'share/qnamanage', '후기 없음 안내', '등록된 후기가 없습니다.', 'N', 3),
('share.qnamanage.question.empty', 'share/qnamanage', '질문 없음 안내', '등록된 질문이 없습니다.', 'N', 4);

-- ── 팀원 화면 문구 2차 (10월 8일 합침) ─────────────────────────────
--  10월 7일에 합친 뒤 sql/site_text_hyeyeong.sql · site_text_juhui.sql 에 새로 생긴 줄.
--  share.agencyjoin.cert.file.hint 는 sort_no 가 기관 소개 제목(14)과 겹쳐 16 으로 넣었다.
-- 쉐어 ① (혜영) 화면 — (share/agencyjoin 16, community/read 9)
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
('community.read.info.title', 'community/read', '게시글 정보 제목', '게시글 정보', 'N', 9);

-- 쉐어 ② (주희) 화면 — 대여 승인 취소 팝업 (share/rentalmanage 3)
INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('share.rentalmanage.cancel.title', 'share/rentalmanage', '대여 승인 취소 팝업 제목', '대여 승인 취소', 'N', 14),
('share.rentalmanage.cancel.confirm', 'share/rentalmanage', '대여 승인 취소 확인 문구', '승인된 대여를 취소하시겠습니까?', 'N', 15),
('share.rentalmanage.cancel.desc', 'share/rentalmanage', '대여 승인 취소 안내 문구', '취소하면 대여 신청이 취소 상태로 변경되고, 예약된 실물은 다시 대여 가능 상태로 돌아갑니다.', 'N', 16);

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
