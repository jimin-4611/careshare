<%@ page contentType="text/html; charset=UTF-8" %>
<%
/* 화면 2-1 · 로그인   담당 : 케어 ① (팀장)
   기능 : MEM-04 / 테이블 : member
   비밀번호는 sha2(?,256) 으로 비교한다. 평문 비교를 하지 않는다. */
request.setAttribute("menu",  "");
request.setAttribute("title", "로그인");
String err  = request.getParameter("err");
String join = request.getParameter("join");

/* 로그인한 뒤 돌아갈 주소 (MEM-04). 다른 화면이 login.jsp?url=/care/requestForm.jsp 처럼 보낸다.
   화면에 그대로 찍으면 따옴표로 태그를 깨뜨릴 수 있으므로 특수문자를 바꿔 넣는다.
   바깥 사이트 주소인지는 loginProc 가 한 번 더 본다. */
String backUrl = request.getParameter("url");
if (backUrl == null) backUrl = "";
backUrl = backUrl.replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;");

/* loginProc.jsp 가 넘겨 주는 숫자를 사람이 읽을 말로 바꾼다 */
String errMsg = null;
if ("0".equals(err)) errMsg = "그런 아이디가 없습니다.";
if ("1".equals(err)) errMsg = "비밀번호가 맞지 않습니다.";
if ("3".equals(err)) errMsg = "탈퇴한 회원입니다.";
if ("9".equals(err)) errMsg = "잠시 문제가 생겼습니다. 다시 로그인해 주세요.";
%>
<%@ include file="/inc/top.jsp" %>
<%
/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 7일 수정).
     이 화면은 로그인한 관리자가 메뉴로 들어올 수 없으므로 화면 위 "문구 고치기" 대신
     관리자 화면의 "문구 수정" 탭에서 고친다. 입력칸 이름·버튼·오류 메시지는 코드에 둔다. */
careshare.common.PageText pageTxt = new careshare.common.PageText("member/login", "ADMIN".equals(session.getAttribute("typeKey")));
%>


<style>
/* 로그인 화면은 내용이 짧아서 꼬리말이 화면 가운데에 떠 보인다.
   이 화면에서만 본문을 늘려 꼬리말을 화면 맨 아래로 내린다.
   .page 는 머리말·본문·꼬리말을 감싸는 공통 상자다 (inc/top.jsp). */
.page{min-height:100vh;display:flex;flex-direction:column}
.page > main{flex:1 0 auto}
.page > footer{margin-top:0}
main{width:420px;margin:0 auto;padding:56px 0 100px}
.auth{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:34px 32px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.auth h1{margin:0 0 6px;font-size:23px;letter-spacing:-.04em;text-align:center}
.auth .sh{margin:0 0 26px;font-size:14px;color:var(--sub);text-align:center}
.auth .btn{width:100%;height:50px;font-size:15px;margin-top:6px}
.err{background:#fdf1ee;border:1px solid #f1cdc0;color:#a8512e;border-radius:var(--r-sm);
  padding:11px 14px;font-size:13px;margin-bottom:16px}
.sep{display:flex;align-items:center;gap:12px;margin:24px 0;color:#b3bfbc;font-size:12px}
.sep:before,.sep:after{content:'';flex:1;height:1px;background:var(--line)}
.join-line{text-align:center;font-size:14px;color:var(--sub)}
.join-line a{color:var(--mint-dark);font-weight:700;text-decoration:none}
.demo{margin-top:18px;background:var(--bg);border-radius:var(--r-sm);padding:13px 15px;
  font-size:12px;color:var(--sub);line-height:1.8}
.demo b{color:var(--text)}
</style>

<main>
  <div class="auth">
    <h1><%= pageTxt.text("member.login.title") %></h1>
    <p class="sh"><%= pageTxt.text("member.login.desc") %></p>

    <% if (errMsg != null) { %>
    <div class="err"><%= errMsg %></div>
    <% } %>
    <% if ("ok".equals(join)) { %>
    <div class="err" style="background:var(--mint-soft);border-color:#9ed9cf;color:var(--mint-dark)">
      <%= pageTxt.text("member.login.joined") %></div>
    <% } %>

    <form method="post" action="<%=request.getContextPath()%>/member/loginProc.jsp">
      <input type="hidden" name="url" value="<%= backUrl %>">
      <div class="field">
        <label>아이디</label>
        <input type="text" name="member_id" autocomplete="username" required>
      </div>
      <div class="field">
        <label>비밀번호</label>
        <input type="password" name="passwd" autocomplete="current-password" required>
      </div>
      <button type="submit" class="btn btn-primary">로그인</button>
    </form>

    <div class="sep">또는</div>
    <p class="join-line">
      <%= pageTxt.text("member.login.join.ask") %>
      <a href="<%=request.getContextPath()%>/member/join.jsp">회원가입</a>
    </p>

    <%-- 시연 데이터를 넣은 뒤에 이 주석을 풀면 안내가 다시 나온다.
         계정과 비밀번호는 그때 만든 data.sql 의 값으로 고쳐 쓴다.
    <div class="demo">
      <b>시연용 계정</b><br>
      보호자 aaa / 1234 &nbsp;·&nbsp; 돌보미 bbb / 1234<br>
      기관 agn01 / 1234 &nbsp;·&nbsp; 관리자 admin / admin1234
    </div>
    --%>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
