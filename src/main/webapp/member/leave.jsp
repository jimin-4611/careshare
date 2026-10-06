<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* 탈퇴 확인   담당 : 케어 ① (팀장)
   기능 : MEM-07 / 테이블 : member, care_request, rental
   ── 마이페이지 회원 정보 칸의 "탈퇴하러 가기" 로 들어온다.
   ── 탈퇴할 수 없는 상태면 화면을 열 때 미리 알려 준다. 비밀번호까지 적었는데
      그제야 막히면 헛수고가 되기 때문이다. 막는 판단은 leaveProc 가 한 번 더 한다. */
request.setAttribute("menu",  "mypage");
request.setAttribute("title", "회원 탈퇴");
if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url=/member/leave.jsp");
	return;
}

MemberMgr mgr = new MemberMgr();
/* 탈퇴를 막는 건들. 비어 있으면 탈퇴할 수 있다 (10월 6일 수정 — 이유만 알리던 것을 건별 목록으로) */
java.util.Vector<String> blocks = mgr.listWithdrawBlock((String) session.getAttribute("idKey"));

/* leaveProc 가 돌려보낸 결과 — 6 비밀번호 다름 / 7 진행 중인 매칭·대여 */
String msg = request.getParameter("msg");
%>
<%@ include file="/inc/top.jsp" %>

<style>
/* 내용이 짧아서 꼬리말이 화면 가운데에 떠 보인다.
   이 화면에서만 본문을 늘려 꼬리말을 화면 맨 아래로 내린다 (로그인 화면과 같은 처리).
   .page 는 머리말·본문·꼬리말을 감싸는 공통 상자다 (inc/top.jsp). */
.page{min-height:100vh;display:flex;flex-direction:column}
.page > main{flex:1 0 auto}
.page > footer{margin-top:0}
main{width:560px;margin:0 auto;padding:44px 0 100px}
.card2{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:30px 32px;
  box-shadow:0 5px 18px rgba(35,66,61,.035)}
.card2 h2{margin:0 0 14px;font-size:19px}
.card2 ul{margin:0 0 20px;padding-left:18px;font-size:14px;color:#5b6b68;line-height:1.9}
.no-box{background:#fdf1ee;border:1px solid #f1cdc0;color:#a8512e;border-radius:var(--r-sm);
  padding:12px 15px;font-size:14px;margin-bottom:18px;line-height:1.7}
.no-box ul{margin:8px 0 0;padding-left:18px;color:#a8512e;font-size:13px;line-height:1.8}
</style>

<section class="page-head">
  <div class="page-head-inner"><h1>회원 탈퇴</h1><p>탈퇴하시기 전에 아래 내용을 확인해 주세요.</p></div>
</section>

<main>
  <div class="card2">
<% if ("6".equals(msg)) { %>
    <div class="no-box">비밀번호가 맞지 않아 탈퇴하지 못했습니다.</div>
<% } %>
<% if (blocks.size() > 0) { %>
    <div class="no-box">아래 <%= blocks.size() %>건이 진행 중이라 지금은 탈퇴하실 수 없습니다.
      <ul>
<%   for (int i = 0; i < blocks.size(); i++) { %>
        <li><%= blocks.get(i).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;") %></li>
<%   } %>
      </ul>
    </div>
<% } %>

    <h2>탈퇴하면 이렇게 됩니다</h2>
    <ul>
      <li>같은 아이디로 다시 로그인하실 수 없습니다.</li>
      <li>쓰신 글과 후기는 다른 분들께 도움이 되도록 남고, 작성자는 "탈퇴한 회원" 으로 보입니다.</li>
      <li>모집 중인 요청서는 취소되고, 진행 중이던 문의도 함께 닫힙니다. 대화하던 돌보미에게는 대화 종료 알림이 갑니다.</li>
    </ul>

<% if (blocks.size() == 0) { %>
    <%-- 링크 한 번으로 탈퇴되면 안 되므로 비밀번호를 받는다 --%>
    <form method="post" action="<%=request.getContextPath()%>/member/leaveProc.jsp"
          onsubmit="return confirm('정말 탈퇴하시겠습니까? 되돌릴 수 없습니다.')">
      <div class="field">
        <label>비밀번호를 한 번 더 적어 주세요</label>
        <input type="password" name="passwd" required>
      </div>
      <div style="display:flex;gap:10px;margin-top:16px">
        <a class="btn btn-ghost" href="<%=request.getContextPath()%>/mypage/index.jsp?tab=info">그만두기</a>
        <button type="submit" class="btn btn-ghost" style="color:var(--danger)">탈퇴하기</button>
      </div>
    </form>
<% } else { %>
    <a class="btn btn-primary" href="<%=request.getContextPath()%>/mypage/index.jsp">마이페이지로 돌아가기</a>
<% } %>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
