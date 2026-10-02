-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 대상 축(target_type) 추가 + 영유아·장애인 용품 채우기
--
--  이미 데이터가 들어 있는 서버에 덧붙이는 스크립트다.
--  기존 회원·요청서·게시글·대여 기록은 하나도 건드리지 않는다.
--  table.sql · data.sql 에도 같은 내용이 들어 있으므로,
--  DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
--
--  ★ 한 번만 돌린다. 두 번 돌리면 2번 ALTER 에서 오류가 난다
--    (오류가 나도 앞 단계는 이미 반영돼 있으니 그대로 두면 된다).
--
--  설계서 1.4 취급 품목 분류
--    어르신 복지용구 — 급여 적용 여부 표시
--    장애인 보조기기 — 전동휠체어, 이동식 경사로, 의사소통 보조기기, 확대독서기
--    영유아 용품     — 유축기, 젖병소독기, 카시트, 아기 욕조, 아기 체중계
-- ════════════════════════════════════════════════════════════
USE careshare;

-- ① 분류 칸을 넓힌다. '의사소통 · 학습 보조' 가 12글자라 VARCHAR(10) 에 안 들어간다
ALTER TABLE `product`
  MODIFY `category` VARCHAR(20) NOT NULL
  COMMENT '물품 분류. tag 표의 ITEM 태그 이름과 같은 값을 쓴다';

-- ② 대상 칸을 만든다
ALTER TABLE `product`
  ADD COLUMN `target_type` VARCHAR(10) NOT NULL DEFAULT 'SENIOR'
  COMMENT '취급 대상 — SENIOR / DISABLED / INFANT. 설계서 1.4. 급여 적용 표시는 SENIOR 에만 쓴다'
  AFTER `category`;

-- ③ 이미 있는 제품에 대상을 채운다. 설계서 1.4 기준으로 전동 휠체어만 장애인 쪽이다
UPDATE `product` SET `target_type` = 'DISABLED' WHERE `item_name` = '전동 휠체어';
UPDATE `product` SET `target_type` = 'SENIOR'   WHERE `target_type` <> 'DISABLED';

-- ④ 급여 적용은 어르신 복지용구에만 붙는다 (설계서 1.4)
UPDATE `product` SET `benefit_yn` = 'N' WHERE `target_type` <> 'SENIOR';

-- ⑤ 물품 태그 넷을 더한다
INSERT INTO `tag` (tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no) VALUES
('I07', '수유 · 이유', 'ITEM', NULL, NULL, 'Y', 107),
('I08', '아기 이동',   'ITEM', NULL, NULL, 'Y', 108),
('I09', '아기 위생',   'ITEM', NULL, NULL, 'Y', 109),
('I10', '의사소통 · 학습 보조', 'ITEM', NULL, NULL, 'Y', 110)
AS new
ON DUPLICATE KEY UPDATE
  tag_name = new.tag_name, tag_kind = new.tag_kind,
  target_type = new.target_type, keywords = new.keywords,
  use_yn = new.use_yn, sort_no = new.sort_no;

-- ⑥ 영유아·장애인 제품을 넣는다. 씨앗은 data.sql 과 같아서 결과가 같다
INSERT INTO product (agency_no, category, target_type, item_name, maker, model_name, spec,
                     rent_fee, max_days, benefit_yn, avg_satisfaction, rental_count)
SELECT a.agency_no, p.cat, p.tgt, p.nm,
       elt(mod(crc32(concat('제조사',p.n,'_',a.agency_no)),5)+1,'대세엠케어','영원메디칼','한솔케어','미래케어','디에스메디)'),
       concat(elt(mod(crc32(concat('모델',p.n,'_',a.agency_no)),3)+1,'DS','YW','HS'), '-', 100 + mod(crc32(concat('모델번호',p.n,'_',a.agency_no)),900)),
       p.spec,
       p.fee, elt(mod(crc32(concat('최대일',p.n,'_',a.agency_no)),3)+1, 30, 90, 180),
       'N',            -- 영유아·장애인은 급여 적용 없음
       0.0, 0
FROM agency a
CROSS JOIN (
  SELECT 13 n,'수유 · 이유' cat,'INFANT' tgt,'유축기' nm,'전동식 · 2단계 흡입' spec, 25000 fee UNION ALL
  SELECT 14,'수유 · 이유','INFANT','젖병 소독기','UV 살균 · 건조 겸용', 15000 UNION ALL
  SELECT 15,'아기 이동','INFANT','카시트','신생아 겸용 · ISOFIX', 35000 UNION ALL
  SELECT 16,'아기 위생','INFANT','아기 욕조','접이식 · 온도계 포함', 12000 UNION ALL
  SELECT 17,'아기 위생','INFANT','아기 체중계','0.01kg 단위 · 신장 측정 겸용', 18000 UNION ALL
  SELECT 18,'이동 보조','DISABLED','이동식 경사로','알루미늄 · 길이 120cm', 22000 UNION ALL
  SELECT 19,'의사소통 · 학습 보조','DISABLED','의사소통 보조기기','버튼형 · 음성 출력', 40000 UNION ALL
  SELECT 20,'의사소통 · 학습 보조','DISABLED','확대독서기','휴대형 · 최대 15배', 55000) p
