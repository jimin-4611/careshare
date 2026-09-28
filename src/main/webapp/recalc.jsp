<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   추천 일괄 계산 — 발표 전에 지운다.

   data.sql 을 넣은 뒤 이 주소를 한 번만 연다.
     localhost/careshare/recalc.jsp

   추천 점수는 SQL 로 넣지 않는다. RecommendMgr 가 계산한 값과 어긋나면
   "화면에 보이는 점수와 DB 값이 다르다" 는 문제가 생기기 때문이다.
   그래서 실제 프로그램을 돌려서 채워 넣는다.

   모집 중(RECRUIT)인 요청서만 계산한다. 매칭이 끝난 요청서는 추천이 필요 없다.
   ════════════════════════════════════════════════════════════════ */

/* 화면이 멈춘 것처럼 보이지 않게 진행 상황을 바로바로 내보낸다 */
response.setHeader("Cache-Control", "no-store");

DBConnectionMgr pool = DBConnectionMgr.getInstance();
Connection con = null;
PreparedStatement pstmt = null;
ResultSet rs = null;
Vector<Integer> list = new Vector<Integer>();
String errMsg = null;

try {
	con = pool.getConnection();
	pstmt = con.prepareStatement(
	    "select request_no from care_request where status = 'RECRUIT' order by request_no");
	rs = pstmt.executeQuery();
	while (rs.next()) list.addElement(rs.getInt(1));
} catch (Exception e2) {
	errMsg = e2.toString();
} finally {
	pool.freeConnection(con, pstmt, rs);
}
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<title>추천 일괄 계산</title>
<style>
body{font-family:"맑은 고딕",sans-serif;font-size:14px;padding:30px;line-height:1.7;color:#222}
h1{font-size:20px;margin:0 0 4px}
.sub{color:#777;margin:0 0 20px;font-size:13px}
.box{border:1px solid #ddd;border-radius:6px;padding:16px 20px;margin-bottom:14px}
.ok{background:#f2faf7;border-color:#9ed9cf}
.no{background:#fdf1ee;border-color:#f1cdc0}
.log{font-family:Consolas,monospace;font-size:12px;color:#55625f;
     max-height:320px;overflow:auto;background:#f8faf9;padding:12px 14px;border-radius:5px}
code{background:#f4f6f5;padding:2px 6px;border-radius:3px;font-size:12px}
</style>
</head>
<body>
<h1>추천 일괄 계산</h1>
<p class="sub">발표 전에 이 파일(recalc.jsp)은 지웁니다.</p>

<% if (errMsg != null) { %>
  <div class="box no">DB 에 연결하지 못했습니다.<br><%= errMsg %></div>

<% } else if (list.size() == 0) { %>
  <div class="box no">모집 중인 요청서가 없습니다. <code>data.sql</code> 을 먼저 넣으셨는지 확인해 주세요.</div>

<% } else { %>
  <div class="box">
    모집 중인 요청서 <b><%= list.size() %></b>건의 추천을 계산합니다.
    한 건에 0.3초쯤 걸리므로 <b>약 <%= (list.size() * 4 + 9) / 10 %>초</b> 걸립니다. 창을 닫지 마세요.
  </div>
  <div class="log"><%
      out.flush();
      RecommendMgr mgr = new RecommendMgr();
      long t0 = System.currentTimeMillis();
      int done = 0, hit = 0;

      for (int i = 0; i < list.size(); i++) {
          int no = list.get(i).intValue();
          mgr.makeRecommend(no);
          int n = mgr.listRecommend(no, "score").size();
          done++;
          if (n > 0) hit++;
          out.print("요청서 " + no + " → 추천 " + n + "명<br>");
          if (i % 10 == 0) out.flush();     // 열 건마다 화면에 내보낸다
      }
      long sec = (System.currentTimeMillis() - t0) / 1000;
  %></div>
  <div class="box ok">
    <b><%= done %>건</b> 계산을 마쳤습니다. <b><%= sec %>초</b> 걸렸습니다.<br>
    추천이 한 명이라도 나온 요청서 : <b><%= hit %></b>건 ·
    조건이 까다로워 0명인 요청서 : <b><%= done - hit %></b>건<br><br>
    0명이 나오는 것은 잘못이 아닙니다. 요일이 절반 이상, 시각이 절반 이상 겹치는
    돌보미만 추천하므로 조건이 좁으면 후보가 없습니다.
    그때는 화면에 무엇을 넓히면 되는지 안내가 나옵니다.
  </div>
<% } %>
</body>
</html>
