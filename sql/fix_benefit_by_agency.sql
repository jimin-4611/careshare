-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 급여 적용 물품을 기관 유형에 맞게 바로잡는다
--
--  기능 설계서 4.2 기관 유형과 검증 방식
--    공공기관 (PUBLIC)            공공기관 표시, 무료 여부      → 급여 아님
--    공단 지정 사업소 (BRANCH)    공단 지정 표시, 급여 적용     → 급여
--    일반 렌탈 업체 (RENTAL)      일반 업체 표시, 급여 미적용   → 급여 아님
--  기능 설계서 1.4 — 급여 표시는 어르신 복지용구에만 쓴다.
--
--  지금까지 시연 데이터는 기관 유형을 보지 않고 어르신 물품의 70% 에
--  급여를 붙여서, 일반 렌탈 업체 물품에도 급여가 붙어 있었다.
--  그 결과 물품 검색(SCH-04 · "급여 적용만")에 일반 업체가 급여 기관으로 나왔다.
--
--  ★ 여러 번 돌려도 결과가 같다.
--  ★ table.sql · data.sql 에도 같은 규칙이 들어 있으므로
--    DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
-- ════════════════════════════════════════════════════════════
USE careshare;

UPDATE product p
  JOIN agency a ON a.agency_no = p.agency_no
   SET p.benefit_yn = if(p.target_type = 'SENIOR' AND a.agency_type = 'BRANCH', 'Y', 'N');

-- ════════ 확인 ════════
SELECT '기관 유형별 급여 적용 물품 (BRANCH 의 어르신 물품만 Y 여야 한다)' AS 확인;
SELECT a.agency_type 기관유형, p.target_type 대상,
       sum(p.benefit_yn = 'Y') 급여적용, count(*) 제품수
  FROM product p JOIN agency a ON a.agency_no = p.agency_no
 GROUP BY 1, 2
 ORDER BY 1, 2;
