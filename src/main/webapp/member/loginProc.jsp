<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   로그인 처리      담당 : 케어 ① (팀장)
   기능 : MEM-05 / 테이블 : member

   ★ 처리 파일(Proc) 견본이다. 다른 Proc 도 전부 이 모양으로 만든다.
     - 화면이 없다. top.jsp 를 넣지 않는다.
     - HTML 을 한 글자도 출력하지 않는다. 출력하면 sendRedirect 가 실패한다.
     - 일을 마치면 반드시 response.sendRedirect 로 화면을 하나 정해 보낸다.
   ════════════════════════════════════════════════════════════════ */

MemberMgr mgr = new MemberMgr();

int result = mgr.loginMember(request.getParameter("member_id"),
                             request.getParameter("passwd"));

/* loginMember 가 돌려주는 값
     0 = 아이디가 없음   1 = 비밀번호가 다름
     2 = 성공            3 = 정지되었거나 탈퇴한 회원                */

if (result == 2) {

	MemberBean bean = mgr.getMember(request.getParameter("member_id"));

	/* 세션에 담는 이름은 top.jsp 가 읽는 것과 똑같이 맞춘다.
	   하나라도 이름이 다르면 헤더에 로그인 표시가 안 나온다. */
	session.setAttribute("idKey",   bean.getMemberId());
	session.setAttribute("typeKey", bean.getMemberType());
	session.setAttribute("nameKey", bean.getName());
	session.setAttribute("guKey",   bean.getGu());

	response.sendRedirect(request.getContextPath() + "/index.jsp");

} else {

	/* 어느 쪽이 틀렸는지 화면에서 알려 줄 수 있게 숫자를 그대로 넘긴다 */
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?err=" + result);
}
%>
