<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.community.*" %>
<%
/* 게시글 신고 처리 (ADM-05) */
if (session.getAttribute("idKey") == null
	|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

int reportNo = 0;
try { reportNo = Integer.parseInt(request.getParameter("report_no")); } catch (Exception e2) {}
String act = request.getParameter("act");
boolean valid = reportNo > 0 && ("hide".equals(act) || "dismiss".equals(act));

if (valid) {
	AdminMgr adminMgr = new AdminMgr();
	ReportBean report = adminMgr.getReport(reportNo);
	if (report != null && "N".equals(report.getProcessYn())) {
		BoardBean board = adminMgr.getReportBoard(report.getBoardNo());
		adminMgr.processReport(reportNo, act);

		/* HIDDEN 처리된 경우에만 기존 커뮤니티 알림 종류로 작성자에게 알린다. */
		ReportBean updated = adminMgr.getReport(reportNo);
		if ("hide".equals(act) && board != null && !"HIDDEN".equals(board.getStatus())
			&& updated != null && "Y".equals(updated.getProcessYn())) {
			AlarmBean alarm = new AlarmBean();
			alarm.setMemberId(board.getMemberId());
			alarm.setAlarmKind("BOARD");
			alarm.setContent("작성하신 게시글이 신고 처리되어 비공개로 전환되었습니다.");
			alarm.setLinkUrl("/community/read.jsp?board_no=" + board.getBoardNo());
			AlarmMgr alarmMgr = new AlarmMgr();
			alarmMgr.insertAlarm(alarm);
		}
	}
}

response.sendRedirect(request.getContextPath() + "/admin/index.jsp?tab=report");
%>
