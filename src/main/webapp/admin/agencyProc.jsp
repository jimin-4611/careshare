<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.share.*" %>
<%
/* 기관 가입 승인·반려 처리 (ADM-01) */
if (session.getAttribute("idKey") == null
	|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

int agencyNo = 0;
try { agencyNo = Integer.parseInt(request.getParameter("agency_no")); } catch (Exception e2) {}

String act = request.getParameter("act");
String rejectReason = request.getParameter("reject_reason");
if (rejectReason != null) rejectReason = rejectReason.trim();

boolean valid = agencyNo > 0 && ("approve".equals(act) || "reject".equals(act));
if ("reject".equals(act)
	&& (rejectReason == null || "".equals(rejectReason) || rejectReason.length() > 200)) {
	valid = false;
}

if (valid) {
	AgencyMgr agencyMgr = new AgencyMgr();
	AgencyBean agency = agencyMgr.getAgency(agencyNo);

	/* 주소로 직접 호출해도 승인 대기 중인 기관만 처리한다. */
	if (agency != null && "PENDING".equals(agency.getApproveStatus())) {
		String approveStatus = "approve".equals(act) ? "APPROVED" : "REJECTED";
		AdminMgr adminMgr = new AdminMgr();
		adminMgr.updateAgencyApprove(agencyNo, approveStatus,
			"APPROVED".equals(approveStatus) ? null : rejectReason);

		/* 기관 회원이 연결되어 있으면 기존 쉐어 알림 종류로 결과를 알린다. */
		AgencyBean updated = agencyMgr.getAgency(agencyNo);
		if (updated != null && approveStatus.equals(updated.getApproveStatus())
			&& updated.getMemberId() != null && !"".equals(updated.getMemberId())) {
			AlarmBean alarm = new AlarmBean();
			alarm.setMemberId(updated.getMemberId());
			alarm.setAlarmKind("RENTAL");
			if ("APPROVED".equals(approveStatus)) {
				alarm.setContent("기관 가입 신청이 승인되었습니다.");
				alarm.setLinkUrl("/share/dashboard.jsp");
			} else {
				alarm.setContent("기관 가입 신청이 반려되었습니다. 신청 내용을 수정한 후 다시 신청해 주세요.");
				alarm.setLinkUrl("/member/agencyJoin.jsp");
			}
			AlarmMgr alarmMgr = new AlarmMgr();
			alarmMgr.insertAlarm(alarm);
		}
	}
}

response.sendRedirect(request.getContextPath() + "/admin/index.jsp?tab=agency");
%>
