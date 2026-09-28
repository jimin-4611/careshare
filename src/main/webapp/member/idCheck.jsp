<%@ page contentType="text/plain; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* 아이디 중복 확인   담당 : 케어 ① (팀장) · 기능 MEM-02
   회원가입 화면의 checkId() 가 fetch 로 부른다.
   화면이 아니라 글자 하나만 돌려준다.  Y = 이미 있음 / N = 쓸 수 있음
   contentType 이 text/plain 인 것에 주의한다. */

String memberId = request.getParameter("member_id");

if (memberId == null || memberId.trim().length() < 4) {
	out.print("SHORT");
} else {
	MemberMgr mgr = new MemberMgr();
	out.print(mgr.duplicationId(memberId) ? "Y" : "N");
}
%>
