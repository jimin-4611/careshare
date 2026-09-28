<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   DB 연결 확인용 — 발표 전에 지운다.

   table.sql 과 tag.sql 을 돌린 뒤 이 주소를 연다.
     localhost/careshare/dbcheck.jsp

   테이블이 다 올라왔는지, 태그가 들어갔는지 한눈에 보여 준다.
   ════════════════════════════════════════════════════════════════ */

// table.sql 이 만드는 테이블 25개. 이 목록과 실제 DB 를 맞춰 본다.
String[] want = {
    "member", "zipcode", "tag", "member_option", "alarm", "upload_file",
    "caregiver", "caregiver_option", "job_post", "care_request",
    "request_option", "recommend", "care_link", "chat_message",
    "agency", "product", "item", "rental", "return_alert",
    "board", "answer", "comment", "board_tag", "helpful", "report" };

DBConnectionMgr pool = DBConnectionMgr.getInstance();
Connection con = null;
PreparedStatement pstmt = null;
ResultSet rs = null;

String errMsg  = null;
String dbName  = null;
int    fkCount = 0;
int    tagCount = 0;
Vector<String> live = new Vector<String>();   // 실제로 올라와 있는 테이블

try {
	con    = pool.getConnection();
	dbName = con.getCatalog();

	pstmt = con.prepareStatement(
	    "select table_name from information_schema.tables"
	  + " where table_schema = database() order by 1");
	rs = pstmt.executeQuery();
	while (rs.next()) live.addElement(rs.getString(1));
	pool.freeConnection(con, pstmt, rs);

	con   = pool.getConnection();
	pstmt = con.prepareStatement(
	    "select count(*) from information_schema.table_constraints"
	  + " where table_schema = database() and constraint_type = 'FOREIGN KEY'");
	rs = pstmt.executeQuery();
	if (rs.next()) fkCount = rs.getInt(1);
	pool.freeConnection(con, pstmt, rs);

	/* 태그는 서비스가 돌아가려면 반드시 있어야 하는 값이다 */
	if (live.contains("tag")) {
		con   = pool.getConnection();
		pstmt = con.prepareStatement("select count(*) from tag where use_yn = 'Y'");
		rs = pstmt.executeQuery();
		if (rs.next()) tagCount = rs.getInt(1);
	}

} catch (Exception e2) {
	errMsg = e2.toString();
} finally {
	pool.freeConnection(con, pstmt, rs);
}

int missing = 0;
for (int i = 0; i < want.length; i++) if (!live.contains(want[i])) missing++;
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<title>DB 연결 확인</title>
<style>
body{font-family:"맑은 고딕",sans-serif;font-size:14px;padding:30px;line-height:1.7;color:#222}
h1{font-size:20px;margin:0 0 4px}
.sub{color:#777;margin:0 0 22px;font-size:13px}
.box{border:1px solid #ddd;border-radius:6px;padding:16px 20px;margin-bottom:16px}
.ok{background:#f2faf7;border-color:#9ed9cf}
.no{background:#fdf1ee;border-color:#f1cdc0}
.big{font-size:17px;font-weight:700;margin-bottom:6px}
table{border-collapse:collapse;margin-top:10px;font-size:13px}
td{border:1px solid #e3e8e6;padding:5px 11px}
td.y{background:#f2faf7;color:#227a6a}
td.n{background:#fdf1ee;color:#a8512e;font-weight:700}
code{background:#f4f6f5;padding:2px 6px;border-radius:3px;font-size:12px}
.err{white-space:pre-wrap;font-family:Consolas,monospace;font-size:12px;color:#a8512e}
</style>
</head>
<body>

<h1>DB 연결 확인</h1>
<p class="sub">발표 전에 이 파일(dbcheck.jsp)은 지웁니다.</p>

<% if (errMsg != null) { %>
  <div class="box no">
    <div class="big">DB 에 연결하지 못했습니다</div>
    <p class="err"><%= errMsg %></p>
    <p style="margin-top:12px">
      확인하실 것<br>
      · <code>DBConnectionMgr.java</code> 의 호스트·포트·계정·비밀번호<br>
      · 학교 망에서 DB 포트가 막혀 있지 않은지 (HeidiSQL 로 먼저 붙어 보기)<br>
      · <code>WEB-INF/lib</code> 에 <code>mysql-connector-j</code> 가 있는지
    </p>
  </div>

<% } else { %>
  <div class="box ok">
    <div class="big">연결됐습니다</div>
    붙은 데이터베이스 : <code><%= dbName %></code>
  </div>

  <div class="box <%= (missing == 0) ? "ok" : "no" %>">
    <div class="big">
      테이블 <%= want.length - missing %> / <%= want.length %> 개
      <%= (missing == 0) ? "" : " — " + missing + "개가 없습니다" %>
    </div>
    <% if (missing > 0) { %>
      <code>sql/table.sql</code> 을 아직 돌리지 않으셨거나 중간에 오류가 난 것입니다.
    <% } %>
    <table>
      <% for (int i = 0; i < want.length; i++) {
             if (i % 5 == 0) out.print("<tr>");
             boolean has = live.contains(want[i]);
      %>
        <td class="<%= has ? "y" : "n" %>"><%= has ? "○" : "×" %> <%= want[i] %></td>
      <%   if (i % 5 == 4 || i == want.length - 1) out.print("</tr>");
         } %>
    </table>
    <p style="margin-top:12px">외래키 <b><%= fkCount %></b>개 (설계서 기준 35개)</p>
  </div>

  <div class="box <%= (tagCount > 0) ? "ok" : "no" %>">
    <div class="big">태그 <%= tagCount %>개</div>
    <% if (tagCount == 0) { %>
      <code>sql/tag.sql</code> 을 아직 돌리지 않으셨습니다.
      태그가 없으면 메인 화면의 상황 태그와 요청서의 자동 제안이 빈 채로 나옵니다.
    <% } else { %>
      상황 태그와 물품 태그가 들어가 있습니다.
    <% } %>
  </div>
<% } %>

</body>
</html>
