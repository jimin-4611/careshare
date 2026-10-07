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
	session.removeAttribute("adm08_overdueCount");
	session.removeAttribute("adm08_requestCount");
	session.removeAttribute("adm08_jobCount");
	session.removeAttribute("adm08_alarmCount");
	session.removeAttribute("adm08_error");
	try {
		int[] result = mgr.refreshStatus();
		session.setAttribute("adm08_overdueCount", Integer.valueOf(result[0]));
		session.setAttribute("adm08_requestCount", Integer.valueOf(result[1]));
		session.setAttribute("adm08_jobCount", Integer.valueOf(result[2]));
		session.setAttribute("adm08_alarmCount", Integer.valueOf(result[3]));
	} catch (RuntimeException e) {
		e.printStackTrace();
		session.setAttribute("adm08_error", "상태 갱신 중 오류가 발생하여 완료되지 않았습니다.");
	}
}

// 처리 후 상태 갱신 탭으로 이동 (10월2일21시수정)
response.sendRedirect(request.getContextPath() + "/admin/index.jsp?tab=status");
%>
