-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 대여 신청에 "배송 수령" 을 저장할 칸을 넣는다
--
--  화면 12(대여 신청)는 수령 방법과 받는 분 정보를 이미 보내고 있는데
--  rental 표에 받을 칸이 없어서 그대로 버려지고 있었다.
--    rentalForm.jsp 가 보내는 것 : get_type · recv_name · recv_phone · recv_addr
--
--    get_type    VISIT(기관 방문) / DELIVERY(배송)
--    recv_name   받는 분 성명   — 실제 쓰실 분이 받을 수 있어 user_name 과 따로 둔다
--    recv_phone  받는 분 연락처
--    recv_addr   받을 주소
--
--  ★ 한 번만 돌린다. 두 번 돌리면 ① 에서 Duplicate column name 으로 멈춘다
--    (이미 바뀐 상태라는 뜻이므로 그냥 두면 된다).
--  ★ 이미 있는 신청 965건은 전부 방문이라 기본값 VISIT 이 그대로 맞다.
--
--  table.sql · data.sql 에도 같은 내용이 들어 있으므로
--  DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
-- ════════════════════════════════════════════════════════════
USE careshare;

-- ① 칸 넣기
ALTER TABLE `rental`
  ADD COLUMN `get_type`   VARCHAR(10)  NOT NULL DEFAULT 'VISIT'
      COMMENT 'VISIT(기관 방문) / DELIVERY(배송). 화면 12 에서 고른다'   AFTER `due_date`,
  ADD COLUMN `recv_name`  VARCHAR(30)  NULL
      COMMENT '배송일 때 받는 분 성명. 신청자와 다를 수 있다'            AFTER `visit_datetime`,
  ADD COLUMN `recv_phone` VARCHAR(20)  NULL
      COMMENT '배송일 때 받는 분 연락처'                                AFTER `recv_name`,
  ADD COLUMN `recv_addr`  VARCHAR(200) NULL
      COMMENT '배송일 때 받을 주소. 방문이면 비어 있다'                  AFTER `recv_phone`;

-- ② 시연용 배송 건

-- ════════ 배송 수령 시연 데이터 ════════
--  화면 12 대여 신청에서 "배송(실비)" 을 고르면 받는 분 정보를 받는다.
--  신청 965건 가운데 일부를 배송 건으로 바꿔 둔다.
--    · 휠체어·침대처럼 부피가 큰 것(이동 보조 · 침대 · 침구)은 방문만 둔다.
--    · 배송이면 방문 일시가 없으므로 visit_datetime 을 비운다.
--    · 10건 중 7건은 신청하신 분이 직접 받고, 3건은 실제 쓰실 분이 받는다.
--    · 10건 중 8건은 회원 주소 그대로, 2건은 같은 구의 다른 집으로 보낸다
--      (따로 사시는 부모님 댁으로 보내는 경우).
UPDATE rental r
  JOIN member  m ON m.member_id  = r.member_id
  JOIN product p ON p.product_no = r.product_no
   SET r.get_type       = 'DELIVERY',
       r.visit_datetime = NULL,
       r.recv_name  = if(mod(crc32(concat('받는분', r.rental_no)), 10) < 7, m.name,  r.user_name),
       r.recv_phone = if(mod(crc32(concat('받는분', r.rental_no)), 10) < 7, m.phone, r.user_phone),
       r.recv_addr  = if(mod(crc32(concat('받는주소', r.rental_no)), 10) < 8,
                         concat(m.addr1, ' ', m.addr2),
                         ifnull((SELECT concat(z.area1, ' ', z.area2, ' ', z.area3, ' ',
                                               mod(crc32(concat('번지', r.rental_no)), 80) + 1, ' ',
                                               mod(crc32(concat('호수', r.rental_no)), 15) + 1, '0',
                                               mod(crc32(concat('호수2', r.rental_no)), 9) + 1, '호')
                                   FROM zipcode z
                                  WHERE z.area2 = m.gu
                                  ORDER BY crc32(concat(z.zip_no, r.rental_no))
                                  LIMIT 1),
                                concat(m.addr1, ' ', m.addr2)))
 WHERE p.category NOT IN ('이동 보조', '침대 · 침구')
   AND mod(crc32(concat('배송여부', r.rental_no)), 100) < 20;


-- ════════ 확인 ════════
SELECT '수령 방법별' AS 확인;
SELECT get_type 수령방법, count(*) 건수,
       sum(visit_datetime IS NOT NULL) 방문일시, sum(recv_addr IS NOT NULL) 받을주소
  FROM rental GROUP BY get_type ORDER BY 2 DESC;

SELECT '받는 분이 누구인지' AS 확인;
SELECT if(r.recv_name = m.name, '신청하신 분', '실제 쓰실 분') 받는분, count(*) 건수,
       sum(r.recv_addr =  concat(m.addr1, ' ', m.addr2)) 회원주소,
       sum(r.recv_addr != concat(m.addr1, ' ', m.addr2)) 다른주소
  FROM rental r JOIN member m ON m.member_id = r.member_id
 WHERE r.get_type = 'DELIVERY' GROUP BY 1;

SELECT '배송 건 맛보기' AS 확인;
SELECT r.rental_no 번호, p.item_name 물품, m.name 신청자,
       r.recv_name 받는분, r.recv_phone 연락처, r.recv_addr 주소
  FROM rental r
  JOIN member  m ON m.member_id  = r.member_id
  JOIN product p ON p.product_no = r.product_no
 WHERE r.get_type = 'DELIVERY'
 ORDER BY r.rental_no LIMIT 10;
