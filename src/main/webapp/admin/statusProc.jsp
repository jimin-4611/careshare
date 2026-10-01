<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* 상태 일괄 갱신 처리 (ADM-08) */
if (session.getAttribute("idKey") == null
	|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

String act = request.getParameter("act");
if ("refresh".equals(act)) {
	AdminMgr mgr = new AdminMgr();
	mgr.refreshStatus();
}

response.sendRedirect(request.getContextPath() + "/admin/index.jsp?tab=status");
%>
