<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* 상태 일괄 갱신 처리 (ADM-08) */
// 관리자 권한 확인 (10월2일21시수정)
if (session.getAttribute("idKey") == null
	|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

// 상태 일괄 갱신 요청 실행 (10월2일21시수정)
String act = request.getParameter("act");
if ("refresh".equals(act)) {
	AdminMgr mgr = new AdminMgr();
	mgr.refreshStatus();
}

// 처리 후 상태 갱신 탭으로 이동 (10월2일21시수정)
response.sendRedirect(request.getContextPath() + "/admin/index.jsp?tab=status");
%>
