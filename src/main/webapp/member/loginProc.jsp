<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   로그인 처리      담당 : 케어 ① (팀장)
   기능 : MEM-04 / 테이블 : member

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

	/* 돌보미·기관이 아직 승인 전이거나 반려되었으면 메인에서 안내한다 (MEM-04).
	   로그인은 시켜 둔다. 반려된 사람은 등록 내용을 고쳐 다시 내야 하기 때문이다. */
	String[] approve = mgr.getApprove(bean.getMemberId(), bean.getMemberType());
	if (!"APPROVED".equals(approve[0])) {
		response.sendRedirect(request.getContextPath() + "/index.jsp?approve=" + approve[0]);
		return;
	}

	/* 로그인 전에 보던 화면으로 돌려보낸다 (MEM-04 복귀 주소).
	   우리 사이트 안의 주소(/로 시작)만 받는다. 바깥 주소를 받으면
	   로그인 화면을 거쳐 다른 사이트로 보내는 데 악용될 수 있다. */
	String url = request.getParameter("url");
	if (url != null && url.startsWith("/") && !url.startsWith("//")
	    && !url.contains("\\") && !url.contains("://") && !url.startsWith("/member/log")) {
		response.sendRedirect(request.getContextPath() + url);
	} else {
		response.sendRedirect(request.getContextPath() + "/index.jsp");
	}

} else {

	/* 어느 쪽이 틀렸는지 화면에서 알려 줄 수 있게 숫자를 그대로 넘긴다.
	   복귀 주소도 잃어버리지 않게 다시 붙여 보낸다. */
	String url = request.getParameter("url");
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?err=" + result
	    + (url == null ? "" : "&url=" + java.net.URLEncoder.encode(url, "UTF-8")));
}
%>
