-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 제품 누적 대여 횟수(product.rental_count) 다시 맞추기 (10월 7일)
--
--  이 파일이 하는 일 : 제품마다 실제로 수령까지 간 대여 건수를 세어 rental_count 에 다시 적는다.
--    · 수령까지 간 건 = 대여 중(RENTED) · 반납 완료(RETURNED) · 연체(OVERDUE)
--      (신청 · 승인 · 거절 · 취소는 물건이 나가지 않았으므로 세지 않는다)
--    · 화면은 수령 처리(RentalMgr) 때 1씩 더하는데, 시연 자료를 고치거나 대여 건을 지우고 다시 넣으면
--      실제 건수와 어긋난다. 그럴 때 이 파일을 돌리면 다시 맞는다.
--
--  ★ 표 구조는 바꾸지 않는다. 숫자만 다시 적는다.
--  ★ 몇 번 돌려도 결과가 같다.
-- ════════════════════════════════════════════════════════════
USE careshare;

-- 돌리기 전 : 어긋난 제품 수
SELECT count(*) AS 어긋난제품수
  FROM product p
  LEFT JOIN (SELECT product_no, count(*) cnt
               FROM rental
              WHERE status IN ('RENTED', 'RETURNED', 'OVERDUE')
              GROUP BY product_no) s
    ON s.product_no = p.product_no
 WHERE p.rental_count != ifnull(s.cnt, 0);

UPDATE product p
  LEFT JOIN (SELECT product_no, count(*) cnt
               FROM rental
              WHERE status IN ('RENTED', 'RETURNED', 'OVERDUE')
              GROUP BY product_no) s
    ON s.product_no = p.product_no
   SET p.rental_count = ifnull(s.cnt, 0);

-- 돌린 뒤 : 0 이면 모두 맞다
SELECT count(*) AS 어긋난제품수
  FROM product p
  LEFT JOIN (SELECT product_no, count(*) cnt
               FROM rental
              WHERE status IN ('RENTED', 'RETURNED', 'OVERDUE')
              GROUP BY product_no) s
    ON s.product_no = p.product_no
 WHERE p.rental_count != ifnull(s.cnt, 0);
