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
  `use_kind` VARCHAR(10) NOT NULL  COMMENT '용도 — PRODUCT / ITEM / RETURN / PROFILE / CERT / BOARD',
  `target_no` INT NULL  COMMENT '번호가 있는 대상 — BOARD / PRODUCT / ITEM / RETURN',
  `member_id` VARCHAR(20) NULL  COMMENT '회원에 붙는 파일(PROFILE·CERT)의 주인',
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
