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

  /* 다른 곳에서 같은 아이디로 로그인해서 이 브라우저의 로그인이 끊겼는지 (10월 6일 추가, 10월 12일 수정).
     KickedSessionFilter 가 끊긴 세션을 알아보고 요청 속성과 csKicked 쿠키로 표시해 둔다.
     (전에는 여기서 세션 번호를 직접 봤는데, 채팅 말풍선의 5초 확인이 먼저 새 세션을 만들어 안내가 뜨지 않았다)
     이 파일은 각 화면에 그대로 붙어 들어가므로 변수 이름은 화면과 겹치지 않게 top 으로 시작한다 */
  boolean topKicked = false;
  if (!login) {
      if (Boolean.TRUE.equals(request.getAttribute("csKicked"))) topKicked = true;
      jakarta.servlet.http.Cookie[] topCks = request.getCookies();
      if (topCks != null) {
          for (jakarta.servlet.http.Cookie topCk : topCks) {
              if ("csKicked".equals(topCk.getName())) topKicked = true;
          }
      }
  }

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
<%-- 중복 로그인 안내 (10월 12일 수정) — 다른 곳에서 같은 아이디로 로그인하면 가운데 알림창을 띄우고 메인으로 보낸다.
     · 이 화면을 열 때 이미 끊겨 있었으면 바로 띄운다.
     · 로그인한 화면에서는 3초마다 member/sessionCheck.jsp 로 확인한다 (그 파일은 세션을 만들지 않는다).
     · 채팅 대화창(iframe) 안에서는 띄우지 않는다. 바깥 화면이 같은 일을 한다. --%>
<div class="kick-dim" id="kickDim" hidden>
  <div class="kick-box" role="alertdialog" aria-modal="true" aria-labelledby="kickTitle">
    <h3 id="kickTitle">다른 곳에서 로그인이 감지되었습니다</h3>
    <p>같은 아이디로 다른 곳에서 로그인해<br>이곳은 로그아웃되었습니다.</p>
    <button type="button" class="btn btn-primary" id="kickOk">확인</button>
  </div>
</div>
<style>
.kick-dim{position:fixed;inset:0;z-index:9999;background:rgba(20,35,32,.45);display:flex;align-items:center;justify-content:center}
.kick-dim[hidden]{display:none}
.kick-box{background:#fff;border-radius:18px;padding:30px 32px 26px;width:360px;max-width:calc(100% - 32px);text-align:center;box-shadow:0 12px 36px rgba(0,0,0,.18)}
.kick-box h3{margin:0 0 10px;font-size:18px}
.kick-box p{margin:0 0 22px;font-size:14px;color:#5b6b68;line-height:1.7}
.kick-box .btn{min-width:120px}
</style>
<script>
(function(){
  if (window.self !== window.top) return;
  var CTX = '<%=request.getContextPath()%>';
  var dim = document.getElementById('kickDim');
  function hasKickCookie(){ return ('; ' + document.cookie).indexOf('; csKicked=1') >= 0; }
  function showKick(){
    if (!dim.hidden) return;
    document.cookie = 'csKicked=; Max-Age=0; path=' + (CTX || '/');      // 한 번만 안내한다
    dim.hidden = false;
    document.getElementById('kickOk').focus();
  }
  document.getElementById('kickOk').addEventListener('click', function(){ location.href = CTX + '/index.jsp'; });
<% if (topKicked) { %>
  showKick();
<% } else if (login) { %>
  setInterval(function(){
    if (document.hidden || !dim.hidden) return;
    fetch(CTX + '/member/sessionCheck.jsp', { credentials: 'same-origin', cache: 'no-store' })
      .then(function(r){ return r.json(); })
      .then(function(d){ if ((d && d.kicked) || hasKickCookie()) showKick(); })
      .catch(function(){});
  }, 3000);
<% } %>
})();
</script>
