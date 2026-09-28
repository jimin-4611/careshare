<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   회원가입 처리      담당 : 케어 ① (팀장)
   기능 : MEM-01, MEM-02, MEM-06(돌봄 대상) / 테이블 : member, member_option

   한글이 깨지면 EncodingFilter 가 걸려 있는지 확인한다.
   careshare.common.EncodingFilter 에 @WebFilter("/*") 가 붙어 있어서
   여기서 setCharacterEncoding 을 따로 부르지 않아도 된다.
   ════════════════════════════════════════════════════════════════ */

MemberMgr mgr = new MemberMgr();

String memberId = request.getParameter("member_id");

/* 화면에서 중복 확인을 했더라도 여기서 한 번 더 본다.
   화면의 확인은 건너뛸 수 있기 때문이다. */
if (mgr.duplicationId(memberId)) {
	response.sendRedirect(request.getContextPath() + "/member/join.jsp?err=dup");
	return;
}

/* 회원 유형은 세 가지만 받는다. 값을 그대로 넣으면 요청을 고쳐서
   member_type=ADMIN 으로 관리자 계정을 만들 수 있다. */
String type = request.getParameter("member_type");
if (!"CAREGIVER".equals(type) && !"AGENCY".equals(type)) type = "USER";

MemberBean bean = new MemberBean();
bean.setMemberId(memberId);
bean.setPasswd(request.getParameter("passwd"));          // 평문을 넣는다. Mgr 안에서 sha2 로 바뀐다
bean.setMemberType(type);
bean.setName(request.getParameter("name"));
bean.setPhone(request.getParameter("phone"));
bean.setEmail(request.getParameter("email"));
bean.setZipcode(request.getParameter("zipcode"));
bean.setAddr1(request.getParameter("address1"));
bean.setAddr2(request.getParameter("address2"));

/* 활동 지역(gu)은 주소에서 뽑아 둔다.
   나중에 지역으로 찾을 때마다 주소를 잘라 보면 느리다. */
String addr1 = request.getParameter("address1");
String gu = "";
if (addr1 != null) {
	for (String g : new String[]{"강서구","금정구","기장군","남구","동구","동래구","부산진구",
	                             "북구","사상구","사하구","서구","수영구","연제구","영도구",
	                             "중구","해운대구"}) {
		if (addr1.contains(g)) { gu = g; break; }
	}
}
bean.setGu(gu);

mgr.insertMember(bean);

/* 알림 받을 항목처럼 여러 줄짜리 값은 member_option 에 따로 넣는다 */
mgr.insertOption(memberId, "ALARM", request.getParameterValues("alarm"));

/* 보호자가 고른 돌봄 대상 (MEM-06) */
if ("USER".equals(type)) {
	mgr.saveTarget(memberId, request.getParameterValues("target"), request.getParameter("target_etc"));
}

/* 돌보미·기관은 가입하자마자 등록 화면(3 · 13)으로 이어진다.
   두 화면 모두 로그인이 필요하므로 여기서 바로 로그인시켜 둔다.
   (로그인시키지 않으면 등록 화면이 로그인 화면으로 되돌려 보낸다)
   세션 이름은 loginProc.jsp 와 똑같이 맞춘다. */
if ("CAREGIVER".equals(type) || "AGENCY".equals(type)) {
	MemberBean me = mgr.getMember(memberId);
	if (me != null) {
		session.setAttribute("idKey",   me.getMemberId());
		session.setAttribute("typeKey", me.getMemberType());
		session.setAttribute("nameKey", me.getName());
		session.setAttribute("guKey",   me.getGu());
	}
}

/* 유형에 따라 다음 화면이 다르다 */
if ("CAREGIVER".equals(type)) {
	response.sendRedirect(request.getContextPath() + "/member/caregiverJoin.jsp");
} else if ("AGENCY".equals(type)) {
	response.sendRedirect(request.getContextPath() + "/member/agencyJoin.jsp");
} else {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?join=ok");
}
%>
