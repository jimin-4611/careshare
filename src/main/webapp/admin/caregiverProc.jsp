<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%
/* 돌보미 가입 승인·반려 처리 (ADM-02) */
// 관리자 권한 확인 (10월2일21시수정)
if (session.getAttribute("idKey") == null
	|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

// 돌보미 승인 처리 요청값 확인 (10월2일21시수정)
String memberId = request.getParameter("member_id");
if (memberId != null) memberId = memberId.trim();
String act = request.getParameter("act");
String rejectReason = request.getParameter("reject_reason");
if (rejectReason != null) rejectReason = rejectReason.trim();

boolean valid = memberId != null && memberId.length() > 0 && memberId.length() <= 20
	&& ("approve".equals(act) || "reject".equals(act));
if ("reject".equals(act)
	&& (rejectReason == null || "".equals(rejectReason) || rejectReason.length() > 200)) {
	valid = false;
}

// 승인 대기 돌보미의 승인·반려 처리 (10월2일21시수정)
if (valid) {
	CaregiverMgr caregiverMgr = new CaregiverMgr();
	CaregiverBean caregiver = caregiverMgr.getCaregiver(memberId);

	/* 주소로 직접 호출해도 승인 대기 중인 돌보미만 처리한다. */
	if (caregiver != null && "PENDING".equals(caregiver.getApproveStatus())) {
		String approveStatus = "approve".equals(act) ? "APPROVED" : "REJECTED";
		AdminMgr adminMgr = new AdminMgr();
		adminMgr.updateCaregiverApprove(memberId, approveStatus,
			"APPROVED".equals(approveStatus) ? null : rejectReason);

		CaregiverBean updated = caregiverMgr.getCaregiver(memberId);
		if (updated != null && approveStatus.equals(updated.getApproveStatus())) {
			new JobMgr().recalcRecommend(memberId);

			AlarmBean alarm = new AlarmBean();
			alarm.setMemberId(memberId);
			alarm.setAlarmKind("MATCH");
			if ("APPROVED".equals(approveStatus)) {
				alarm.setContent("돌보미 등록 신청이 승인되었습니다.");
				alarm.setLinkUrl("/care/caregiverMypage.jsp");
			} else {
				alarm.setContent("돌보미 등록 신청이 반려되었습니다. 신청 내용을 수정한 후 다시 신청해 주세요.");
				alarm.setLinkUrl("/member/caregiverJoin.jsp");
			}
			AlarmMgr alarmMgr = new AlarmMgr();
			alarmMgr.insertAlarm(alarm);
		}
	}
}

// 처리 후 돌보미 승인 탭으로 이동 (10월2일21시수정)
response.sendRedirect(request.getContextPath() + "/admin/index.jsp?tab=caregiver");
%>
