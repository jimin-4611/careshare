<%@ page contentType="text/html; charset=UTF-8" %>
<%
  /* ── 세션 ─────────────────────────────────────────────
     로그인 시  session.setAttribute("idKey",   회원아이디);
                session.setAttribute("typeKey", 회원유형);   USER / CAREGIVER / AGENCY / ADMIN
                session.setAttribute("nameKey", 이름);
                session.setAttribute("guKey",   활동지역);
     ──────────────────────────────────────────────────── */
  String idKey   = (String)session.getAttribute("idKey");
  String typeKey = (String)session.getAttribute("typeKey");
  String nameKey = (String)session.getAttribute("nameKey");
  boolean login  = (idKey != null);

  /* 현재 메뉴 — 각 JSP 상단에서 request.setAttribute("menu","care") 처럼 지정한다.
     care / share / community / mypage                                            */
  String menu = (String)request.getAttribute("menu");
  if (menu == null) menu = "";

  /* 미확인 알림 개수 (NTF-03) — 로그인했을 때만 DB 에서 센다 (10월 6일 연결. 전에는 0 으로 고정이었다)
     이 파일은 거의 모든 화면에 include 되므로 import 를 붙이지 않고 패키지 이름까지 적는다.
     화면들의 import 와 겹치지 않게 하기 위해서다. */
  int unread = login ? new careshare.common.AlarmMgr().getUnreadCount(idKey) : 0;

  /* 다른 곳에서 같은 아이디로 로그인해서 이 브라우저의 로그인이 끊겼는지 (10월 6일 추가, 중복 로그인 막기).
     브라우저가 보낸 세션 번호가 끊어 낸 번호면 아래에서 한 번 안내한다. 변수 이름은 화면과 겹치지 않게 top 으로 시작한다 */
  boolean topKicked = !login && request.getRequestedSessionId() != null
                   && !request.isRequestedSessionIdValid()
                   && careshare.common.LoginSessionListener.wasKicked(request.getRequestedSessionId());

  /* 신고 버튼이 갈 곳 — 글 · 기관 · 매칭 상세 화면에서는 그 대상의 신고 폼으로,
     그 밖의 화면에서는 신고 안내(report.jsp)로 간다. 변수 이름은 각 화면과 겹치지 않게 rpt 로 시작한다. */
  String rptUri  = request.getRequestURI();
  String rptType = null, rptParam = null;
  if (rptUri.endsWith("/community/read.jsp"))         { rptType = "BOARD";  rptParam = "board_no"; }
  else if (rptUri.endsWith("/share/agencyDetail.jsp")) { rptType = "AGENCY"; rptParam = "agency_no"; }
  else if (rptUri.endsWith("/care/matchDetail.jsp") || rptUri.endsWith("/care/chat.jsp")) { rptType = "LINK";   rptParam = "link_no"; }
  String rptHref = request.getContextPath() + "/community/report.jsp";
  if (rptType != null) {
      try {
          int rptNo = Integer.parseInt(request.getParameter(rptParam));
          if (rptNo > 0) rptHref += "?type=" + rptType + "&no=" + rptNo;
      } catch (Exception rptEx) {}
  }
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<title><%= (request.getAttribute("title")==null) ? "케어쉐어" : request.getAttribute("title") %> | 케어쉐어</title>
<link rel="stylesheet" href="<%=request.getContextPath()%>/css/careshare.css">
</head>
<body>
<div class="page">

<header>
  <div class="header-inner">
    <a class="logo" href="<%=request.getContextPath()%>/index.jsp">
      <span class="logo-mark"></span><span>케어쉐어</span>
    </a>

    <nav>
      <a class="<%= "care".equals(menu) ? "active" : "" %>"      href="<%=request.getContextPath()%>/care/home.jsp">돌봄 찾기</a>
      <a class="<%= "share".equals(menu) ? "active" : "" %>"     href="<%=request.getContextPath()%>/share/search.jsp">용품 찾기</a>
      <a class="<%= "community".equals(menu) ? "active" : "" %>" href="<%=request.getContextPath()%>/community/home.jsp">커뮤니티</a>
<% if (login && ("USER".equals(typeKey) || "CAREGIVER".equals(typeKey))) { %>
      <a class="<%= "chat".equals(menu) ? "active" : "" %>"      href="<%=request.getContextPath()%>/care/chatList.jsp">매칭 대화방</a>
<% } %>
<% if (login) { %>
      <a class="<%= "mypage".equals(menu) ? "active" : "" %>"    href="<%=request.getContextPath()%>/mypage/index.jsp">나의 이용</a>
<% } %>
<% if ("AGENCY".equals(typeKey)) { %>
      <a class="<%="agency".equals(menu) ? "active" : ""%>" href="<%=request.getContextPath()%>/share/itemList.jsp">물품 관리</a>
      <!-- 기관 대시보드 페이지 이동 추가 -->
      <a class="<%="dashboard".equals(menu) ? "active" : ""%>" href="<%=request.getContextPath()%>/share/dashboard.jsp">대시보드</a>
<% } else if ("ADMIN".equals(typeKey)) { %>
      <a href="<%=request.getContextPath()%>/admin/index.jsp">관리자</a>
<% } %>
    </nav>

    <div class="header-actions">
<% if (!login) { %>
      <a href="<%=request.getContextPath()%>/member/caregiverJoin.jsp">돌보미 등록</a>
      <a href="<%=request.getContextPath()%>/member/join.jsp">회원가입</a>
      <a class="login" href="<%=request.getContextPath()%>/member/login.jsp">로그인</a>
<% } else { %>
      <a class="bell" href="<%= rptHref %>" title="신고하기">
        <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
          <path d="M4 22V4"/><path d="M4 4h13l-2 4.5 2 4.5H4"/>
        </svg>
      </a>
      <a class="bell" href="<%=request.getContextPath()%>/alarm/list.jsp" title="알림">
        <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
          <path d="M18 8a6 6 0 1 0-12 0c0 7-3 8-3 8h18s-3-1-3-8"/><path d="M13.7 21a2 2 0 0 1-3.4 0"/>
        </svg>
<% if (unread > 0) { %>
        <span class="count"><%= unread %></span>
<% } %>
      </a>
      <a class="login" href="<%=request.getContextPath()%>/mypage/index.jsp"><%= nameKey == null ? "" : nameKey.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;") %> 님</a>
      <a href="<%=request.getContextPath()%>/member/logout.jsp">로그아웃</a>
<% } %>
    </div>
  </div>
</header>
<% if (topKicked) { %>
<script>
/* toast 는 bottom.jsp 에 있어서 화면을 다 읽은 뒤에 부른다 */
window.addEventListener('DOMContentLoaded', function(){
  toast('다른 곳에서 같은 아이디로 로그인해 이곳은 로그아웃되었습니다', true);
});
</script>
<% } %>
