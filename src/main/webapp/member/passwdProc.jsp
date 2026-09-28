<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   비밀번호 변경 처리      담당 : 케어 ① (팀장)
   기능 : MEM-05 / 테이블 : member

   비밀번호는 자바에서 만들지 않는다. SQL 의 sha2(?, 256) 으로 넣는다.
   지금 비밀번호가 맞는지는 loginMember 를 그대로 다시 써서 확인한다.
   ════════════════════════════════════════════════════════════════ */

String loginId = (String) session.getAttribute("idKey");
if (loginId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String newpw  = request.getParameter("newpw");
String newpw2 = request.getParameter("newpw2");

MemberMgr mgr = new MemberMgr();

/* msg 로 결과를 알려 준다
     2 = 지금 비밀번호가 다름
     3 = 새 비밀번호 두 칸이 서로 다름
     4 = 새 비밀번호가 너무 짧음
     5 = 바뀌었음                                            */
int msg = 0;

/* 1) 지금 비밀번호 확인 — loginMember 가 2 를 돌려주면 맞는 것이다 */
if (mgr.loginMember(loginId, request.getParameter("oldpw")) != 2) {
	msg = 2;

/* 2) 새 비밀번호 두 칸이 같은지 */
} else if (newpw == null || !newpw.equals(newpw2)) {
	msg = 3;

/* 3) 너무 짧지 않은지 — 회원가입과 같은 기준으로 네 자 이상 */
} else if (newpw.length() < 4) {
	msg = 4;

} else {
	mgr.updatePasswd(loginId, newpw);
	msg = 5;
}

response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=info&msg=" + msg);
%>
