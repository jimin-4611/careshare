<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   반납 알림 신청 취소      담당 : 케어 ① (팀장)
   기능 : MYP-04 / 테이블 : return_alert
   마이페이지의 "알림 신청" 칸에서 부른다.
   알림을 새로 신청하는 일은 쉐어 쪽(share/alertProc.jsp)이 맡는다.
   ════════════════════════════════════════════════════════════════ */

String loginId = (String) session.getAttribute("idKey");
if (loginId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

int alertNo = 0;
try { alertNo = Integer.parseInt(request.getParameter("alert_no")); } catch (Exception e2) {}

/* 남의 신청은 SQL 에서 아이디를 함께 보므로 지워지지 않는다 */
MyPageMgr mgr = new MyPageMgr();
mgr.deleteAlert(alertNo, loginId);

response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=alert&msg=a1");
%>
