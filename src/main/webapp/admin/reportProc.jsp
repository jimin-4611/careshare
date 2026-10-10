<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.AdminMgr" %>
<%
/* 신고 처리 (ADM-05)   담당 : 쉐어 ①
   대상은 게시글 · 기관 · 매칭 상대 세 가지다.
   무엇을 바꾸고 누구에게 알릴지는 AdminMgr.processReport 가 한 덩어리로 처리한다.
   이 화면은 관리자인지, 값이 제대로 왔는지만 본다. */
// 관리자 권한 확인 (10월2일21시수정)
if (session.getAttribute("idKey") == null
	|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

// 신고 처리 요청값 확인 (10월2일21시수정)
int reportNo = 0;
try { reportNo = Integer.parseInt(request.getParameter("report_no")); } catch (Exception e2) {}
String act = request.getParameter("act");
int reportWaitPage = 1;
try { reportWaitPage = Integer.parseInt(request.getParameter("reportWaitPage")); } catch (Exception e3) {}
if (reportWaitPage < 1) reportWaitPage = 1;

/* hide = 숨기기 · warn = 경고 · pass = 문제없음.
   매칭 상대에 hide 가 들어와도 AdminMgr 가 막는다. */
// 신고 숨기기·경고·문제없음 처리 호출 (10월2일21시수정)
if (reportNo > 0 && ("hide".equals(act) || "warn".equals(act) || "pass".equals(act))) {
	new AdminMgr().processReport(reportNo, act);
}

// 처리 후 신고 대기 탭의 현재 페이지로 이동
response.sendRedirect(request.getContextPath()
		+ "/admin/index.jsp?tab=report&reportTab=wait&reportWaitPage=" + reportWaitPage);
%>
