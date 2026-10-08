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
     2 = 성공            3 = 탈퇴한 회원                            */

if (result == 2) {

	MemberBean bean = mgr.getMember(request.getParameter("member_id"));
	/* 회원 정보를 읽지 못했으면(DB 일시 오류 등) 500 화면 대신 다시 로그인하게 한다 (10월 8일 추가) */
	if (bean == null) {
		response.sendRedirect(request.getContextPath() + "/member/login.jsp?err=9");
		return;
	}

	/* 로그인할 때 세션 번호를 새로 바꾼다 (10월 6일 추가).
	   로그인 전의 번호를 그대로 쓰면, 남이 미리 심어 둔 번호로 로그인되는 일(세션 고정)이 생길 수 있다.
	   담아 둔 값은 그대로 따라온다. */
	request.changeSessionId();

	/* 세션에 담는 이름은 top.jsp 가 읽는 것과 똑같이 맞춘다.
	   하나라도 이름이 다르면 헤더에 로그인 표시가 안 나온다. */
	session.setAttribute("idKey",   bean.getMemberId());
	session.setAttribute("typeKey", bean.getMemberType());
	session.setAttribute("nameKey", bean.getName());
	session.setAttribute("guKey",   bean.getGu());

	/* 중복 로그인 막기 (10월 6일 추가) — 같은 아이디로 다른 곳에 로그인해 있으면 그쪽을 끊는다.
	   나중에 로그인한 쪽이 남는다. 자세한 것은 LoginSessionListener */
	LoginSessionListener.login(bean.getMemberId(), session);

	/* 정지 회원은 로그인은 허용하되, 작성·신청 제한 안내를 먼저 보여 준다. */
	if ("SUSPENDED".equals(bean.getStatus())) {
		response.sendRedirect(request.getContextPath() + "/index.jsp?suspended=1");
		return;
	}

	/* 로그인 전에 보던 화면으로 돌려보낸다 (MEM-04 복귀 주소).
	   우리 사이트 안의 주소(/로 시작)만 받는다. 바깥 주소를 받으면
	   로그인 화면을 거쳐 다른 사이트로 보내는 데 악용될 수 있다. */
	String url = request.getParameter("url");
	boolean okUrl = url != null && url.startsWith("/") && !url.startsWith("//")
	             && !url.contains("\\") && !url.contains("://") && !url.startsWith("/member/log");

	/* 돌보미·기관이 아직 승인 전이거나 반려되었으면 메인에서 안내한다 (MEM-04).
	   로그인은 시켜 둔다. 반려된 사람은 등록 내용을 고쳐 다시 내야 하기 때문이다.
	   ★ 가려던 화면이 있으면 안내보다 그 화면을 먼저 둔다. 승인이 필요한 화면은
	     스스로 막고 안내로 되돌려 보낸다 (jobPost.jsp 36줄이 그렇게 한다).
	     여기서 복귀 주소를 버리면 승인 전 회원만 로그인 뒤 메인으로 튕긴다. */
	String[] approve = mgr.getApprove(bean.getMemberId(), bean.getMemberType());
	if (!"APPROVED".equals(approve[0]) && !okUrl) {
		response.sendRedirect(request.getContextPath() + "/index.jsp?approve=" + approve[0]);
		return;
	}

	if (okUrl) {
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
