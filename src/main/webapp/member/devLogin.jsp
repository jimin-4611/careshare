<%@ page contentType="text/html; charset=UTF-8" %>
<%
/* ════════════════════════════════════════════════════════════════════════
   ★★★ 개발용 임시 로그인 — 발표 전에 반드시 지울 파일 ★★★

   DB 가 아직 없어도 로그인한 상태의 화면을 볼 수 있게 만든 것이다.
   비밀번호를 확인하지 않고 세션에만 값을 넣는다.

   지울 것 : 이 파일(devLogin.jsp) 하나만 지우면 끝이다.
             실제 로그인(loginProc.jsp)은 건드리지 않았다.

   안전장치 : localhost 에서만 열린다. 다른 주소로는 접근할 수 없다.
   ════════════════════════════════════════════════════════════════════════ */

String host = request.getServerName();
if (!"localhost".equals(host) && !"127.0.0.1".equals(host)) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String go = request.getParameter("as");

if (go != null) {
	if ("out".equals(go)) {
		session.invalidate();
		response.sendRedirect(request.getContextPath() + "/member/devLogin.jsp");
		return;
	}

	/* top.jsp 가 읽는 이름과 똑같이 맞춘다 */
	if ("USER".equals(go)) {
		session.setAttribute("idKey", "aaa");   session.setAttribute("typeKey", "USER");
		session.setAttribute("nameKey", "이철수"); session.setAttribute("guKey", "해운대구");
	} else if ("CAREGIVER".equals(go)) {
		session.setAttribute("idKey", "bbb");   session.setAttribute("typeKey", "CAREGIVER");
		session.setAttribute("nameKey", "김영순"); session.setAttribute("guKey", "해운대구");
	} else if ("AGENCY".equals(go)) {
		session.setAttribute("idKey", "ccc");   session.setAttribute("typeKey", "AGENCY");
		session.setAttribute("nameKey", "해운대복지용구센터"); session.setAttribute("guKey", "해운대구");
	} else if ("ADMIN".equals(go)) {
		session.setAttribute("idKey", "admin"); session.setAttribute("typeKey", "ADMIN");
		session.setAttribute("nameKey", "관리자"); session.setAttribute("guKey", "해운대구");
	}
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

request.setAttribute("menu",  "");
request.setAttribute("title", "개발용 임시 로그인");
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:720px;margin:0 auto;padding:44px 0 90px}
.warn-box{background:#fdf1ee;border:1px solid #f1cdc0;border-radius:var(--r-lg);
  padding:22px 26px;margin-bottom:24px}
.warn-box h2{margin:0 0 8px;font-size:17px;color:#a8512e}
.warn-box p{margin:0;font-size:14px;color:#8a5238;line-height:1.75}
.now{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px 26px;
  margin-bottom:20px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.now h3{margin:0 0 12px;font-size:15px}
.now dl{display:grid;grid-template-columns:96px 1fr;gap:8px 14px;font-size:14px;margin:0}
.now dt{color:var(--sub)}
.now dd{margin:0;font-weight:700}
.pick{display:grid;grid-template-columns:1fr 1fr;gap:14px}
.pick a{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:24px 26px;
  text-decoration:none;color:inherit;display:block;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.pick a:hover{border-color:var(--mint)}
.pick a b{display:block;font-size:18px;margin-bottom:6px}
.pick a small{font-size:13px;color:var(--sub);line-height:1.6;display:block}
.pick a .menu{font-size:12px;color:var(--mint-dark);margin-top:10px;display:block}
.outbtn{margin-top:18px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1>개발용 임시 로그인</h1>
    <p>DB 없이 로그인한 상태의 화면을 보기 위한 페이지입니다.</p>
  </div>
</section>

<main>
  <div class="warn-box">
    <h2>이 페이지는 발표 전에 지웁니다</h2>
    <p>비밀번호를 확인하지 않고 세션에만 값을 넣습니다. localhost 에서만 열립니다.<br>
       지울 때는 <b>member/devLogin.jsp 파일 하나만</b> 지우면 됩니다.
       실제 로그인(loginProc.jsp)은 건드리지 않았습니다.</p>
  </div>

  <div class="now">
    <h3>지금 상태</h3>
    <dl>
      <dt>아이디</dt><dd><%= (idKey == null) ? "로그인 안 됨" : idKey %></dd>
      <dt>회원 유형</dt><dd><%= (typeKey == null) ? "-" : typeKey %></dd>
      <dt>이름</dt><dd><%= (nameKey == null) ? "-" : nameKey %></dd>
    </dl>
  </div>

  <div class="pick">
    <a href="?as=USER">
      <b>보호자로 보기</b>
      <small>aaa · 이철수 · 해운대구</small>
      <span class="menu">메뉴에 "나의 이용" 이 생깁니다</span>
    </a>
    <a href="?as=CAREGIVER">
      <b>돌보미로 보기</b>
      <small>bbb · 김영순 · 해운대구</small>
      <span class="menu">메뉴에 "구직 공고" 가 생깁니다</span>
    </a>
    <a href="?as=AGENCY">
      <b>기관으로 보기</b>
      <small>ccc · 해운대복지용구센터</small>
      <span class="menu">메뉴에 "물품 관리" 가 생깁니다</span>
    </a>
    <a href="?as=ADMIN">
      <b>관리자로 보기</b>
      <small>admin · 관리자</small>
      <span class="menu">메뉴에 "관리자" 가 생깁니다</span>
    </a>
  </div>

  <a class="btn btn-ghost outbtn" style="width:100%" href="?as=out">로그아웃</a>

  <p style="font-size:13px;color:var(--sub);line-height:1.8;margin-top:22px">
    로그인 상태에서만 열리는 화면들입니다. 주소를 직접 치거나 메뉴에서 들어가시면 됩니다.<br>
    마이페이지 · 알림 목록 · 대화방 · 매칭 상세 · 돌보미 마이페이지 · 기관 대시보드 · 관리자
  </p>
</main>

<%@ include file="/inc/bottom.jsp" %>
