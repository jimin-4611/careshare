<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.community.ReportMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   작은 화면 처리 · 신고 저장      담당 : 쉐어 ①
   기능 : CMU-15 / 테이블 : report
   ── 로그인 · 대상 · 본인 글 또는 보호자 여부 · 중복 · 사유를 확인하고 report 에 넣는다.
      (target_kind, target_no, member_id) 에 유니크 키가 있어 두 번째 신고는 DB 에서도 막힌다.
   ── 처리 파일이라 화면을 내보내지 않는다. 끝나면 신고한 화면으로 돌려보낸다.
   ════════════════════════════════════════════════════════════════ */
request.setCharacterEncoding("UTF-8");
String ctx = request.getContextPath();

String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	response.sendRedirect(ctx + "/member/login.jsp");
	return;
}

String type = request.getParameter("type");
int no = 0;
try { no = Integer.parseInt(request.getParameter("no")); } catch (Exception e) {}
if (!ReportMgr.isKind(type) || no <= 0) {
	response.sendRedirect(ctx + "/index.jsp");
	return;
}

/* 신고한 화면 */
String back = ctx + ("BOARD".equals(type)  ? "/community/read.jsp?board_no=" + no
                   : "AGENCY".equals(type) ? "/share/agencyDetail.jsp?agency_no=" + no
                   :                         "/care/matchDetail.jsp?link_no=" + no);
String form = ctx + "/community/report.jsp?type=" + type + "&no=" + no;

String reason = request.getParameter("reason");
reason = (reason == null) ? "" : reason.trim();
if (reason.length() == 0) {
	response.sendRedirect(form + "&err=reason");
	return;
}
if (reason.length() > 200) {
	response.sendRedirect(form + "&err=long");
	return;
}

ReportMgr mgr = new ReportMgr();
int ck = mgr.check(type, no, memberId);
// 신고 검증 실패 후 기존 화면으로 redirect (10월2일21시수정)
if (ck != ReportMgr.OK) {
	response.sendRedirect(back);
	return;
}

// 신고 저장 실패 후 신고 폼으로 redirect (10월2일21시수정)
if (!mgr.insertReport(type, no, memberId, reason)) {
	response.sendRedirect(form + "&err=save");
	return;
}
// 신고 처리 후 기존 화면으로 redirect (10월2일21시수정)
response.sendRedirect(back);
%>
