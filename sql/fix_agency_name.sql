-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 이름이 겹치는 기관 다섯 곳의 이름을 바꾼다
--
--  시연 데이터의 기관 이름은 "구 이름 + 꼬리 다섯 가지" 로 만들어져서
--  같은 구에 기관이 둘이면 이름이 겹쳤다 (30곳 중 이름이 다른 건 25개).
--  물품 검색에 같은 이름이 두 번 나와서, 번호가 뒤인 쪽을 기관 유형에 맞는 이름으로 바꾼다.
--
--    agn21  금정구 복지용구대여소   →  금정 늘봄 복지용구사업소   (공단 지정 사업소)
--    agn29  금정구케어센터          →  금정 메디렌탈               (일반 렌탈 업체)
--    agn28  부산진구 복지용구       →  부산진 의료기 렌탈          (일반 렌탈 업체)
--    agn12  사상구 복지용구대여소   →  사상구 보조기기 대여센터    (공공기관)
--    agn11  서구 복지용구           →  서구 한빛 복지용구사업소    (공단 지정 사업소)
--
--  기관 이름(agency.agency_name)과 기관 회원 이름(member.name)을 같이 바꾼다.
--  시연용 로그인 계정 agn01 은 바꾸지 않는다.
--
--  ★ 여러 번 돌려도 결과가 같다 (예전 이름일 때만 바꾼다).
--  ★ data.sql 에도 같은 내용이 들어 있으므로 DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
-- ════════════════════════════════════════════════════════════
USE careshare;

UPDATE agency a
  JOIN member m ON m.member_id = a.member_id
  JOIN (SELECT 'agn21' id, '금정구 복지용구대여소' old_name, '금정 늘봄 복지용구사업소' new_name UNION ALL
        SELECT 'agn29',    '금정구케어센터',                  '금정 메디렌탈'                     UNION ALL
        SELECT 'agn28',    '부산진구 복지용구',               '부산진 의료기 렌탈'                UNION ALL
        SELECT 'agn12',    '사상구 복지용구대여소',           '사상구 보조기기 대여센터'          UNION ALL
        SELECT 'agn11',    '서구 복지용구',                   '서구 한빛 복지용구사업소') n
    ON n.id = a.member_id AND n.old_name = a.agency_name
   SET a.agency_name = n.new_name,
       m.name        = n.new_name;

-- ════════ 확인 ════════
SELECT '아직 겹치는 이름 (한 줄도 없어야 한다)' AS 확인;
SELECT agency_name 기관이름, count(*) 개수
  FROM agency GROUP BY agency_name HAVING count(*) > 1;

SELECT '바뀐 기관' AS 확인;
SELECT a.member_id 아이디, a.agency_name 기관이름, m.name 회원이름, a.agency_type 유형, a.gu 구
  FROM agency a JOIN member m ON m.member_id = a.member_id
 WHERE a.member_id IN ('agn11', 'agn12', 'agn21', 'agn28', 'agn29')
 ORDER BY 1;
