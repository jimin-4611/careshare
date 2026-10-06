<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* 회원 이용 상태 정지·해제 처리 (ADM-04) */
// 관리자 권한 확인 (10월2일21시수정)
if (session.getAttribute("idKey") == null
	|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

// 회원 처리 요청값 확인 (10월2일21시수정)
String memberId = request.getParameter("member_id");
if (memberId != null) memberId = memberId.trim();
String act = request.getParameter("act");
String reason = request.getParameter("reason");
if (reason != null) reason = reason.trim();
int maxSuspendReasonLength = 200 - "이용이 정지되었습니다. 사유: ".length();
boolean valid = memberId != null && memberId.length() > 0 && memberId.length() <= 20
	&& ("suspend".equals(act) || "release".equals(act));

// 회원 정지·해제 처리 (10월2일21시수정)
if (valid) {
	MemberMgr memberMgr = new MemberMgr();
	MemberBean member = memberMgr.getMember(memberId);
	if (member != null && !"ADMIN".equals(member.getMemberType())) {
		AdminMgr adminMgr = new AdminMgr();
		if ("suspend".equals(act) && "ACTIVE".equals(member.getStatus())
			&& reason != null && reason.length() > 0 && reason.length() <= maxSuspendReasonLength) {
			adminMgr.updateMemberStatus(memberId, "SUSPENDED", reason);
		} else if ("release".equals(act) && "SUSPENDED".equals(member.getStatus())) {
			adminMgr.updateMemberStatus(memberId, "ACTIVE", null);
		}
	}
}

// 처리 후 회원 관리 탭으로 이동 (10월2일21시수정)
response.sendRedirect(request.getContextPath() + "/admin/index.jsp?tab=member");
%>