WHERE mod(crc32(concat('제품',p.n,'_',a.agency_no)),100) < 50
  AND NOT EXISTS (SELECT 1 FROM product x
                   WHERE x.agency_no = a.agency_no AND x.item_name = p.nm);   -- 두 번 돌려도 안 겹친다

-- ⑦ 새 제품의 실물. 기존 제품은 이미 있으므로 건드리지 않는다
INSERT INTO item (product_no, mgmt_no, grade, status, last_clean_date)
SELECT p.product_no,
       concat('IT', lpad(p.product_no,4,'0'), '-', lpad(n.k,2,'0')),
       elt(mod(crc32(concat('등급',n.k,'_',p.product_no)),10)+1,'H','H','H','H','H','M','M','M','M','L'),
       elt(mod(crc32(concat('실물상태',n.k,'_',p.product_no)),10)+1,
           'AVAILABLE','AVAILABLE','AVAILABLE','AVAILABLE','AVAILABLE','AVAILABLE',
           'RENTED','RENTED','CHECKING','REPAIR'),
       date_sub('2026-09-28', interval mod(crc32(concat('소독일',n.k,'_',p.product_no)),90) day)
FROM product p
JOIN (SELECT 1 k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5) n
WHERE p.item_name IN ('유축기','젖병 소독기','카시트','아기 욕조','아기 체중계',
                      '이동식 경사로','의사소통 보조기기','확대독서기')
  AND n.k <= mod(crc32(concat('대수',p.product_no)),5)+1
  AND NOT EXISTS (SELECT 1 FROM item x WHERE x.product_no = p.product_no);

-- ⑧ 지금 나가 있는 대여 : item.status='RENTED' 인 새 실물마다 하나씩
--    (이렇게 해야 "실물은 대여 중인데 기록이 없다" 는 모순이 안 생긴다)
INSERT INTO rental (product_no, item_no, member_id, start_date, period_days, due_date, visit_datetime,
                    user_name, user_relation, user_phone, grade_agree_yn, request_memo,
                    status, rent_date, reg_date)
SELECT i.product_no, i.item_no,
       concat('usr', lpad(mod(crc32(concat('대여자',i.item_no)),300)+1,3,'0')),
       d.sd, d.days, date_add(d.sd, interval d.days day),
       timestamp(d.sd, '14:00:00'),
       concat(elt(mod(crc32(concat('사용자성',i.item_no)),10)+1,'김','이','박','최','정','강','조','윤','장','임'),
              elt(mod(crc32(concat('사용자이름',i.item_no)),8)+1,'복순','정자','말순','영수','순덕','기철','명자','달수')),
       elt(mod(crc32(concat('관계',i.item_no)),5)+1,'어머니','아버지','본인','할머니','할아버지'),
       concat('010-', lpad(mod(crc32(concat('사용폰1',i.item_no)),9000)+1000,4,'0'), '-',
                      lpad(mod(crc32(concat('사용폰2',i.item_no)),9000)+1000,4,'0')),
       if(mod(crc32(concat('등급동의',i.item_no)),10) < 6,'Y','N'),
       elt(mod(crc32(concat('요청메모',i.item_no)),4)+1,
           '오전에 방문하면 좋겠습니다.','엘리베이터가 없는 3층입니다.',
           '설치까지 부탁드립니다.',''),
       if(date_add(d.sd, interval d.days day) < '2026-09-28', 'OVERDUE', 'RENTED'),
       d.sd,
       date_sub(d.sd, interval 2 day)
FROM item i
JOIN product p ON p.product_no = i.product_no
JOIN LATERAL (SELECT
       date_sub('2026-09-28', interval mod(crc32(concat('대여시작',i.item_no)),100) day) sd,
       elt(mod(crc32(concat('대여기간',i.item_no)),4)+1, 30, 60, 90, 180) days) d
WHERE i.status = 'RENTED'
  AND p.target_type <> 'SENIOR'
  AND NOT EXISTS (SELECT 1 FROM rental x WHERE x.item_no = i.item_no);

