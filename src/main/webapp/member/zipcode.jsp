<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%!
	/* 화면에 찍기 전에 HTML 특수문자를 바꾼다. 검색어에 스크립트를 넣어도 실행되지 않게 (10월 6일 추가) */
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 2 딸림 · 우편번호 찾기 (작은 창)   담당 : 케어 ① (팀장)
   기능 : MEM-03 / 테이블 : zipcode
   ── 수업 ch14 와 같은 방식이다. 외부 API 를 쓰지 않고 zipcode 테이블을
      동 이름(area3)으로 LIKE 검색한다.
   ── 이 창은 top.jsp / bottom.jsp 를 쓰지 않는다. 작은 팝업이라 머리말이 없다.
   ── 고른 줄을 opener.setZip(우편번호, 주소) 로 부모 화면에 넘겨준다.
   ════════════════════════════════════════════════════════════════ */

String dong = request.getParameter("dong");
boolean searched = (dong != null && !"".equals(dong.trim()));

/* 우편번호 검색은 MemberMgr 에 이미 들어 있다. 따로 ZipcodeMgr 을 만들지 않는다.
   부산 안의 주소만 돌아오도록 Mgr 쪽에서 area1 을 걸어 두었다. */
MemberMgr mgr = new MemberMgr();
Vector<ZipcodeBean> list = null;
if (searched) list = mgr.searchZipcode(dong.trim());

/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 7일 수정).
     이 창은 bottom.jsp 를 쓰지 않으므로 문구 고치기(관리자)와 토스트를 따로 붙인다 (WEB-INF/jspf/siteTextEdit.jspf) */
PageText pageTxt = new PageText("member/zipcode", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<title>주소 찾기</title>
<link rel="stylesheet" href="<%=request.getContextPath()%>/css/careshare.css">
<style>
body{background:#fff;min-width:0}
.zwrap{padding:22px}
.zwrap h1{margin:0 0 6px;font-size:19px;letter-spacing:-.03em}
.zwrap .sh{margin:0 0 18px;font-size:13px;color:var(--sub);line-height:1.6}
.zform{display:flex;gap:8px;margin-bottom:16px}
.zform input{flex:1}
.zform .btn{flex:none;height:46px}
.zlist{border:1px solid var(--line);border-radius:var(--r-sm);overflow:hidden}
.zrow{display:flex;gap:12px;align-items:center;padding:13px 15px;border-bottom:1px solid #f0f4f3;
  cursor:pointer;font-size:14px}
.zrow:last-child{border-bottom:0}
.zrow:hover{background:var(--mint-soft)}
.zrow b{flex:none;width:62px;color:var(--mint-dark);font-weight:800;font-size:13px}
.zrow span{flex:1;color:#44544f;line-height:1.5}
.znone{padding:46px 20px;text-align:center;color:#9ba7a4;font-size:14px;line-height:1.7}
</style>
</head>
<body>
<div class="zwrap">
  <h1><%= pageTxt.text("member.zipcode.title") %></h1>
  <p class="sh"><%= pageTxt.text("member.zipcode.desc") %></p>

  <form class="zform" method="get">
    <input type="text" name="dong" value="<%= searched ? h(dong) : "" %>"
           placeholder="예 : 좌동, 대연동, 명륜동" autofocus>
    <button type="submit" class="btn btn-primary">찾기</button>
  </form>

<% if (!searched) { %>
  <div class="znone"><%= pageTxt.text("member.zipcode.before") %></div>

<% } else if (list.isEmpty()) { %>
  <div class="znone"><%= pageTxt.text("member.zipcode.none") %></div>

<% } else { %>
  <div class="zlist">
  <%
    for (int i = 0; i < list.size(); i++) {
        ZipcodeBean z = list.get(i);
        String addr = z.getArea1() + " " + z.getArea2() + " " + z.getArea3();
  %>
    <%-- 값은 data- 칸에 넣고 pick(this) 로 읽는다. 주소에 따옴표가 있어도 스크립트가 깨지지 않는다 (10월 6일 수정) --%>
    <div class="zrow" data-zip="<%= h(z.getZipcode()) %>" data-addr="<%= h(addr) %>" onclick="pick(this)">
      <b><%= h(z.getZipcode()) %></b><span><%= h(addr) %></span>
    </div>
  <% } %>
  </div>
<% } %>
</div>

<script>
/* 고른 줄을 부모 화면(회원가입 · 기관 등록)으로 넘기고 창을 닫는다.
   부모 화면에 setZip(우편번호, 주소) 함수가 있어야 한다. */
function pick(row){
  if (opener && typeof opener.setZip === 'function') {
    opener.setZip(row.getAttribute('data-zip'), row.getAttribute('data-addr'));
  }
  window.close();
}
</script>
<%@ include file="/WEB-INF/jspf/toast.jspf" %>
<%@ include file="/WEB-INF/jspf/siteTextEdit.jspf" %>
</body>
</html>