-- ⑨ 지난 대여 : 이미 반납한 것. 이게 있어야 "많이 빌리는 용품" 에 숫자가 쌓인다
INSERT INTO rental (product_no, item_no, member_id, start_date, period_days, due_date, visit_datetime,
                    user_name, user_relation, user_phone, grade_agree_yn,
                    status, rent_date, return_date, check_result, check_memo, reg_date)
SELECT i.product_no, i.item_no,
       concat('usr', lpad(mod(crc32(concat('옛대여자',n.k,'_',i.item_no)),300)+1,3,'0')),
       d.sd, d.days, date_add(d.sd, interval d.days day),
       timestamp(d.sd, '11:00:00'),
       concat(elt(mod(crc32(concat('옛성',n.k,'_',i.item_no)),10)+1,'김','이','박','최','정','강','조','윤','장','임'),
              elt(mod(crc32(concat('옛이름',n.k,'_',i.item_no)),8)+1,'복순','정자','말순','영수','순덕','기철','명자','달수')),
       elt(mod(crc32(concat('옛관계',n.k,'_',i.item_no)),5)+1,'어머니','아버지','본인','할머니','할아버지'),
       concat('010-', lpad(mod(crc32(concat('옛폰1',n.k,'_',i.item_no)),9000)+1000,4,'0'), '-',
                      lpad(mod(crc32(concat('옛폰2',n.k,'_',i.item_no)),9000)+1000,4,'0')),
       if(mod(crc32(concat('옛동의',n.k,'_',i.item_no)),10) < 6,'Y','N'),
       'RETURNED', d.sd,
       date_add(d.sd, interval d.days + mod(crc32(concat('반납늦',n.k,'_',i.item_no)),5) day),
       elt(mod(crc32(concat('점검',n.k,'_',i.item_no)),10)+1,'NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','NORMAL','REPAIR'),
       elt(mod(crc32(concat('점검글',n.k,'_',i.item_no)),4)+1,'이상 없습니다.','소독 후 보관했습니다.','가벼운 흠집이 있습니다.',''),
       date_sub(d.sd, interval 3 day)
FROM item i
JOIN product p ON p.product_no = i.product_no
JOIN (SELECT 1 k UNION ALL SELECT 2) n
JOIN LATERAL (SELECT
       date_sub('2026-09-28', interval 200 + mod(crc32(concat('옛시작',n.k,'_',i.item_no)),300) day) sd,
       elt(mod(crc32(concat('옛기간',n.k,'_',i.item_no)),4)+1, 30, 60, 90, 180) days) d
WHERE mod(crc32(concat('옛대여여부',n.k,'_',i.item_no)),10) < 4
  AND p.target_type <> 'SENIOR'
  AND NOT EXISTS (SELECT 1 FROM rental x
                   WHERE x.item_no = i.item_no AND x.status = 'RETURNED');

-- ⑩ 새 제품의 누적 대여 수와 만족도를 기록에 맞춘다
UPDATE product p
LEFT JOIN (SELECT i.product_no, count(*) cnt FROM rental r JOIN item i ON i.item_no = r.item_no
           WHERE r.status IN ('RENTED','RETURNED','OVERDUE') GROUP BY i.product_no) s
  ON s.product_no = p.product_no
SET p.rental_count = ifnull(s.cnt,0),
    p.avg_satisfaction = if(ifnull(s.cnt,0) = 0, 0.0,
                            round(3.5 + mod(crc32(concat('만족도',p.product_no)),16)/10.0, 1))
WHERE p.target_type <> 'SENIOR';

-- ════════ 확인 ════════
SELECT '대상 × 분류' AS 확인;
SELECT target_type 대상, category 분류, count(DISTINCT item_name) 품목, count(*) 제품,
       sum(benefit_yn='Y') 급여적용
  FROM product GROUP BY 1,2 ORDER BY 1,2;

SELECT '새로 들어간 품목' AS 확인;
SELECT p.target_type 대상, p.item_name 품목, count(DISTINCT p.product_no) 제품,
       count(DISTINCT i.item_no) 실물, count(DISTINCT r.rental_no) 대여
  FROM product p LEFT JOIN item i ON i.product_no = p.product_no
                 LEFT JOIN rental r ON r.product_no = p.product_no
 WHERE p.item_name IN ('유축기','젖병 소독기','카시트','아기 욕조','아기 체중계',
                       '이동식 경사로','의사소통 보조기기','확대독서기')
 GROUP BY 1,2 ORDER BY 1,2;

SELECT '전체 건수' AS 확인;
SELECT (SELECT count(*) FROM product) 제품, (SELECT count(*) FROM item) 실물,
       (SELECT count(*) FROM rental) 대여, (SELECT count(*) FROM tag WHERE tag_kind='ITEM') 물품태그;
